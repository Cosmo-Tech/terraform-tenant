terraform {
  required_providers {
    kubectl = {
      source = "alekc/kubectl"
    }
    postgresql = {
      source = "cyrilgdn/postgresql"
    }
    http = {
      source = "hashicorp/http"
    }
  }
}


locals {
  keycloak_token_endpoint = "https://${var.cluster_domain}/keycloak/realms/${var.namespace}/protocol/openid-connect/token"
  keycloak_access_token   = jsondecode(data.http.keycloak_admin_token.response_body).access_token

  raw_organizations_response = jsondecode(data.http.list_organizations.response_body)
  existing_organizations = try(
    local.raw_organizations_response.data,
    local.raw_organizations_response.items,
    local.raw_organizations_response
  )

  # Get 1rst existing organization, or use the one created in POST
  found_cosmotech_organization = (
    length(local.existing_organizations) > 0
    ? local.existing_organizations[0]
    : jsondecode(data.http.create_organization.response_body)
  )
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
    "client_id=${urlencode(var.keycloak_babylon_client_id)}",
    "client_secret=${urlencode(var.keycloak_babylon_client_secret)}"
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
  url    = var.cosmotech_run_api_url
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
      error_message = "Error on reading organizations on ${var.cosmotech_run_api_url} (${self.status_code}) : ${self.response_body}"
    }
  }
}

# 3. Create an organization if no organization found
data "http" "create_organization" {
  url    = var.cosmotech_run_api_url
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

  depends_on = [
    data.http.list_organizations,
  ]

  lifecycle {
    postcondition {
      condition     = contains([200, 201, 409], self.status_code)
      error_message = "Error while reading initial organization (${self.status_code}) : ${self.response_body}"
    }
  }
}
