# Shared values module - consumed by the root configuration
module "globals" {
  source = "./modules/globals"
}

# A Kubernetes namespace: the classic first Terraform resource
resource "kubernetes_namespace" "this" {
  metadata {
    name   = var.namespace_name
    labels = merge(var.common_labels, module.globals.labels)
  }
}