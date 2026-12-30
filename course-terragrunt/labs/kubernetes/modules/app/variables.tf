# Input contract for the workload module. There are no defaults: the
# generated unit supplies all four values so the module has no implicit
# environment or fallback image.

# From the namespace unit's applied output (mocked only at preview time
# when needed). This module does not create or own the namespace.
variable "namespace" {
  type        = string
  description = "Namespace produced by the namespace unit."
}

# Set by live/environments.hcl through the environment stack and app unit.
variable "image" {
  type        = string
  description = "Container image for the web deployment."
}

# Becomes ConfigMap content and contributes to the Pod rollout checksum.
# Do not put credentials or private data here.
variable "message" {
  type        = string
  description = "The non-sensitive content served on the index page."
}

# Policy for this local exercise, not a Kubernetes limit. An invalid value
# fails validation rather than starting an oversized or fractional deployment.
variable "replicas" {
  type        = number
  description = "Number of web pods; capped to keep the lab lightweight."

  validation {
    condition     = var.replicas >= 1 && var.replicas <= 5 && var.replicas == floor(var.replicas)
    error_message = "Use a whole number between 1 and 5."
  }
}
