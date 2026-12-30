# Provider-only validation baseline; initialize the pinned plugin before running terraform validate.
##
## Valid tf file
##
terraform {
  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "2.19.0"
    }
  }
}

provider "kubernetes" {
  config_path = "~/.kube/config"
}
