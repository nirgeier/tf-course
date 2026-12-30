# Read cluster state from the local kubeconfig when refreshing the namespace.
provider "kubernetes" {
  config_path = "~/.kube/config"
}
