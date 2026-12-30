# Inspect the proposed name, annotation, and label in the plan. The combined
# example in ../main.tf manages the same namespace, so choose only one root.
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