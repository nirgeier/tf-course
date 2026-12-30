# Manage the namespace without a label so an out-of-band label change can demonstrate drift.
resource "kubernetes_namespace" "codewizard" {
  metadata {
    name = "07-refresh"
  }
}
