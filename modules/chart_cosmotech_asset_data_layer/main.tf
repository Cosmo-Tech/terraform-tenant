terraform {
  required_providers {
    kubectl = {
      source = "alekc/kubectl"
    }
    postgresql = {
      source = "cyrilgdn/postgresql"
    }
  }
}


locals {
  chart_values_file = templatefile("${path.module}/templates/values.yaml", local.chart_values)
  chart_values = {
    NAMESPACE                             = var.namespace
    REGISTRY                              = var.registry
    REGISTRY_AUTH_SECRET                  = var.registry_auth_secret
    COSMOTECH_ASSET_DATA_LAYER_IMAGE_NAME = var.cosmotech_asset_data_layer_image_name
    COSMOTECH_ASSET_DATA_LAYER_IMAGE_TAG  = var.cosmotech_asset_data_layer_image_tag
    PERSISTENCE_PVC                       = var.persistence_pvc
    PERSISTENCE_SIZE                      = var.persistence_size
    PERSISTENCE_STORAGE_CLASS             = var.pvc_storage_class
    DB_HOST                               = var.database_host
    DB_PORT                               = var.database_port
    DB_NAME                               = var.database_name
    DB_SCHEMA_NAME                        = local.database_schema_name
    DB_ADMIN_USERNAME                     = var.database_admin_username
    DB_ADMIN_PASSWORD                     = var.database_admin_password
    COSMOTECH_RUN_API_SERVICE_ADDRESS     = var.cosmotech_run_api_service_address
    COSMOTECH_RUN_API_CLIENT_ID           = var.cosmotech_run_api_client_id
    COSMOTECH_RUN_API_CLIENT_SECRET       = var.cosmotech_run_api_client_secret
    S3_ENDPOINT                           = "http://${var.s3_host}:${var.s3_port}"
    S3_BUCKET                             = var.s3_bucket
    S3_USERNAME                           = data.kubernetes_secret.s3.data[var.s3_secret_key_username]
    S3_PASSWORD                           = data.kubernetes_secret.s3.data[var.s3_secret_key_password]
    KEYCLOAK_CLIENT_ID                    = var.keycloak_client_id
    CLUSTER_DOMAIN                        = var.cluster_domain
    URL_SUFFIX                            = local.url_suffix
    INGRESS_ENABLED                       = !contains(var.tenant_recipe_modules, "chart_cosmotech_gateway")
  }

  # chart_release_name   = "${var.chart_release}-${var.namespace}"
  url_suffix           = "/${var.namespace}/${var.cosmotech_asset_data_layer_route_suffix}"
  database_schema_name = var.use_external_postgresql ? "${var.namespace}_cosmotech_asset_data_layer" : "cosmotech_asset_data_layer"
}


resource "helm_release" "cosmotech_asset_data_layer" {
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
  label_selector = "owner=helm,name=${var.chart_release}"
}

data "kubernetes_resources" "services" {
  api_version    = "v1"
  kind           = "Service"
  namespace      = var.namespace
  label_selector = "app.kubernetes.io/instance=${var.chart_release}"

  depends_on = [
    helm_release.cosmotech_asset_data_layer,
  ]
}


data "kubernetes_secret" "s3" {
  metadata {
    namespace = var.namespace
    name      = var.s3_secret
  }
}
