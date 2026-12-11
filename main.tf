locals {
  tenant_namespace = "tenant-${var.tenant}"

  cluster_domain = "${var.cluster_name}.${var.domain_zone}"

  storage_class_name = "cosmotech-retain"
  persistences = {
    postgresql = {
      module     = "postgresql_cnpg_cluster"
      size       = var.tenant_type == "asset" ? var.postgresql_storage_size_asset : var.postgresql_storage_size
      main_name  = "${var.cluster_name}-${local.tenant_namespace}-postgresql"
      pvc_name   = "${local.tenant_namespace}-postgresql-1"
      create_pvc = false
    }
    seaweedfs-master = {
      module     = "chart_seaweedfs"
      size       = 32
      main_name  = "${var.cluster_name}-${local.tenant_namespace}-seaweedfs-master"
      pvc_name   = "pvc-${local.tenant_namespace}-seaweedfs-master"
      create_pvc = true
    }
    seaweedfs-volume = {
      module     = "chart_seaweedfs"
      size       = var.seaweedfs_storage_size
      main_name  = "${var.cluster_name}-${local.tenant_namespace}-seaweedfs-volume"
      pvc_name   = "pvc-${local.tenant_namespace}-seaweedfs-volume"
      create_pvc = true
    }
    redis-master = {
      module     = "chart_redis"
      size       = var.redis_storage_size
      main_name  = "${var.cluster_name}-${local.tenant_namespace}-redis-master"
      pvc_name   = "pvc-${local.tenant_namespace}-redis-master"
      create_pvc = true
    }
    redis-replica = {
      module     = "chart_redis"
      size       = var.redis_storage_size
      main_name  = "${var.cluster_name}-${local.tenant_namespace}-redis-replica"
      pvc_name   = "pvc-${local.tenant_namespace}-redis-replica"
      create_pvc = true
    }
    cosmotech-asset-data-layer = {
      module = "chart_cosmotech_asset_data_layer"
      size   = var.cosmotech_asset_data_layer_storage_size
      # main_name  = "${var.cluster_name}-${local.tenant_namespace}-cosmotech-asset-data-layer"
      # pvc_name   = "pvc-${var.cluster_name}-${local.tenant_namespace}-cosmotech-asset-data-layer"
      main_name  = "${var.cluster_name}-${local.tenant_namespace}-csm-adl"
      pvc_name   = "pvc-${var.cluster_name}-${local.tenant_namespace}-csm-adl"
      create_pvc = true
    }
    cosmotech-asset-agentic-app = {
      module     = "chart_cosmotech_asset_agentic_app"
      size       = var.cosmotech_asset_agentic_app_storage_size
      main_name  = "${var.cluster_name}-${local.tenant_namespace}-csm-aap"
      pvc_name   = "pvc-${var.cluster_name}-${local.tenant_namespace}-csm-aap"
      create_pvc = true
    }
    cosmotech-modeling-api = {
      module = "chart_cosmotech_modeling_api"
      size   = var.cosmotech_modeling_api_storage_size
      # main_name  = "${var.cluster_name}-${local.tenant_namespace}-cosmotech-modeling-api"
      # pvc_name   = "pvc-${var.cluster_name}-${local.tenant_namespace}-cosmotech-modeling-api"
      main_name  = "${var.cluster_name}-${local.tenant_namespace}-csm-mod-api"
      pvc_name   = "pvc-${var.cluster_name}-${local.tenant_namespace}-csm-mod-api"
      create_pvc = true
    }
  }

  # Keep only the persistences required for the current tenant type
  tenant_recipe_persistences = {
    for k, v in local.persistences : k => v
    if contains(local.tenant_recipe_modules, v.module)
  }

  internal_postgresql_database = "cosmotech"
}


module "kube_namespace" {
  source = "./modules/kube_namespace"

  tenant_namespace = local.tenant_namespace
  tenant_type      = var.tenant_type

  use_external_postgresql = var.use_external_postgresql
}


module "config_keycloak_realm" {
  count  = contains(local.tenant_recipe_modules, "config_keycloak_realm") ? 1 : 0
  source = "./modules/config_keycloak_realm"

  namespace                      = local.tenant_namespace
  cluster_domain                 = local.cluster_domain
  cosmotech_run_api_route_suffix = var.cosmotech_run_api_route_suffix
  tenant_recipe_modules          = local.tenant_recipe_modules

  # Webapp Keycloak client only when the recipe deploys the business webapp
  webapp_name = contains(local.tenant_recipe_modules, "chart_cosmotech_business_webapp") ? var.cosmotech_business_webapp_name : null

  mcp_enabled = contains(local.tenant_recipe_modules, "chart_cosmotech_asset_agentic_app") ? contains(local.tenant_recipe_modules, "chart_cosmotech_asset_agentic_app") : var.mcp_enabled
}


