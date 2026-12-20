# The namespace name - passed as an input variable
variable "namespace_name" {
  description = "Name of the Kubernetes namespace to create"
  type        = string
  default     = "codewizard"

  validation {
    condition     = can(regex("^[a-z0-9-]{2,30}$", var.namespace_name))
    error_message = "Namespace name must be 2-30 chars: lowercase letters, digits and dashes."
  }
}

# Labels applied to every resource in this project
variable "common_labels" {
  description = "Labels shared by all resources"
  type        = map(string)
  default = {
    managed-by = "terraform"
    course     = "terraform-content"
  }
}