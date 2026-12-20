# Add the kubernetes provider
provider "kubernetes" {
  # Set the minikube context
  # Tell Terraform that we are running our cluster under Minikube.
  config_context_cluster = "minikube"

  # Set the path to the kubeconfig
  config_path = "~/.kube/config"

  # We need to set this port or the provider might fail
  # This is the same port as we defined for the proxy in the lab
  host = "http://localhost:34567"
}