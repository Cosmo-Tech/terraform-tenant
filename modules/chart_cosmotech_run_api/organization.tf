locals {
  keycloak_token_endpoint = "https://${var.cluster_domain}/keycloak/realms/${var.namespace}/protocol/openid-connect/token"
  keycloak_client_id      = data.kubernetes_secret.babylon_config.data["keycloak_client_id"]
  keycloak_client_secret  = data.kubernetes_secret.babylon_config.data["keycloak_client_secret"]
  keycloak_access_token   = jsondecode(data.http.keycloak_admin_token.response_body).access_token

  cosmotech_organizations_url = "https://${var.cluster_domain}${local.url_suffix}/organizations"

  raw_organizations_response = jsondecode(data.http.list_organizations.response_body)
  existing_organizations = try(
    local.raw_organizations_response.data,
    local.raw_organizations_response.items,
    local.raw_organizations_response
  )

  # True if at least 1 organization found
  any_organization_exists = length(local.existing_organizations) > 0

  # Get 1rst existing organization, or use the one created in POST
  cosmotech_organization = (
    local.any_organization_exists
    ? local.existing_organizations[0]
    : jsondecode(data.http.create_organization[0].response_body)
  )
}


# Babylon client is used to auth on the Run API
data "kubernetes_secret" "babylon_config" {
  metadata {
    namespace = var.namespace
    name      = "babylon-config"
  }
}


# 1. Keycloak Bearer Token
data "http" "keycloak_admin_token" {
  url    = local.keycloak_token_endpoint
  method = "POST"

  request_headers = {
    "Content-Type" = "application/x-www-form-urlencoded"
    "Accept"       = "application/json"
  }

  request_body = join("&", [
    "grant_type=client_credentials",
    "client_id=${urlencode(local.keycloak_client_id)}",
    "client_secret=${urlencode(local.keycloak_client_secret)}"
  ])

  retry {
    attempts     = 5
    min_delay_ms = 2000
    max_delay_ms = 10000
  }

  lifecycle {
    postcondition {
      condition     = self.status_code == 200
      error_message = "Error on getting Keycloak token on ${local.keycloak_token_endpoint} (${self.status_code}) : ${self.response_body}"
    }
  }
}


# 2. Get existing organizations
data "http" "list_organizations" {
  url    = local.cosmotech_organizations_url
  method = "GET"

  request_headers = {
    "Accept"        = "application/json"
    "Authorization" = "Bearer ${local.keycloak_access_token}"
  }

  retry {
    attempts     = 10
    min_delay_ms = 3000
    max_delay_ms = 15000
  }

  depends_on = [
    data.http.keycloak_admin_token,
  ]

  lifecycle {
    postcondition {
      condition     = self.status_code == 200
      error_message = "Error on reading organizations on ${local.cosmotech_organizations_url} (${self.status_code}) : ${self.response_body}"
    }
  }
}

# 3. Create an organization if no organization found
data "http" "create_organization" {
  count = local.any_organization_exists ? 0 : 1

  url    = local.cosmotech_organizations_url
  method = "POST"

  request_headers = {
    "Accept"        = "*/*"
    "Authorization" = "Bearer ${local.keycloak_access_token}"
    "Content-Type"  = "application/json"
  }

  request_body = jsonencode({
    name = "default"
    security = {
      default           = "none"
      accessControlList = []
    }
  })

  retry {
    attempts     = 5
    min_delay_ms = 2000
    max_delay_ms = 10000
  }

  lifecycle {
    postcondition {
      condition     = contains([200, 201], self.status_code)
      error_message = "Error while reading initial organization (${self.status_code}) : ${self.response_body}"
    }
  }
}
