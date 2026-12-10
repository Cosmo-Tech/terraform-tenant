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

variable "cosmotech_run_api_image_name" {
  type = string
}

variable "cosmotech_run_api_image_tag" {
  type = string
}

variable "use_external_postgresql" {
  type = string
}

variable "internal_postgresql_image_name" {
  type = string
}

variable "internal_postgresql_image_tag" {
  type = string
}

variable "database_host" {
  type = string
}

variable "database_port" {
  type = string
}

variable "database_name" {
  type = string
}

variable "database_username" {
  type = string
}

variable "database_password" {
  type = string
}

variable "s3_host" {
  type = string
}

variable "s3_port" {
  type = string
}

variable "s3_bucket" {
  type = string
}

variable "s3_secret" {
  type = string
}

variable "s3_secret_key_username" {
  type = string
}

variable "s3_secret_key_password" {
  type = string
}

variable "keycloak_api_client_id" {
  type = string
}

variable "keycloak_api_client_secret" {
  type = string
}

variable "keycloak_admin_client_id" {
  type = string
}

variable "keycloak_admin_client_secret" {
  type = string
}

variable "keycloak_babylon_client_id" {
  type = string
}

variable "keycloak_babylon_client_secret" {
  type = string
}

variable "cluster_domain" {
  type = string
}

variable "mcp_enabled" {
  type = bool
}

variable "mcp_dashboard_enabled" {
  type = bool
}

variable "mcp_required_approval" {
  type = bool
}

variable "mcp_paths_to_exclude" {
  description = "List formatted: \"/path-to-exclude1,/path-to-exclude2,/path-to-exclude3\""
  type        = string
}

variable "api_compression_response_enabled" {
  type = bool
}

variable "api_compression_response_min_size" {
  description = "can be defined in KB,MB,GB,..."
  type        = string
}

variable "api_compression_response_mime_types" {
  description = "List formatted: \"application/octet-stream,text/csv,text/plain,application/json\""
  type        = string
}

variable "api_security_debug" {
  type = bool
}

variable "tenant_recipe_modules" {
  type = list(string)
}

variable "cosmotech_run_api_route_suffix" {
  type = string
}
