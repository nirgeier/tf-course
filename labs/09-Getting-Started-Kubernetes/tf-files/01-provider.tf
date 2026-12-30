# This split root matches the provider block in ../main.tf. This setting overrides
# the kubeconfig cluster name, not the entire context or the selected user.
# Add the kubernetes provider 
provider "kubernetes" {
  # Set the kind context
  # Tell Terraform that we are running our cluster under kind.
  config_context_cluster = "kind-tf-course"

  # Set the path to the kubeconfig
  config_path = "~/.kube/config"
}