# Timer to wait for storage to be created before continue.
# Also used a general gateway before install next modules.
resource "time_sleep" "timer" {
  create_duration = "30s"

  depends_on = [
    module.storage,
  ]
}


module "postgresql_cnpg_cluster" {
  count  = contains(local.tenant_recipe_modules, "postgresql_cnpg_cluster") ? 1 : 0
  source = "./modules/postgresql_cnpg_cluster"

  namespace = local.tenant_namespace

  registry             = var.registry
  registry_auth_secret = var.registry_auth_secret

  postgresql_image_name = "${var.image_prefix_thirdparty}${var.postgresql_image_name}"
  postgresql_image_tag  = var.postgresql_image_tag

  size              = local.persistences.postgresql["size"]
  pvc               = local.persistences.postgresql["pvc_name"]
  pvc_storage_class = local.storage_class_name

  depends_on = [
    time_sleep.timer,
  ]
}


module "chart_seaweedfs" {
  count  = contains(local.tenant_recipe_modules, "chart_seaweedfs") ? 1 : 0
  source = "./modules/chart_seaweedfs"

  namespace = local.tenant_namespace

  registry             = var.registry
  registry_auth_secret = var.registry_auth_secret

  chart_repository = "oci://${var.registry}/${var.chart_prefix_thirdparty}"
  chart_name       = var.seaweedfs_chart_name
  chart_tag        = var.seaweedfs_chart_tag
  chart_release    = "seaweedfs"

  seaweedfs_image_name = "${var.image_prefix_thirdparty}${var.seaweedfs_image_name}"
  seaweedfs_image_tag  = var.seaweedfs_image_tag

  postgresql_image_name = "${var.image_prefix_thirdparty}${var.postgresql_image_name}"
  postgresql_image_tag  = var.postgresql_image_tag

  generic_shell_image_name = "${var.image_prefix_thirdparty}${var.generic_shell_image_name}"
  generic_shell_image_tag  = var.generic_shell_image_tag

  size_master              = local.persistences.seaweedfs-master["size"]
  pvc_master               = local.persistences.seaweedfs-master["pvc_name"]
  pvc_master_access_modes  = "ReadWriteOnce"
  pvc_master_storage_class = local.storage_class_name

  size_volume              = local.persistences.seaweedfs-volume["size"]
  pvc_volume               = local.persistences.seaweedfs-volume["pvc_name"]
  pvc_volume_access_modes  = "ReadWriteOnce"
  pvc_volume_storage_class = local.storage_class_name

  database_host = try(one(module.postgresql_cnpg_cluster[*].database_host), null)
  database_port = try(one(module.postgresql_cnpg_cluster[*].database_port), null)

  depends_on = [
    time_sleep.timer,
    module.postgresql_cnpg_cluster,
  ]
}


module "chart_argo_workflows" {
  count  = contains(local.tenant_recipe_modules, "chart_argo_workflows") ? 1 : 0
  source = "./modules/chart_argo_workflows"

  namespace = local.tenant_namespace

  registry             = var.registry
  registry_auth_secret = var.registry_auth_secret

  chart_repository = "oci://${var.registry}/${var.chart_prefix_thirdparty}"
  chart_name       = var.argo_workflows_chart_name
  chart_tag        = var.argo_workflows_chart_tag
  chart_release    = "argo-workflows"

  argo_workflows_image_prefix = "${var.image_prefix_thirdparty}${var.argo_workflows_image_prefix}"
  argo_workflows_image_tag    = var.argo_workflows_image_tag

  postgresql_image_name = "${var.image_prefix_thirdparty}${var.postgresql_image_name}"
  postgresql_image_tag  = var.postgresql_image_tag

  database_host   = try(one(module.postgresql_cnpg_cluster[*].database_host), null)
  database_port   = try(one(module.postgresql_cnpg_cluster[*].database_port), null)
  database_name   = try(one(module.postgresql_cnpg_cluster[*].database_argo_workflows_name), null)
  database_user   = try(one(module.postgresql_cnpg_cluster[*].database_argo_workflows_user), null)
  database_secret = try(one(module.postgresql_cnpg_cluster[*].database_argo_workflows_secret), null)

  s3_host                = try(one(module.chart_seaweedfs[*].s3_host), null)
  s3_port                = try(one(module.chart_seaweedfs[*].s3_port), null)
  s3_bucket              = try(one(module.chart_seaweedfs[*].s3_argo_workflows_bucket), null)
  s3_secret              = try(one(module.chart_seaweedfs[*].s3_secret), null)
  s3_secret_key_username = try(one(module.chart_seaweedfs[*].s3_secret_key_argo_workflows_username), null)
  s3_secret_key_password = try(one(module.chart_seaweedfs[*].s3_secret_key_argo_workflows_password), null)

