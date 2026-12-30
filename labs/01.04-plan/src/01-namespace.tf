# A single namespace makes the create action in the plan easy to identify.
resource "kubernetes_namespace" "codewizard" {
  metadata {
    name = "codewizard"
  }
}
