# Shared labels for every project, re-exported as outputs
output "labels" {
  description = "Labels shared by all resources in this organization"
  value = {
    org        = "codewizard"
    managed-by = "terraform"
  }
}