  depends_on = [
    time_sleep.timer,
    module.chart_seaweedfs,
    module.postgresql_cnpg_cluster,
  ]
}


module "chart_redis" {
  count  = contains(local.tenant_recipe_modules, "chart_redis") ? 1 : 0
  source = "./modules/chart_redis"

  namespace = local.tenant_namespace

  registry             = var.registry
  registry_auth_secret = var.registry_auth_secret

  chart_repository = "oci://${var.registry}/${var.chart_prefix_thirdparty}"
  chart_name       = var.redis_chart_name
  chart_tag        = var.redis_chart_tag
  chart_release    = "redis"

  redis_image_name = "${var.image_prefix_thirdparty}${var.redis_image_name}"
  redis_image_tag  = var.redis_image_tag

  generic_shell_image_name = "${var.image_prefix_thirdparty}${var.generic_shell_image_name}"
  generic_shell_image_tag  = var.generic_shell_image_tag

  size_master              = local.persistences.redis-master["size"]
  pvc_master               = local.persistences.redis-master["pvc_name"]
  pvc_master_storage_class = local.storage_class_name

  size_replica              = local.persistences.redis-replica["size"]
  pvc_replica               = local.persistences.redis-replica["pvc_name"]
  pvc_replica_storage_class = local.storage_class_name

  depends_on = [
    time_sleep.timer,
  ]
}


module "chart_cosmotech_gateway" {
  count  = contains(local.tenant_recipe_modules, "chart_cosmotech_gateway") ? 1 : 0
  source = "./modules/chart_cosmotech_gateway"

  namespace = local.tenant_namespace

  registry             = var.registry
  registry_auth_secret = var.registry_auth_secret

  chart_repository = "oci://${var.registry}/${var.chart_prefix_product}"
  chart_name       = var.cosmotech_gateway_chart_name
  chart_tag        = var.cosmotech_gateway_chart_tag
  chart_release    = "cosmotech-gateway"

  cosmotech_gateway_image_name = "${var.image_prefix_product}${var.cosmotech_gateway_image_name}"
  cosmotech_gateway_image_tag  = var.cosmotech_gateway_image_tag

  cluster_domain = local.cluster_domain

  keycloak_gateway_client_id = try(one(module.config_keycloak_realm[*].keycloak_gateway_client_id), null)

  tenant_recipe_modules = local.tenant_recipe_modules


  cosmotech_run_api_service_address = try(one(module.chart_cosmotech_run_api[*].service_address), null)
  cosmotech_run_api_route_suffix    = var.cosmotech_run_api_route_suffix

  cosmotech_modeling_api_service_address = try(one(module.chart_cosmotech_modeling_api[*].service_address), null)
  cosmotech_modeling_api_route_suffix    = var.cosmotech_modeling_api_route_suffix

  cosmotech_asset_data_layer_service_address = try(one(module.chart_cosmotech_asset_data_layer[*].service_address), null)
  cosmotech_asset_data_layer_route_suffix    = var.cosmotech_asset_data_layer_route_suffix

  cosmotech_asset_agentic_app_service_address = try(one(module.chart_cosmotech_asset_agentic_app[*].service_address), null)
  cosmotech_asset_agentic_app_route_suffix    = var.cosmotech_asset_agentic_app_route_suffix

  cosmotech_babylon_api_service_address = try(one(module.chart_cosmotech_babylon_api[*].service_address), null)
  cosmotech_babylon_api_route_suffix    = var.cosmotech_babylon_api_route_suffix

  # cosmotech_business_webapp_service_address = try(one(module.chart_cosmotech_business_webapp[*].service_address), null)
  # cosmotech_business_webapp_route_suffix    = var.cosmotech_business_webapp_route_suffix


  depends_on = [
    time_sleep.timer,
    module.chart_cosmotech_run_api,
    module.chart_cosmotech_modeling_api,
    module.chart_cosmotech_asset_data_layer,
    module.chart_cosmotech_asset_agentic_app,
    module.chart_cosmotech_babylon_api,
    module.config_keycloak_realm,
  ]
}


module "chart_cosmotech_run_api" {
  count  = contains(local.tenant_recipe_modules, "chart_cosmotech_run_api") ? 1 : 0
  source = "./modules/chart_cosmotech_run_api"

  namespace = local.tenant_namespace

  registry             = var.registry
  registry_auth_secret = var.registry_auth_secret

  chart_repository = "oci://${var.registry}/${var.chart_prefix_product}"
  chart_name       = var.cosmotech_run_api_chart_name
  chart_tag        = var.cosmotech_run_api_chart_tag
  chart_release    = "cosmotech-run-api-${local.tenant_namespace}"
  # chart_release  = "cosmotech-run-api"

