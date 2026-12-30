variable "namespace" {
  description = "Name of the dedicated namespace this module creates and owns."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$", var.namespace))
    error_message = "Use 1 to 63 lowercase letters, digits or hyphens, starting and ending with a letter or digit."
  }
}

variable "replicas" {
  description = "Desired number of nginx pods."
  type        = number
  default     = 1

  validation {
    condition     = var.replicas >= 1 && var.replicas == floor(var.replicas)
    error_message = "Replicas must be a positive whole number."
  }
}

variable "image" {
  description = "nginx-compatible image that serves HTTP on port 80. Use an image digest for reproducible deployments."
  type        = string
  default     = "nginx:alpine"
}
