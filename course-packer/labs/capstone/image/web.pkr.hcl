# Run `packer init .` in this directory to install this exact Docker plugin.
# Terraform's Docker provider is a separate dependency declared in ../deploy/main.tf.
packer {
  required_version = ">= 1.14.0, < 2.0.0"

  required_plugins {
    docker = {
      version = "= 1.1.1"
      source  = "github.com/hashicorp/docker"
    }
  }
}

# Both releases use this base by default. The tag can move; use a digest when
# you need to reproduce a build from an exact base.
variable "base_image" {
  type    = string
  default = "nginx:alpine"
}

# The selected .pkrvars.hcl sets both the image tag and the baked page.
# Restrict the value before passing it to the shell provisioner.
variable "release" {
  type = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{0,30}$", var.release))
    error_message = "Use 1 to 31 lowercase letters, digits or hyphens, starting with a letter or digit."
  }
}

locals {
  repository = "packer-course-web"
}

# Commit the provisioned container filesystem as a local image artifact.
# This doesn't push to a registry or start the deployed application.
source "docker" "nginx" {
  image  = var.base_image
  commit = true
}

build {
  name    = "web"
  sources = ["source.docker.nginx"]

  # The script runs inside the build container; path.root locates the local
  # script alongside this template even if the template path was supplied.
  provisioner "shell" {
    environment_vars = ["RELEASE=${var.release}"]
    script           = "${path.root}/bake.sh"
  }

  # Check the baked files before committing. The capstone checks actual HTTP
  # after Terraform starts the final container.
  provisioner "shell" {
    inline = ["nginx -t && test -s /usr/share/nginx/html/index.html"]
  }

  # Tag the local image, then record metadata about the tagged artifact.
  # The manifest is a build record, not a Terraform input file.
  post-processors {
    post-processor "docker-tag" {
      repository = local.repository
      tags       = [var.release]
    }

    post-processor "manifest" {
      output = "packer-manifest.json"
      custom_data = {
        release    = var.release
        base_image = var.base_image
      }
    }
  }
}