  # mcp_enabled                         = var.mcp_enabled
  # mcp_dashboard_enabled               = var.mcp_dashboard_enabled
  mcp_enabled                         = contains(local.tenant_recipe_modules, "chart_cosmotech_asset_agentic_app") ? contains(local.tenant_recipe_modules, "chart_cosmotech_asset_agentic_app") : var.mcp_enabled
  mcp_paths_to_exclude                = var.mcp_paths_to_exclude
  mcp_required_approval               = var.mcp_required_approval
  api_compression_response_enabled    = var.api_compression_response_enabled
  api_compression_response_min_size   = var.api_compression_response_min_size
  api_compression_response_mime_types = var.api_compression_response_mime_types
  api_security_debug                  = var.api_security_debug

  cosmotech_run_api_image_name = "${var.image_prefix_product}${var.cosmotech_run_api_image_name}"
  cosmotech_run_api_image_tag  = var.cosmotech_run_api_image_tag

  # use_external_postgresql      = var.use_external_postgresql
  # external_postgresql_host     = var.external_postgresql_host
  # external_postgresql_port     = var.external_postgresql_port
  # external_postgresql_username = var.external_postgresql_username
  # external_postgresql_password = var.external_postgresql_password

  # internal_postgresql_host       = try(one(module.postgresql_cnpg_cluster[*].database_host), null)
  # internal_postgresql_port       = try(one(module.postgresql_cnpg_cluster[*].database_port), null)
  # internal_postgresql_image_name = "${var.image_prefix_thirdparty}${var.postgresql_image_name}"
  # internal_postgresql_image_tag  = var.postgresql_image_tag

  use_external_postgresql        = var.use_external_postgresql
  internal_postgresql_image_name = "${var.image_prefix_thirdparty}${var.postgresql_image_name}"
  internal_postgresql_image_tag  = var.postgresql_image_tag
  database_host                  = var.use_external_postgresql == true ? var.external_postgresql_host : try(one(module.postgresql_cnpg_cluster[*].database_host), null)
  database_port                  = var.use_external_postgresql == true ? var.external_postgresql_port : try(one(module.postgresql_cnpg_cluster[*].database_port), null)
  database_username              = var.use_external_postgresql == true ? var.external_postgresql_username : try(one(module.postgresql_cnpg_cluster[*].database_username), null)
  database_password              = var.use_external_postgresql == true ? var.external_postgresql_password : try(one(module.postgresql_cnpg_cluster[*].database_password), null)
  database_name                  = var.use_external_postgresql == true ? local.tenant_namespace : local.internal_postgresql_database

  s3_host                = try(one(module.chart_seaweedfs[*].s3_host), null)
  s3_port                = try(one(module.chart_seaweedfs[*].s3_port), null)
  s3_bucket              = try(one(module.chart_seaweedfs[*].s3_cosmotech_api_bucket), null)
  s3_secret              = try(one(module.chart_seaweedfs[*].s3_secret), null)
  s3_secret_key_username = try(one(module.chart_seaweedfs[*].s3_secret_key_cosmotech_api_username), null)
  s3_secret_key_password = try(one(module.chart_seaweedfs[*].s3_secret_key_cosmotech_api_password), null)

  tenant_recipe_modules = local.tenant_recipe_modules

  cluster_domain = local.cluster_domain

  keycloak_api_client_id       = try(one(module.config_keycloak_realm[*].keycloak_api_client_id), null)
  keycloak_api_client_secret   = try(one(module.config_keycloak_realm[*].keycloak_api_client_secret), null)
  keycloak_admin_client_id     = try(one(module.config_keycloak_realm[*].keycloak_admin_client_id), null)
  keycloak_admin_client_secret = try(one(module.config_keycloak_realm[*].keycloak_admin_client_secret), null)

  cosmotech_run_api_route_suffix = var.cosmotech_run_api_route_suffix

  depends_on = [
    time_sleep.timer,
    module.chart_redis,
    module.chart_argo_workflows,
    module.config_harbor_project,
    module.config_keycloak_realm,
  ]
}

module "chart_cosmotech_modeling_api" {
  count  = contains(local.tenant_recipe_modules, "chart_cosmotech_modeling_api") ? 1 : 0
  source = "./modules/chart_cosmotech_modeling_api"

  namespace = local.tenant_namespace

  registry             = var.registry
  registry_auth_secret = var.registry_auth_secret

  chart_repository = "oci://${var.registry}/${var.chart_prefix_product}"
  chart_name       = var.cosmotech_modeling_api_chart_name
  chart_tag        = var.cosmotech_modeling_api_chart_tag
  chart_release    = "cosmotech-modeling-api"

