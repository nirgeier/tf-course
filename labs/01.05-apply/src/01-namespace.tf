# After apply, verify the 05-apply namespace in both Terraform state and Kubernetes.
resource "kubernetes_namespace" "codewizard" {
  metadata {
    name = "05-apply"
  }
}
