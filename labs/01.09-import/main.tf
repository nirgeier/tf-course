# Import skeleton for an existing namespace via the local kubectl proxy on port 34567.
# Supply matching namespace metadata in a disposable copy before planning.
# Add the kubernetes provider 
provider "kubernetes" {
  # Set the kind context
  # Tell Terraform that we are running our cluster under kind.
  config_context_cluster = "kind-tf-course"

  # Set the path to the kubeconfig
  config_path = "~/.kube/config"

  # We need to set this port or the import might fail
  # This is the same port as we defined for the proxy
  host = "http://localhost:34567"
}

resource "kubernetes_namespace" "codewizard_namespace" {
  
}
