output "webapp_url" {
  value = local.webapp_base_url
}

output "keycloak_client_id" {
  value = var.keycloak_client_id
}

output "service_address" {
  # value = length(data.kubernetes_resources.services.objects) > 0 ? "${data.kubernetes_resources.services.objects[0].metadata.name}.${var.namespace}.svc.cluster.local:${data.kubernetes_resources.services.objects[0].spec.ports[0].port}${local.url_suffix}" : "known_after_apply"
  value = length(data.kubernetes_resources.services.objects) > 0 ? "${data.kubernetes_resources.services.objects[0].metadata.name}.${var.namespace}.svc.cluster.local:${data.kubernetes_resources.services.objects[0].spec.ports[0].port}${local.url_suffix}" : "known-after-apply"
}
