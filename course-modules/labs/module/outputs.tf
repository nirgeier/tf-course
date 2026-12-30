output "namespace" {
  description = "Namespace managed by the module."
  value       = kubernetes_namespace_v1.app.metadata[0].name
}

output "service_name" {
  description = "ClusterIP Service name for discovery or port-forwarding."
  value       = kubernetes_service_v1.nginx.metadata[0].name
}

output "service_port" {
  description = "HTTP port exposed by the Service."
  value       = kubernetes_service_v1.nginx.spec[0].port[0].port
}
