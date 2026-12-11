## This file allows to fix defaults values, and also allow to override them from terraform.tfvars, CLI arguments or TF_VAR env variables.


# PostgreSQL (internal = CloudNative-PG, "cnpg")
variable "postgresql_image_name" { default = "postgres-cloudnative-pg-fips" } ## Note: not only used in postgresql module, but also in others modules to ensure psql is the same everywhere
variable "postgresql_image_tag" { default = "18.6" }                          ## Note: not only used in postgresql module, but also in others modules to ensure psql is the same everywhere
variable "postgresql_storage_size" { default = 8 }
variable "postgresql_storage_size_asset" { default = 32 } # Only for tenant_type = "asset"


## PostgreSQL (external)
variable "use_external_postgresql" { default = false }
variable "external_postgresql_host" { default = "changeme" }
variable "external_postgresql_port" { default = "5432" }
variable "external_postgresql_username" { default = "changeme" }
variable "external_postgresql_password" { default = "changeme" }


## SeaweedFS
variable "seaweedfs_chart_name" { default = "seaweedfs" }
variable "seaweedfs_chart_tag" { default = "6.0.4" }
variable "seaweedfs_image_name" { default = "seaweedfs-iamguarded" }
variable "seaweedfs_image_tag" { default = "4.43" }
variable "seaweedfs_storage_size" { default = 32 }


## Argo Workflows
variable "argo_workflows_chart_name" { default = "argo-workflows" }
variable "argo_workflows_chart_tag" { default = "13.0.6" }
variable "argo_workflows_image_prefix" { default = "argo-workflow" } ## Prefix, because Argo Workflows is composed of multiple images
variable "argo_workflows_image_tag" { default = "4.0.10" }           ## All Argo Workflows images have the same tag


## Redis
variable "redis_chart_name" { default = "redis" }
variable "redis_chart_tag" { default = "25.3.8" }
variable "redis_image_name" { default = "redis-server-iamguarded" }
variable "redis_image_tag" { default = "8.6.3" }
variable "redis_storage_size" { default = 16 }


## Cosmo Tech Gateway
variable "cosmotech_gateway_chart_name" { default = "cosmotech-gateway" }
variable "cosmotech_gateway_chart_tag" { default = "0.1.0" }
variable "cosmotech_gateway_image_name" { default = "cosmotech-gateway" }
variable "cosmotech_gateway_image_tag" { default = "0.1.0" }


## Cosmo Tech Running API (Formerly "Cosmo Tech API")
variable "cosmotech_run_api_chart_name" { default = "cosmotech-api" }
variable "cosmotech_run_api_chart_tag" { default = "5.5.0" }
variable "cosmotech_run_api_image_name" { default = "cosmotech-api" }
variable "cosmotech_run_api_image_tag" { default = "5.5.0" }
variable "cosmotech_run_api_route_suffix" { default = "run-api" } ## Path segment under which the Run API is exposed (https://<cluster_domain>/<namespace>/<suffix>)
variable "mcp_enabled" { default = false }
variable "mcp_paths_to_exclude" { default = "" }
variable "mcp_required_approval" { default = true }
variable "api_compression_response_enabled" { default = true }
variable "api_compression_response_min_size" { default = "1MB" }
variable "api_compression_response_mime_types" { default = "application/octet-stream,text/csv,text/plain,application/json" }
variable "api_security_debug" { default = false }


## Cosmo Tech Modeling API
variable "cosmotech_modeling_api_chart_name" { default = "cosmotech-modeling-api" }
variable "cosmotech_modeling_api_chart_tag" { default = "0.8.0" }
variable "cosmotech_modeling_api_image_name" { default = "cosmotech-modeling-api" }
variable "cosmotech_modeling_api_image_tag" { default = "12.4.0" }
variable "cosmotech_modeling_api_storage_size" { default = 8 }
variable "cosmotech_modeling_api_route_suffix" { default = "mod-api" } ## Path segment under which the Modeling API is exposed (https://<cluster_domain>/<namespace>/<suffix>)


## Cosmo Tech Babylon API
variable "cosmotech_babylon_api_chart_name" { default = "cosmotech-babylon-api" }
variable "cosmotech_babylon_api_chart_tag" { default = "0.1.0" }
variable "cosmotech_babylon_api_image_name" { default = "cosmotech-babylon-api" }
variable "cosmotech_babylon_api_image_tag" { default = "5.5.7" }              ## This must be aligned with the Babylon release version. (see https://github.com/Cosmo-Tech/Babylon/releases)
variable "cosmotech_babylon_api_allowed_git_hosts" { default = "github.com" } ## Comma-separated list of git hosts accepted in repository.url
variable "cosmotech_babylon_api_route_suffix" { default = "bab-api" }         ## Path segment under which the Babylon API is exposed (https://<cluster_domain>/<namespace>/<suffix>)

# For now, the secret must be created manually using a GitHub PAT and its name must be set here.
# This will be refactored once the GitHub App setup is complete.
variable "cosmotech_babylon_api_worker_secret_name" { default = "" }


