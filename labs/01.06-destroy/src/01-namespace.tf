# Track the 06-destroy namespace so terraform plan -destroy can show its removal.
resource "kubernetes_namespace" "codewizard" {
  metadata {
    name = "06-destroy"
  }
}