  cosmotech_modeling_api_image_name = "${var.image_prefix_product}${var.cosmotech_modeling_api_image_name}"
  cosmotech_modeling_api_image_tag  = var.cosmotech_modeling_api_image_tag

  pvc = local.persistences.cosmotech-modeling-api["pvc_name"]

  s3_host                = try(one(module.chart_seaweedfs[*].s3_host), null)
  s3_port                = try(one(module.chart_seaweedfs[*].s3_port), null)
  s3_bucket              = try(one(module.chart_seaweedfs[*].s3_argo_workflows_bucket), null)
  s3_secret              = try(one(module.chart_seaweedfs[*].s3_secret), null)
  s3_secret_key_username = try(one(module.chart_seaweedfs[*].s3_secret_key_argo_workflows_username), null)
  s3_secret_key_password = try(one(module.chart_seaweedfs[*].s3_secret_key_argo_workflows_password), null)

  cluster_domain = local.cluster_domain

  depends_on = [
    time_sleep.timer,
    module.chart_argo_workflows,
    module.chart_seaweedfs,
  ]
}


module "chart_cosmotech_babylon_api" {
  count  = contains(local.tenant_recipe_modules, "chart_cosmotech_babylon_api") ? 1 : 0
  source = "./modules/chart_cosmotech_babylon_api"

  namespace = local.tenant_namespace

  registry             = var.registry
  registry_auth_secret = var.registry_auth_secret

  chart_repository = "oci://${var.registry}/${var.chart_prefix_product}"
  chart_name       = var.cosmotech_babylon_api_chart_name
  chart_tag        = var.cosmotech_babylon_api_chart_tag
  chart_release    = "cosmotech-babylon-api"

  cosmotech_babylon_api_image_name = "${var.image_prefix_product}${var.cosmotech_babylon_api_image_name}"
  cosmotech_babylon_api_image_tag  = var.cosmotech_babylon_api_image_tag

  allowed_git_hosts  = var.cosmotech_babylon_api_allowed_git_hosts
  worker_secret_name = var.cosmotech_babylon_api_worker_secret_name

  depends_on = [
    time_sleep.timer,
    module.chart_cosmotech_run_api
  ]
}


module "chart_cosmotech_asset_data_layer" {
  count  = contains(local.tenant_recipe_modules, "chart_cosmotech_asset_data_layer") ? 1 : 0
  source = "./modules/chart_cosmotech_asset_data_layer"

  namespace = local.tenant_namespace

  registry             = var.registry
  registry_auth_secret = var.registry_auth_secret

  chart_repository = "oci://${var.registry}/${var.chart_prefix_product}"
  chart_name       = var.cosmotech_asset_data_layer_chart_name
  chart_tag        = var.cosmotech_asset_data_layer_chart_tag
  chart_release    = "cosmotech-asset-data-layer"
  # chart_release = "cosmotech-adl"

  tenant_recipe_modules = local.tenant_recipe_modules

  cosmotech_asset_data_layer_image_name = "${var.image_prefix_product}${var.cosmotech_asset_data_layer_image_name}"
  cosmotech_asset_data_layer_image_tag  = var.cosmotech_asset_data_layer_image_tag

  persistence_size  = local.persistences.cosmotech-asset-data-layer["size"]
  persistence_pvc   = local.persistences.cosmotech-asset-data-layer["pvc_name"]
  pvc_storage_class = local.storage_class_name

  # Reuse the same database from cosmotech-run-api
  use_external_postgresql        = var.use_external_postgresql
  internal_postgresql_image_name = "${var.image_prefix_thirdparty}${var.postgresql_image_name}"
  internal_postgresql_image_tag  = var.postgresql_image_tag
  database_host                  = var.use_external_postgresql == true ? var.external_postgresql_host : try(one(module.postgresql_cnpg_cluster[*].database_host), null)
  database_port                  = var.use_external_postgresql == true ? var.external_postgresql_port : try(one(module.postgresql_cnpg_cluster[*].database_port), null)
  database_username              = var.use_external_postgresql == true ? var.external_postgresql_username : try(one(module.postgresql_cnpg_cluster[*].database_username), null)
  database_password              = var.use_external_postgresql == true ? var.external_postgresql_password : try(one(module.postgresql_cnpg_cluster[*].database_password), null)
  database_name                  = var.use_external_postgresql == true ? local.tenant_namespace : local.internal_postgresql_database
  database_admin_username        = try(one(module.chart_cosmotech_run_api[*].database_admin_username), null)
  database_admin_password        = try(one(module.chart_cosmotech_run_api[*].database_admin_password), null)

