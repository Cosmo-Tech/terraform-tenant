terraform {
  required_providers {
    kubectl = {
      source = "alekc/kubectl"
    }
  }
}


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

    # COSMOTECH_RUN_API_SERVICE_ADDRESS     = var.cosmotech_run_api_service_address
    # COSMOTECH_RUN_API_CLIENT_ID           = var.cosmotech_run_api_client_id
    # COSMOTECH_RUN_API_CLIENT_SECRET       = var.cosmotech_run_api_client_secret

    KEYCLOAK_CLIENT_ID                     = var.keycloak_client_id
    CLUSTER_DOMAIN                         = var.cluster_domain
    COSMOTECH_ASSET_AGENTIC_APP_URL_SUFFIX = local.url_suffix
    INGRESS_ENABLED                        = !contains(var.tenant_recipe_modules, "chart_cosmotech_gateway")
    COSMOTECH_BUSINESS_WEBAPP_URL = var.cosmotech_business_webapp_url
    COSMOTECH_ASSET_AGENTIC_APP_SECRET = kubernetes_secret.asset_agentic.metadata[0].name
  }

  chart_release_name   = "${var.chart_release}-${var.namespace}"
  url_suffix           = "/${var.namespace}/asset-agentic"
}


resource "helm_release" "cosmotech_asset_agentic_app" {
  namespace  = var.namespace
  name       = "${var.chart_release}-${var.namespace}"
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
    kubernetes_secret.asset_agentic,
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
  label_selector = "app.kubernetes.io/instance=${local.chart_release_name}"

  depends_on = [
    helm_release.cosmotech_asset_agentic_app,
  ]
}


resource "kubernetes_secret" "asset_agentic" {
  metadata {
    name = "asset-agentic"
    namespace = var.namespace
  }

  data = {
    AZURE_OPENAI_API_KEY = "changeme"
    # KEYCLOAK_CLIENT_SECRET = "changeme"
  }

  type = "Opaque"
}
