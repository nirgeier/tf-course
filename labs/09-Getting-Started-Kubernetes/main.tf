# Use either this combined root or tf-files/ to manage the namespace, not both.
# Check the kubeconfig's cluster and user before planning the codewizard namespace.
# Add the kubernetes provider 
provider "kubernetes" {
  # Set the kind context
  # Tell Terraform that we are running our cluster under kind.
  config_context_cluster = "kind-tf-course"

  # Set the path to the kubeconfig
  config_path = "~/.kube/config"
}
# Create Kubernetes namespace
resource "kubernetes_namespace" "tf_namespace_advanced" {

  # Set the metadata of the namespace
  metadata {
    annotations = {
      name = "example-annotation"
    }

    labels = {
      mylabel = "example-value"
    }

    # Set the desired namespace name
    name = "codewizard"
  }
}