  s3_host                = try(one(module.chart_seaweedfs[*].s3_host), null)
  s3_port                = try(one(module.chart_seaweedfs[*].s3_port), null)
  s3_bucket              = try(one(module.chart_seaweedfs[*].s3_cosmotech_api_bucket), null)
  s3_secret              = try(one(module.chart_seaweedfs[*].s3_secret), null)
  s3_secret_key_username = try(one(module.chart_seaweedfs[*].s3_secret_key_cosmotech_api_username), null)
  s3_secret_key_password = try(one(module.chart_seaweedfs[*].s3_secret_key_cosmotech_api_password), null)

  cluster_domain = local.cluster_domain

  keycloak_client_id = try(one(module.config_keycloak_realm[*].keycloak_api_client_id), null)

  cosmotech_run_api_service_address = try(one(module.chart_cosmotech_run_api[*].service_address), null)
  cosmotech_run_api_client_id       = try(one(module.config_keycloak_realm[*].keycloak_api_client_id), null)
  cosmotech_run_api_client_secret   = try(one(module.config_keycloak_realm[*].keycloak_api_client_secret), null)

  # cosmotech_asset_agentic_app_route_suffix = var.cosmotech_asset_agentic_app_route_suffix
  # cosmotech_run_api_route_suffix          = var.cosmotech_run_api_route_suffix
  cosmotech_asset_data_layer_route_suffix = var.cosmotech_asset_data_layer_route_suffix
  # cosmotech_business_webapp_route_suffix  = var.cosmotech_business_webapp_route_suffix

  depends_on = [
    time_sleep.timer,
    module.chart_cosmotech_run_api,
    module.config_keycloak_realm,
  ]
}


module "chart_cosmotech_asset_agentic_app" {
  count  = contains(local.tenant_recipe_modules, "chart_cosmotech_asset_agentic_app") ? 1 : 0
  source = "./modules/chart_cosmotech_asset_agentic_app"

  namespace = local.tenant_namespace

  registry             = var.registry
  registry_auth_secret = var.registry_auth_secret

  chart_repository = "oci://${var.registry}/${var.chart_prefix_product}"
  chart_name       = var.cosmotech_asset_agentic_app_chart_name
  chart_tag        = var.cosmotech_asset_agentic_app_chart_tag
  chart_release    = "cosmotech-asset-agentic-app"

  tenant_recipe_modules = local.tenant_recipe_modules

  cosmotech_asset_agentic_app_image_name = "${var.image_prefix_product}${var.cosmotech_asset_agentic_app_image_name}"
  cosmotech_asset_agentic_app_image_tag  = var.cosmotech_asset_agentic_app_image_tag

  persistence_size  = local.persistences.cosmotech-asset-agentic-app["size"]
  persistence_pvc   = local.persistences.cosmotech-asset-agentic-app["pvc_name"]
  pvc_storage_class = local.storage_class_name

  cluster_domain = local.cluster_domain

  keycloak_client_id = try(one(module.config_keycloak_realm[*].keycloak_webapp_client_id), null)

  # cosmotech_run_api_service_address = try(one(module.chart_cosmotech_run_api[*].service_address), null)
  # cosmotech_run_api_client_id       = try(one(module.config_keycloak_realm[*].keycloak_api_client_id), null)
  # cosmotech_run_api_client_secret   = try(one(module.config_keycloak_realm[*].keycloak_api_client_secret), null)

  # cosmotech_asset_agentic_app_route_suffix = var.cosmotech_asset_agentic_app_route_suffix

  # cosmotech_business_webapp_service_address = try(one(module.chart_cosmotech_business_webapp[*].service_address), null)
  # cosmotech_business_webapp_service_address = "cosmotech-business-webapp-server.${local.tenant_namespace}.svc.cluster.local:80"

  # cosmotech_business_webapp_url = "https://${local.cluster_domain}/${local.tenant_namespace}/${var.cosmotech_business_webapp_route_suffix}"


  cosmotech_asset_agentic_app_route_suffix = var.cosmotech_asset_agentic_app_route_suffix
  cosmotech_run_api_route_suffix           = var.cosmotech_run_api_route_suffix
  cosmotech_asset_data_layer_route_suffix  = var.cosmotech_asset_data_layer_route_suffix
  cosmotech_business_webapp_route_suffix   = var.cosmotech_business_webapp_route_suffix

  cosmotech_asset_agentic_app_foundry_name            = var.cosmotech_asset_agentic_app_foundry_name
  cosmotech_asset_agentic_app_foundry_subscription_id = var.cosmotech_asset_agentic_app_foundry_subscription_id

  depends_on = [
    time_sleep.timer,
    module.config_keycloak_realm,
  ]
}


module "chart_cosmotech_business_webapp" {
  count  = contains(local.tenant_recipe_modules, "chart_cosmotech_business_webapp") ? 1 : 0
  source = "./modules/chart_cosmotech_business_webapp"

