# The Kubernetes provider overrides the cluster name; Helm reads the kubeconfig's
# current context. Confirm both resolve to the same isolated cluster.
# Add the kubernetes provider 
provider "kubernetes" {
  # Set the kind context
  # Tell Terraform that we are running our cluster under kind.
  config_context_cluster = "kind-tf-course"

  # Set the path to the kubeconfig
  config_path = "~/.kube/config"
}

provider "helm" {
  kubernetes {
    config_path = "~/.kube/config"
  }
}
