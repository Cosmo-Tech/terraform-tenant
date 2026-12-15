terraform {
  required_providers {
    http = {
      source = "hashicorp/http"
    }
  }
}

locals {
  keycloak_token_endpoint = "https://${var.cluster_domain}/keycloak/realms/${var.namespace}/protocol/openid-connect/token"
  keycloak_access_token   = jsondecode(data.http.keycloak_admin_token.response_body).access_token

  api_headers = {
    "Accept"        = "application/json"
    "Authorization" = "Bearer ${local.keycloak_access_token}"
  }

  default_organization = {
    name = "default"
    security = {
      default           = "none"
      accessControlList = []
    }
  }

  organizations_response = jsondecode(data.http.list_organizations.response_body)
  existing_organizations = try(
    local.organizations_response.data,
    local.organizations_response.items,
    local.organizations_response
  )
  organization_exists = length(local.existing_organizations) > 0

  organization_id = (
    local.organization_exists
    ? local.existing_organizations[0].id
    : try(jsondecode(data.http.create_organization.response_body).id, null)
  )
}

# 1. Keycloak Bearer Token
data "http" "keycloak_admin_token" {
  url    = local.keycloak_token_endpoint
  method = "POST"

  request_headers = {
    "Accept"       = "application/json"
    "Content-Type" = "application/x-www-form-urlencoded"
  }

  request_body = join("&", [
    "grant_type=client_credentials",
    "client_id=${urlencode(var.keycloak_babylon_client_id)}",
    "client_secret=${urlencode(var.keycloak_babylon_client_secret)}",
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

# 2. List existing organizations
data "http" "list_organizations" {
  url             = var.cosmotech_run_api_url
  method          = "GET"
  request_headers = local.api_headers

  retry {
    attempts     = 10
    min_delay_ms = 3000
    max_delay_ms = 15000
  }

  lifecycle {
    postcondition {
      condition     = self.status_code == 200
      error_message = "Error on reading organizations on ${var.cosmotech_run_api_url} (${self.status_code}) : ${self.response_body}"
    }
  }
}

# 3. Create the default organization only if none exists.
data "http" "create_organization" {
  url    = var.cosmotech_run_api_url
  method = local.organization_exists ? "GET" : "POST"

  request_headers = merge(local.api_headers, {
    "Content-Type" = "application/json"
  })

  request_body = local.organization_exists ? null : jsonencode(local.default_organization)

  retry {
    attempts     = 5
    min_delay_ms = 2000
    max_delay_ms = 10000
  }

  lifecycle {
    postcondition {
      condition     = contains([200, 201, 409], self.status_code)
      error_message = "Error on reading initial organization on ${var.cosmotech_run_api_url} (${self.status_code}) : ${self.response_body}"
    }
  }
}
