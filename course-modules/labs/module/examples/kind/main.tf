terraform {
  required_version = ">= 1.7.0"

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "= 2.38.0"
    }
  }
}

variable "kubeconfig_path" {
  description = "Dedicated kubeconfig for the disposable training cluster."
  type        = string
  default     = ".kube/config"
}

variable "kube_context" {
  description = "Explicit kubeconfig context for the training cluster."
  type        = string
  default     = "kind-modules-course"
}

variable "namespace" {
  description = "Unused namespace to dedicate to this deployment."
  type        = string
  default     = "modules-web"
}

variable "replicas" {
  description = "Desired number of nginx pods for this deployment."
  type        = number
  default     = 1
}

provider "kubernetes" {
  config_path    = pathexpand(var.kubeconfig_path)
  config_context = var.kube_context
}

module "web" {
  source    = "../.."
  namespace = var.namespace
  replicas  = var.replicas
}

output "namespace" {
  value = module.web.namespace
}

output "service_name" {
  value = module.web.service_name
}

output "service_port" {
  value = module.web.service_port
}