## Cosmo Tech Asset Data Layer
variable "cosmotech_asset_data_layer_chart_name" { default = "cosmotech-asset-data-layer-api" }
variable "cosmotech_asset_data_layer_chart_tag" { default = "1.0.0" }
variable "cosmotech_asset_data_layer_image_name" { default = "cosmotech-asset-data-layer" }
variable "cosmotech_asset_data_layer_image_tag" { default = "1.0.0" }
variable "cosmotech_asset_data_layer_storage_size" { default = 8 }
variable "cosmotech_asset_data_layer_route_suffix" { default = "asset-api" } ## Path segment under which the Asset Data Layer API is exposed (https://<cluster_domain>/<namespace>/<suffix>)


## Cosmo Tech Asset Agentic App
variable "cosmotech_asset_agentic_app_chart_name" { default = "cosmotech-asset-agentic-app" }
variable "cosmotech_asset_agentic_app_chart_tag" { default = "0.2.0" }
variable "cosmotech_asset_agentic_app_image_name" { default = "cosmotech-asset-agentic-app" }
variable "cosmotech_asset_agentic_app_image_tag" { default = "0.3.1" }
variable "cosmotech_asset_agentic_app_storage_size" { default = 8 }
variable "cosmotech_asset_agentic_app_route_suffix" { default = "asset-agent" }


variable "cosmotech_asset_agentic_app_foundry_agent_name" { default = "changeme" }
variable "cosmotech_asset_agentic_app_foundry_project_name" { default = "csm-llm-agentic-asset" }
variable "cosmotech_asset_agentic_app_foundry_name" { default = "csm-llm-copilot-fc" }
variable "cosmotech_asset_agentic_app_foundry_subscription_id" { default = "changeme" }
variable "cosmotech_asset_agentic_app_foundry_entra_tenant_id" { default = "changeme" }
variable "cosmotech_asset_agentic_app_foundry_entra_client_id" { default = "changeme" }


## Cosmo Tech Asset Investment Planning API
variable "cosmotech_asset_investment_planning_api_chart_name" { default = "cosmotech-asset-investment-planning-api" }
variable "cosmotech_asset_investment_planning_api_chart_tag" { default = "0.2.0" }
variable "cosmotech_asset_investment_planning_api_image_name" { default = "cosmotech-asset-investment-planning-api" }
variable "cosmotech_asset_investment_planning_api_image_tag" { default = "1.0.1" }
variable "cosmotech_asset_investment_planning_api_storage_size" { default = 8 }


## Cosmo Tech Asset Investment Planning Webapp
variable "cosmotech_asset_investment_planning_webapp_chart_name" { default = "cosmotech-asset-investment-planning-webapp" }
variable "cosmotech_asset_investment_planning_webapp_chart_tag" { default = "0.2.0" }
variable "cosmotech_asset_investment_planning_webapp_image_name" { default = "cosmotech-asset-investment-planning-webapp" }
variable "cosmotech_asset_investment_planning_webapp_image_tag" { default = "1.0.1" }


## Cosmo Tech Business Webapp
variable "cosmotech_business_webapp_name" { default = "cosmotech-business-webapp" }
variable "cosmotech_business_webapp_route_suffix" { default = "webapp" }
variable "cosmotech_business_webapp_chart_name" { default = "cosmotech-business-webapp" }
variable "cosmotech_business_webapp_chart_tag" { default = "0.4.0" }
# variable "cosmotech_business_webapp_organization_id" { default = "" }
variable "cosmotech_business_webapp_extra_global_configuration" { default = {} }

## Webapp generic
variable "cosmotech_business_webapp_generic_image_name_server" { default = "cosmotech-business-webapp-server" }
variable "cosmotech_business_webapp_generic_image_tag_server" { default = "v7.6.2-vanilla" }
variable "cosmotech_business_webapp_generic_image_name_functions" { default = "cosmotech-business-webapp-functions" }
variable "cosmotech_business_webapp_generic_image_tag_functions" { default = "v7.6.2-vanilla" }
variable "powerbi_app_deploy" { default = false } ## Azure only

## Webapp Asset
variable "cosmotech_business_webapp_asset_image_name_server" { default = "cosmotech-asset-data-layer-webapp" }
variable "cosmotech_business_webapp_asset_image_tag_server" { default = "v1.0.0" }
variable "cosmotech_business_webapp_asset_image_name_functions" { default = "cosmotech-asset-data-layer-functions" }
variable "cosmotech_business_webapp_asset_image_tag_functions" { default = "v1.0.0" }



## Global
variable "registry" { default = "registry.cosmotech.com" }
variable "registry_auth_secret" { default = "registry-auth-cosmotech" }

variable "chart_prefix_product" { default = "product-charts/" }
variable "image_prefix_product" { default = "product/" }

variable "chart_prefix_thirdparty" { default = "proxy-chainguard-charts/" }
variable "image_prefix_thirdparty" { default = "proxy-chainguard/cosmotech/" }

variable "generic_shell_image_name" { default = "os-shell-iamguarded" }
variable "generic_shell_image_tag" { default = "latest" }

locals {
  module_storage_kob_tag   = "0.3.0"
  module_storage_azure_tag = "0.3.0"
  module_storage_aws_tag   = "main"
  module_storage_gcp_tag   = "main"
}
