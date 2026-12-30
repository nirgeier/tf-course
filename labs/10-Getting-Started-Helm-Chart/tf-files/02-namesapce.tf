# The Helm release in 03-helm-chart.tf references this namespace by name.
# Use only one Terraform state to own it when switching from the Kubernetes lab.
resource "kubernetes_namespace" "namespace_codewizard" {

  # Set the metadata of the namespace
  metadata {
    # Set the desired namespace name
    name = "codewizard"
  }
}
