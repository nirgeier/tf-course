# Expose the namespace name so other stacks can consume it
output "namespace_name" {
  description = "The namespace created by this configuration"
  value       = kubernetes_namespace.this.metadata[0].name
}

output "namespace_labels" {
  description = "Labels applied to the namespace"
  value       = kubernetes_namespace.this.metadata[0].labels
}