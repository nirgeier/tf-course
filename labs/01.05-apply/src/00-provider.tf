# Use the local kubeconfig to connect to the cluster where apply will create the namespace.
provider "kubernetes" {
  config_path = "~/.kube/config"
}

