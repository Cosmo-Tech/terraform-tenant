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

variable "cosmotech_gateway_image_name" {
  type = string
}

variable "cosmotech_gateway_image_tag" {
  type = string
}

variable "cluster_domain" {
  type = string
}

variable "keycloak_gateway_client_id" {
  type = string
}

variable "tenant_recipe_modules" {
  type = list(string)
}

variable "seaweedfs_service_address" {
  description = "Formatted: \"<host>:<port>\""
  type        = string
}

variable "seaweedfs_service_route_suffix" {
  description = "Gateway path segment under which the SeaweedFS service is exposed"
  type        = string
}

variable "cosmotech_run_api_service_address" {
  description = "Formatted: \"<host>:<port>/<path>\""
  type        = string
}

variable "seaweedfs_service_output_bucket_name" {
  type = string
}

variable "cosmotech_run_api_route_suffix" {
  description = "Gateway path segment under which the Run API is exposed"
  type        = string
}

variable "cosmotech_modeling_api_service_address" {
  description = "Formatted: \"<host>:<port>\""
  type        = string
}

variable "cosmotech_modeling_api_route_suffix" {
  description = "Gateway path segment under which the Modeling API is exposed"
  type        = string
}

variable "cosmotech_babylon_api_service_address" {
  description = "Formatted: \"<host>:<port>\""
  type        = string
}

variable "cosmotech_babylon_api_route_suffix" {
  description = "Gateway path segment under which the Babylon API is exposed"
  type        = string
}

variable "cosmotech_asset_data_layer_service_address" {
  description = "Formatted: \"<host>:<port>/<path>\""
  type        = string
}

variable "cosmotech_asset_data_layer_route_suffix" {
  description = "Gateway path segment under which the Asset Data Layer API is exposed"
  type        = string
}

variable "cosmotech_asset_agentic_app_service_address" {
  type = string
}

variable "cosmotech_asset_agentic_app_route_suffix" {
  type = string
}

variable "webapp_url_suffix" {
  type = string
}

variable "additional_public_endpoints" {
  description = "Additional gateway paths allowing anonymous GET requests"
  type        = list(string)
}

# variable "cosmotech_business_webapp_service_address" {
#   type = string
# }

# variable "cosmotech_business_webapp_route_suffix" {
#   type = string
# }

variable "mcp_enabled" {
  type = string
}
