# This module owns the Namespace only. The sibling app module owns the
# ConfigMap, Deployment and Service in it, with independent state.
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "= 2.38.0"
    }
  }
}

# The outer stack forwards its environment key. Limit the lab to the same
# three names defined in live/environments.hcl to catch a typo early.
variable "environment" {
  type        = string
  description = "Environment name used for namespace isolation."

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Use dev, staging, or prod."
  }
}

# The prefix distinguishes these namespaces from similarly named ones.
# Namespace deletion cascades to namespaced objects: don't put unrelated
# resources here, and use the stack destroy order so the app is removed first.
resource "kubernetes_namespace_v1" "environment" {
  metadata {
    name = "tg-${var.environment}"
    labels = {
      environment = var.environment
    }
  }
}

# Return the created object's name through state rather than requiring the
# app unit to recompute it. The generated Terragrunt dependency reads this.
output "name" {
  value = kubernetes_namespace_v1.environment.metadata[0].name
}