  namespace      = local.tenant_namespace
  cluster_domain = local.cluster_domain

  webapp_name          = var.cosmotech_business_webapp_name
  registry             = var.registry
  registry_auth_secret = var.registry_auth_secret

  chart_repository = "oci://${var.registry}/${var.chart_prefix_product}"
  chart_name       = var.cosmotech_business_webapp_chart_name
  chart_tag        = var.cosmotech_business_webapp_chart_tag

  image_prefix_product = var.image_prefix_product

  image_name_server = (
    var.tenant_type == "run" ? var.cosmotech_business_webapp_generic_image_name_server :
    var.tenant_type == "asset" ? var.cosmotech_business_webapp_asset_image_name_server :
    var.cosmotech_business_webapp_generic_image_name_server
  )

  image_tag_server = (
    var.tenant_type == "run" ? var.cosmotech_business_webapp_generic_image_tag_server :
    var.tenant_type == "asset" ? var.cosmotech_business_webapp_asset_image_tag_server :
    var.cosmotech_business_webapp_generic_image_tag_server
  )

  image_name_functions = (
    var.tenant_type == "run" ? var.cosmotech_business_webapp_generic_image_name_functions :
    var.tenant_type == "asset" ? var.cosmotech_business_webapp_asset_image_name_functions :
    var.cosmotech_business_webapp_generic_image_name_functions
  )

  image_tag_functions = (
    var.tenant_type == "run" ? var.cosmotech_business_webapp_generic_image_tag_functions :
    var.tenant_type == "asset" ? var.cosmotech_business_webapp_asset_image_tag_functions :
    var.cosmotech_business_webapp_generic_image_tag_functions
  )

  keycloak_client_id    = try(one(module.config_keycloak_realm[*].keycloak_webapp_client_id), null)
  organization_id       = try(one(module.config_cosmotech_organization[*].organization_id), null)
  tenant_recipe_modules = local.tenant_recipe_modules
  powerbi_tenant_id     = contains(local.tenant_recipe_modules, "config_powerbi_app") ? var.azure_entra_tenant_id : ""

  cosmotech_asset_agentic_app_route_suffix = var.cosmotech_asset_agentic_app_route_suffix
  cosmotech_run_api_route_suffix           = var.cosmotech_run_api_route_suffix
  cosmotech_asset_data_layer_route_suffix  = var.cosmotech_asset_data_layer_route_suffix
  cosmotech_business_webapp_route_suffix   = var.cosmotech_business_webapp_route_suffix

  cosmotech_asset_data_layer_enabled = contains(local.tenant_recipe_modules, "chart_cosmotech_asset_data_layer")

  mcp_enabled                                         = contains(local.tenant_recipe_modules, "chart_cosmotech_asset_agentic_app") ? contains(local.tenant_recipe_modules, "chart_cosmotech_asset_agentic_app") : var.mcp_enabled
  cosmotech_asset_agentic_app_foundry_agent_name      = var.cosmotech_asset_agentic_app_foundry_agent_name
  cosmotech_asset_agentic_app_foundry_name            = var.cosmotech_asset_agentic_app_foundry_name
  cosmotech_asset_agentic_app_foundry_project_name    = var.cosmotech_asset_agentic_app_foundry_project_name
  cosmotech_asset_agentic_app_foundry_entra_tenant_id = var.cosmotech_asset_agentic_app_foundry_entra_tenant_id
  cosmotech_asset_agentic_app_foundry_entra_client_id = var.cosmotech_asset_agentic_app_foundry_entra_client_id

  extra_global_configuration = var.cosmotech_business_webapp_extra_global_configuration

  depends_on = [
    time_sleep.timer,
    module.config_keycloak_realm,
    module.chart_cosmotech_run_api,
    module.chart_cosmotech_asset_data_layer,
  ]
}


module "chart_cosmotech_asset_investment_planning_api" {
  count  = contains(local.tenant_recipe_modules, "chart_cosmotech_asset_investment_planning_api") ? 1 : 0
  source = "./modules/chart_cosmotech_asset_investment_planning_api"

  namespace = local.tenant_namespace

  registry             = var.registry
  registry_auth_secret = var.registry_auth_secret

  chart_repository = "oci://${var.registry}/${var.chart_prefix_product}"
  chart_name       = var.cosmotech_asset_investment_planning_api_chart_name
  chart_tag        = var.cosmotech_asset_investment_planning_api_chart_tag
  chart_release    = "cosmotech-asset-investment-planning-api"

  cosmotech_asset_investment_planning_api_image_name = "${var.image_prefix_product}${var.cosmotech_asset_investment_planning_api_image_name}"
  cosmotech_asset_investment_planning_api_image_tag  = var.cosmotech_asset_investment_planning_api_image_tag

