locals {
  chart_values = templatefile("${path.module}/templates/values.yaml", local.chart_values_data)
  chart_values_data = {
    REGISTRY                         = var.registry
    REGISTRY_AUTH_SECRET             = var.registry_auth_secret
    COSMOTECH_BABYLON_API_IMAGE_NAME = var.cosmotech_babylon_api_image_name
    COSMOTECH_BABYLON_API_IMAGE_TAG  = var.cosmotech_babylon_api_image_tag
    ALLOWED_GIT_HOSTS                = var.allowed_git_hosts
    WORKER_SECRET_NAME               = var.worker_secret_name
  }
  chart_release_name = "${var.chart_release}-${var.namespace}"
}

resource "helm_release" "babylon_api" {
  namespace  = var.namespace
  name       = local.chart_release_name
  repository = var.chart_repository
  chart      = var.chart_name
  version    = var.chart_tag

  values = [
    local.chart_values
  ]

  force_update  = true
  recreate_pods = true

  lifecycle {
    replace_triggered_by = [
      terraform_data.helm_release_trigger,
    ]
  }
}

data "kubernetes_resources" "helm_release_secret" {
  api_version    = "v1"
  kind           = "Secret"
  label_selector = "owner=helm,name=${local.chart_release_name}"
}

resource "terraform_data" "helm_release_trigger" {
  input = {
    version      = var.chart_tag
    values       = local.chart_values
    values_sha1  = sha1(local.chart_values)
    helm_release = data.kubernetes_resources.helm_release_secret
  }
}

# Get data service to be able retrieving the service name of the cosmotech-babylon-api
data "kubernetes_resources" "services" {
  api_version    = "v1"
  kind           = "Service"
  namespace      = var.namespace
  label_selector = "app.kubernetes.io/instance=${local.chart_release_name}"

  depends_on = [
    helm_release.babylon_api,
  ]
}
