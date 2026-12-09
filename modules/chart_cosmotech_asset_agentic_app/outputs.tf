output "service_address" {
  value = length(data.kubernetes_resources.services.objects) > 0 ? "${data.kubernetes_resources.services.objects[0].metadata.name}.${var.namespace}.svc.cluster.local:${data.kubernetes_resources.services.objects[0].spec.ports[0].port}${local.url_suffix}" : "known_after_apply"
}
