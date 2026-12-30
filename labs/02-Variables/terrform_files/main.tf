# Use the namespace input as the name of a real Kubernetes namespace.
# Add the kubernetes provider 
provider "kubernetes" {
  # Set the kind context
  # Tell Terraform that we are running our cluster under kind.
  config_context_cluster = "kind-tf-course"

  # Set the path to the kubeconfig
  config_path = "~/.kube/config"

}

# Create the desired namespace
resource "kubernetes_namespace" "codewizard_namespace" {

  # The namespace is defined in the variables
  metadata {
    name = var.namespace
  }

}
