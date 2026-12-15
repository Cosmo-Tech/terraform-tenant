locals {
  chart_values_file = templatefile("${path.module}/templates/values.yaml", local.chart_values)
  chart_values = {
    NAMESPACE                              = var.namespace
    REGISTRY                               = var.registry
    REGISTRY_AUTH_SECRET                   = var.registry_auth_secret
    COSMOTECH_ASSET_AGENTIC_APP_IMAGE_NAME = var.cosmotech_asset_agentic_app_image_name
    COSMOTECH_ASSET_AGENTIC_APP_IMAGE_TAG  = var.cosmotech_asset_agentic_app_image_tag
    PERSISTENCE_PVC                        = var.persistence_pvc
    PERSISTENCE_SIZE                       = var.persistence_size
    PERSISTENCE_STORAGE_CLASS              = var.pvc_storage_class
    KEYCLOAK_CLIENT_ID                     = var.keycloak_client_id
    CLUSTER_DOMAIN                         = var.cluster_domain
    # URL_SUFFIX                             = local.url_suffix
    COSMOTECH_ASSET_AGENTIC_APP_ROUTE_SUFFIX = var.cosmotech_asset_agentic_app_route_suffix
    COSMOTECH_RUN_API_ROUTE_SUFFIX           = var.cosmotech_run_api_route_suffix
    COSMOTECH_ASSET_DATA_LAYER_ROUTE_SUFFIX  = var.cosmotech_asset_data_layer_route_suffix
    COSMOTECH_BUSINESS_WEBAPP_ROUTE_SUFFIX   = var.cosmotech_business_webapp_route_suffix
    INGRESS_ENABLED                          = !contains(var.tenant_recipe_modules, "chart_cosmotech_gateway")
    AGENT_SECRET                             = kubernetes_secret.asset_agent.metadata[0].name
  }

  url_suffix = "/${var.namespace}/${var.cosmotech_asset_agentic_app_route_suffix}"
}


resource "helm_release" "cosmotech_asset_agentic_app" {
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
    kubernetes_secret.asset_agent,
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
  label_selector = "owner=helm,name=${var.chart_release}"
}

data "kubernetes_resources" "services" {
  api_version    = "v1"
  kind           = "Service"
  namespace      = var.namespace
  label_selector = "app.kubernetes.io/instance=${var.chart_release}"

  depends_on = [
    helm_release.cosmotech_asset_agentic_app,
  ]
}


resource "kubernetes_secret" "asset_agent" {
  metadata {
    name      = "asset-agent"
    namespace = var.namespace
  }

  data = {
    AZURE_OPENAI_API_KEY = var.cosmotech_asset_agentic_app_foundry_enabled ? data.azapi_resource_action.foundry_keys.output.key1 : null
    # KEYCLOAK_CLIENT_SECRET = "changeme"
  }

  type = "Opaque"
}
