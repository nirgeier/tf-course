# Use the local kubeconfig; create and cleanup must target the same cluster.
provider "kubernetes" {
  config_path = "~/.kube/config"
}
