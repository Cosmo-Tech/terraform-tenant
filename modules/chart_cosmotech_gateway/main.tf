locals {
  chart_values_file = templatefile("${path.module}/templates/values.yaml", local.chart_values)
  chart_values = {
    NAMESPACE                             = var.namespace
    ERROR_PAGE_BACK_URL                   = var.webapp_url_suffix != null ? var.webapp_url_suffix : "/"
    ADDITIONAL_PUBLIC_ENDPOINTS           = var.additional_public_endpoints
    REGISTRY                              = var.registry
    REGISTRY_AUTH_SECRET                  = var.registry_auth_secret
    COSMOTECH_GATEWAY_IMAGE_NAME          = var.cosmotech_gateway_image_name
    COSMOTECH_GATEWAY_IMAGE_TAG           = var.cosmotech_gateway_image_tag
    CLUSTER_DOMAIN                        = var.cluster_domain
    KEYCLOAK_GATEWAY_CLIENT_ID            = var.keycloak_gateway_client_id
    GATEWAY_ROUTES                        = local.gateway_routes
    GATEWAY_OPENAPI_SERVER_URLS           = local.gateway_openapi_server_urls
    GATEWAY_SWAGGER_URLS                  = local.gateway_swagger_urls
    GATEWAY_RESOURCE_METADATA_DEFINITIONS = local.resource_metadata_definitions
  }

  # Cosmo Tech Run API
  cosmotech_run_api_service_host = try(split("/", var.cosmotech_run_api_service_address)[0], "")
  cosmotech_run_api_service_path = try(trimprefix(var.cosmotech_run_api_service_address, local.cosmotech_run_api_service_host), "")

  # Cosmo Tech Asset Data Layer
  cosmotech_asset_data_layer_service_host = try(split("/", var.cosmotech_asset_data_layer_service_address)[0], "")
  cosmotech_asset_data_layer_service_path = try(trimprefix(var.cosmotech_asset_data_layer_service_address, local.cosmotech_asset_data_layer_service_host), "")

  # Cosmo Tech Asset Agentic App
  cosmotech_asset_agentic_app_service_host = try(split("/", var.cosmotech_asset_agentic_app_service_address)[0], "")
  cosmotech_asset_agentic_app_service_path = try(trimprefix(var.cosmotech_asset_agentic_app_service_address, local.cosmotech_asset_agentic_app_service_host), "")

  # # Cosmo Tech Business Webapp
  # cosmotech_business_webapp_service_host = try(split("/", var.cosmotech_business_webapp_service_address)[0], "")
  # cosmotech_business_webapp_service_path = try(trimprefix(var.cosmotech_business_webapp_service_address, local.cosmotech_business_webapp_service_host), "")


  run_api_enabled           = contains(var.tenant_recipe_modules, "chart_cosmotech_run_api")
  modeling_api_enabled      = contains(var.tenant_recipe_modules, "chart_cosmotech_modeling_api")
  asset_data_layer_enabled  = contains(var.tenant_recipe_modules, "chart_cosmotech_asset_data_layer")
  asset_agentic_app_enabled = contains(var.tenant_recipe_modules, "chart_cosmotech_asset_agentic_app") && var.mcp_enabled
  babylon_api_enabled       = contains(var.tenant_recipe_modules, "chart_cosmotech_babylon_api")
  # business_webapp_enabled   = contains(var.tenant_recipe_modules, "chart_cosmotech_business_webapp")


  # Each service declares its own routes, OpenAPI route and Swagger entry, only when its module is part of the tenant recipe.

  # Cosmo Tech Run API: API served under /<suffix>/**, OpenAPI contract read from the service path
  run_api_routes = local.run_api_enabled ? [
    {
      id         = "cosmotech-run-api"
      uri        = "http://${local.cosmotech_run_api_service_host}"
      predicates = ["Path=/${var.cosmotech_run_api_route_suffix}/**"]
      filters    = []
    },
    {
      id         = "cosmotech-run-api-openapi"
      uri        = "http://${local.cosmotech_run_api_service_host}"
      predicates = ["Path=/openapi/cosmotech-run-api"]
      filters    = ["RewritePath=^/${var.namespace}/openapi/cosmotech-run-api$, ${local.cosmotech_run_api_service_path}/openapi.yaml"]
    },
    {
      id  = "seaweedfs-presigned-download"
      uri = "http://${var.seaweedfs_service_address}"
      predicates = [
        "Path=/${var.seaweedfs_service_route_suffix}/**",
        "Method=GET,HEAD",
        "Query=X-Amz-Signature",
        "Query=X-Amz-Algorithm, AWS4-HMAC-SHA256",
        "Query=X-Amz-Credential",
        "Query=X-Amz-Expires",
      ]
      filters = [
        "SetRequestHostHeader=${var.seaweedfs_service_address}",
        "RemoveRequestHeader=Authorization",
        "RewritePath=^/(${var.namespace}/)?${var.seaweedfs_service_route_suffix}/(?<segment>.*), /${var.seaweedfs_service_output_bucket_name}/$\\{segment}",
      ]
    },
  ] : []


  # Cosmo Tech Modeling API: API served under /<suffix>/**, prefix stripped before forwarding
  modeling_api_routes = local.modeling_api_enabled ? [
    {
      id         = "cosmotech-modeling-api"
      uri        = "http://${var.cosmotech_modeling_api_service_address}"
      predicates = ["Path=/${var.cosmotech_modeling_api_route_suffix}/**"]
      filters    = ["StripPrefix=2"]
    },
    {
      id         = "cosmotech-modeling-api-openapi"
      uri        = "http://${var.cosmotech_modeling_api_service_address}"
      predicates = ["Path=/openapi/cosmotech-modeling-api"]
      filters    = ["RewritePath=^/${var.namespace}/openapi/cosmotech-modeling-api$, /openapi.yaml"]
    },
  ] : []


  # Cosmo Tech Babylon API: API served under /<suffix>/**, prefix stripped before forwarding
  babylon_api_routes = local.babylon_api_enabled ? [
    {
      id         = "cosmotech-babylon-api"
      uri        = "http://${var.cosmotech_babylon_api_service_address}"
      predicates = ["Path=/${var.cosmotech_babylon_api_route_suffix}/**"]
      filters    = ["StripPrefix=2"]
    },
    {
      id         = "cosmotech-babylon-api-openapi"
      uri        = "http://${var.cosmotech_babylon_api_service_address}"
      predicates = ["Path=/openapi/cosmotech-babylon-api"]
      filters    = ["RewritePath=^/${var.namespace}/openapi/cosmotech-babylon-api$, /openapi.json"]
    },
  ] : []


  # Cosmo Tech Asset Data Layer API: API served under /<suffix>/**, service path /<namespace>/asset, OpenAPI contract at /openapi.json
  asset_data_layer_routes = local.asset_data_layer_enabled ? [
    {
      id         = "cosmotech-asset-data-layer"
      uri        = "http://${local.cosmotech_asset_data_layer_service_host}"
      predicates = ["Path=/${var.cosmotech_asset_data_layer_route_suffix}/**"]
      filters    = ["RewritePath=^/${var.namespace}/${var.cosmotech_asset_data_layer_route_suffix}/(?<segment>.*), ${local.cosmotech_asset_data_layer_service_path}/$\\{segment}"]
    },
    {
      id         = "cosmotech-asset-data-layer-openapi"
      uri        = "http://${local.cosmotech_asset_data_layer_service_host}"
      predicates = ["Path=/openapi/cosmotech-asset-data-layer"]
      filters    = ["RewritePath=^/${var.namespace}/openapi/cosmotech-asset-data-layer$, ${local.cosmotech_asset_data_layer_service_path}/openapi.json"]
    },
  ] : []


  # Cosmo Tech Asset Agentic App: API served under /<suffix>/**, service path /<namespace>/asset-agentic, OpenAPI contract at /openapi.json
  asset_agentic_app_routes = local.asset_agentic_app_enabled ? [
    {
      id         = "cosmotech-asset-agentic-app"
      uri        = "http://${local.cosmotech_asset_agentic_app_service_host}"
      predicates = ["Path=/${var.cosmotech_asset_agentic_app_route_suffix}/**"]
      filters    = ["RewritePath=^/${var.namespace}/${var.cosmotech_asset_agentic_app_route_suffix}/(?<segment>.*), ${local.cosmotech_asset_agentic_app_service_path}/$\\{segment}"]
    },
    {
      id         = "cosmotech-asset-agentic-app-openapi"
      uri        = "http://${local.cosmotech_asset_agentic_app_service_host}"
      predicates = ["Path=/openapi/cosmotech-asset-agentic-app"]
      filters    = ["RewritePath=^/${var.namespace}/openapi/cosmotech-asset-agentic-app$, ${local.cosmotech_asset_agentic_app_service_path}/openapi.json"]
    },
  ] : []

  resource_metadata_definitions = var.mcp_enabled ? tomap({
    "[/${var.cosmotech_run_api_route_suffix}/mcp]" = "https://${var.cluster_domain}/${var.namespace}/${var.cosmotech_run_api_route_suffix}/.well-known/oauth-protected-resource"
  }) : tomap({})


  # # Cosmo Tech Business Webapp /tenant-<name>/webapp
  # business_webapp_routes = local.business_webapp_enabled ? [
  #   {
  #     id         = "cosmotech-business-webapp"
  #     uri        = "http://${local.cosmotech_business_webapp_service_host}"
  #     predicates = ["Path=/${var.cosmotech_business_webapp_route_suffix}/**"]
  #     filters    = ["RewritePath=^/${var.namespace}/${var.cosmotech_business_webapp_route_suffix}/?(?<segment>.*), /$\{segment}"]
  #   },
  # ] : []


  gateway_routes = concat(
    local.run_api_routes,
    local.modeling_api_routes,
    local.asset_data_layer_routes,
    local.asset_agentic_app_routes,
    local.babylon_api_routes,
    # local.business_webapp_routes,
  )

  gateway_openapi_server_urls = merge(
    local.run_api_enabled ? { "[/openapi/cosmotech-run-api]" = "/${var.namespace}/${var.cosmotech_run_api_route_suffix}" } : {},
    local.modeling_api_enabled ? { "[/openapi/cosmotech-modeling-api]" = "/${var.namespace}/${var.cosmotech_modeling_api_route_suffix}" } : {},
    local.babylon_api_enabled ? { "[/openapi/cosmotech-babylon-api]" = "/${var.namespace}/${var.cosmotech_babylon_api_route_suffix}" } : {},
    local.asset_data_layer_enabled ? { "[/openapi/cosmotech-asset-data-layer]" = "/${var.namespace}/${var.cosmotech_asset_data_layer_route_suffix}" } : {},
    local.asset_agentic_app_enabled ? { "[/openapi/cosmotech-asset-agentic-app]" = "/${var.namespace}/${var.cosmotech_asset_agentic_app_route_suffix}" } : {},
  )

  gateway_swagger_urls = concat(
    [{ name = "cosmotech-gateway", url = "/v3/api-docs" }],
    local.run_api_enabled ? [{ name = "cosmotech-run-api", url = "/openapi/cosmotech-run-api" }] : [],
    local.modeling_api_enabled ? [{ name = "cosmotech-modeling-api", url = "/openapi/cosmotech-modeling-api" }] : [],
    local.babylon_api_enabled ? [{ name = "cosmotech-babylon-api", url = "/openapi/cosmotech-babylon-api" }] : [],
    local.asset_data_layer_enabled ? [{ name = "cosmotech-asset-data-layer", url = "/openapi/cosmotech-asset-data-layer" }] : [],
    local.asset_agentic_app_enabled ? [{ name = "cosmotech-asset-agentic-app", url = "/openapi/cosmotech-asset-agentic-app" }] : [],
  )
}


resource "helm_release" "cosmotech_gateway" {
  namespace  = var.namespace
  name       = var.chart_release
  repository = var.chart_repository
  chart      = var.chart_name
  version    = var.chart_tag

  values = [
    local.chart_values_file
  ]

  force_update  = true
  recreate_pods = true

  lifecycle {
    replace_triggered_by = [
      terraform_data.helm_release_trigger,
    ]
  }

  depends_on = [
    var.namespace,
  ]
}

resource "terraform_data" "helm_release_trigger" {
  input = {
    version      = var.chart_tag
    values       = local.chart_values_file
    values_sha1  = sha1(local.chart_values_file)
    helm_release = data.kubernetes_resources.helm_release_secret
  }
}

data "kubernetes_resources" "helm_release_secret" {
  api_version    = "v1"
  kind           = "Secret"
  namespace      = var.namespace
  label_selector = "owner=helm,name=${var.chart_release}"
}