  use_external_postgresql        = var.use_external_postgresql
  internal_postgresql_image_name = "${var.image_prefix_thirdparty}${var.postgresql_image_name}"
  internal_postgresql_image_tag  = var.postgresql_image_tag
  database_host                  = var.use_external_postgresql == true ? var.external_postgresql_host : try(one(module.postgresql_cnpg_cluster[*].database_host), null)
  database_port                  = var.use_external_postgresql == true ? var.external_postgresql_port : try(one(module.postgresql_cnpg_cluster[*].database_port), null)
  database_username              = var.use_external_postgresql == true ? var.external_postgresql_username : try(one(module.postgresql_cnpg_cluster[*].database_username), null)
  database_password              = var.use_external_postgresql == true ? var.external_postgresql_password : try(one(module.postgresql_cnpg_cluster[*].database_password), null)
  database_name                  = var.use_external_postgresql == true ? local.tenant_namespace : local.internal_postgresql_database

  cluster_domain = local.cluster_domain

  depends_on = [
    time_sleep.timer,
    module.postgresql_cnpg_cluster,
    module.config_keycloak_realm,
  ]
}


module "chart_cosmotech_asset_investment_planning_webapp" {
  count  = contains(local.tenant_recipe_modules, "chart_cosmotech_asset_investment_planning_webapp") ? 1 : 0
  source = "./modules/chart_cosmotech_asset_investment_planning_webapp"

  namespace = local.tenant_namespace

  registry             = var.registry
  registry_auth_secret = var.registry_auth_secret

  chart_repository = "oci://${var.registry}/${var.chart_prefix_product}"
  chart_name       = var.cosmotech_asset_investment_planning_webapp_chart_name
  chart_tag        = var.cosmotech_asset_investment_planning_webapp_chart_tag
  chart_release    = "cosmotech-asset-investment-planning-webapp"

  cosmotech_asset_investment_planning_webapp_image_name = "${var.image_prefix_product}${var.cosmotech_asset_investment_planning_webapp_image_name}"
  cosmotech_asset_investment_planning_webapp_image_tag  = var.cosmotech_asset_investment_planning_webapp_image_tag

  cluster_domain = local.cluster_domain

  depends_on = [
    time_sleep.timer,
    module.chart_cosmotech_asset_investment_planning_api,
  ]
}


## Cosmo Tech PowerBI app registration (optional: "run" recipe only, Azure only, powerbi_app_deploy = true)
module "config_powerbi_app" {
  count  = contains(local.tenant_recipe_modules, "config_powerbi_app") && var.cloud_provider == "azure" && var.powerbi_app_deploy ? 1 : 0
  source = "./modules/config_powerbi_app"

  cluster_name = var.cluster_name
  namespace    = local.tenant_namespace
  webapp_name  = var.cosmotech_business_webapp_name

  depends_on = [
    module.kube_namespace,
  ]
}


module "config_grafana_dashboard" {
  count  = contains(local.tenant_recipe_modules, "config_grafana_dashboard") ? 1 : 0
  source = "./modules/config_grafana_dashboard"

  namespace      = local.tenant_namespace
  cluster_domain = local.cluster_domain
  secret_redis   = try(one(module.chart_redis[*].redis_secret), null)

  depends_on = [
    module.chart_cosmotech_run_api
  ]
}


module "config_harbor_project" {
  count  = contains(local.tenant_recipe_modules, "config_harbor_project") ? 1 : 0
  source = "./modules/config_harbor_project"

  namespace      = local.tenant_namespace
  cluster_domain = local.cluster_domain
}


module "config_superset_oauth_provider" {
  count  = contains(local.tenant_recipe_modules, "config_superset_oauth_provider") ? 1 : 0
  source = "./modules/config_superset_oauth_provider"

  namespace      = local.tenant_namespace
  cluster_domain = local.cluster_domain

  depends_on = [
    module.config_keycloak_realm
  ]
}


module "config_cosmotech_organization" {
  count  = contains(local.tenant_recipe_modules, "config_cosmotech_organization") ? 1 : 0
  source = "./modules/config_cosmotech_organization"

  namespace      = local.tenant_namespace
  cluster_domain = local.cluster_domain

  cosmotech_run_api_url = "https://${local.cluster_domain}/${local.tenant_namespace}/${var.cosmotech_run_api_route_suffix}/organizations"

  keycloak_babylon_client_id     = try(one(module.config_keycloak_realm[*].keycloak_babylon_client_id), null)
  keycloak_babylon_client_secret = try(one(module.config_keycloak_realm[*].keycloak_babylon_client_secret), null)

  depends_on = [
    module.chart_cosmotech_gateway,
    # module.chart_cosmotech_run_api
  ]
}
