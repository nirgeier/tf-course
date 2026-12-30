# Use the local kubeconfig to resolve the Kubernetes target for the plan.
provider "kubernetes" {
  config_path = "~/.kube/config"
}
