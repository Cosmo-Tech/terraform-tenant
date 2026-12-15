variable "namespace" {
  type = string
}

variable "chart_repository" {
  type = string
}

variable "chart_name" {
  type = string
}

variable "chart_tag" {
  type = string
}

variable "chart_release" {
  type = string
}

variable "registry" {
  type = string
}

variable "registry_auth_secret" {
  type = string
}

variable "cosmotech_asset_agentic_app_image_name" {
  type = string
}

variable "cosmotech_asset_agentic_app_image_tag" {
  type = string
}

variable "keycloak_client_id" {
  type = string
}

variable "persistence_size" {
  type = string
}

variable "persistence_pvc" {
  type = string
}

variable "pvc_storage_class" {
  type = string
}

variable "cluster_domain" {
  type = string
}

variable "tenant_recipe_modules" {
  type = list(string)
}

variable "cosmotech_run_api_route_suffix" {
  type = string
}

variable "cosmotech_asset_data_layer_route_suffix" {
  type = string
}

variable "cosmotech_asset_agentic_app_route_suffix" {
  type = string
}

variable "cosmotech_business_webapp_route_suffix" {
  type = string
}

variable "mcp_enabled" {
  type = bool
}

variable "cosmotech_asset_agentic_app_foundry_enabled" {
  type = string
}

variable "cosmotech_asset_agentic_app_foundry_subscription_id" {
  type = string
}

# variable "cosmotech_asset_agentic_app_foundry_entra_tenant_id" {
#   type = string
# }

# variable "cosmotech_asset_agentic_app_foundry_entra_client_id" {
#   type = string
# }

variable "cosmotech_asset_agentic_app_foundry_name" {
  type = string
}

# variable "cosmotech_asset_agentic_app_foundry_project_name" {
#   type = string
# }

# variable "cosmotech_asset_agentic_app_foundry_agent_name" {
#   type = string
# }
