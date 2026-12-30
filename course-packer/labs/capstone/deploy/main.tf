# This configuration manages a container, not an image build. The pinned
# provider uses the Docker engine where Packer already stored the image.
terraform {
  required_version = ">= 1.6.0, < 2.0.0"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "= 3.6.2"
    }
  }
}

# Pass docker image inspect's .Id so a retagged image can't change the
# artifact deployed by a saved plan. This check validates the ID's shape;
# Docker still needs to have that image locally.
variable "image_id" {
  type        = string
  description = "ID of an already-built image in the local Docker engine."

  validation {
    condition     = can(regex("^sha256:[0-9a-f]{64}$", var.image_id))
    error_message = "Use the sha256 ID returned by docker image inspect, not a tag."
  }
}

# Use TF_VAR_host_port to select a free local port if 18080 is in use.
variable "host_port" {
  type    = number
  default = 18080
}

# Use TF_VAR_container_name if the default belongs to another container.
# Keep both overrides consistent for deploy, promotion, rollback, and destroy.
variable "container_name" {
  type    = string
  default = "packer-course-app"
}

# Changing the image ID replaces the tracked container. This example reuses
# the name and host port, so it is not a zero-downtime rollout.
resource "docker_container" "web" {
  name  = var.container_name
  image = var.image_id

  # Publish the container's port 80 on the Docker host's loopback only.
  ports {
    internal = 80
    external = var.host_port
    ip       = "127.0.0.1"
  }
}

# Read with terraform output -raw url; the HTTP check is run separately.
output "url" {
  value = "http://127.0.0.1:${var.host_port}/"
}
