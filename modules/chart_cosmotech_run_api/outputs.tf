output "database_admin_username" {
  value = local.database_admin_username
}

output "database_admin_password" {
  value = local.database_admin_password
}

output "service_address" {
  value = length(data.kubernetes_resources.services.objects) > 0 ? "${data.kubernetes_resources.services.objects[0].metadata.name}.${var.namespace}.svc.cluster.local:${data.kubernetes_resources.services.objects[0].spec.ports[0].port}${local.url_suffix}" : "none"
}

output "organization_id" {
  value = local.cosmotech_organization.id
}
