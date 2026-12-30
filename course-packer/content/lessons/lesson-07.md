## Build once and promote the same artifact

1. On pull requests, run formatting and template validation.
   - Review plugin and base changes as dependencies.
2. On an approved revision, initialize pinned plugins and build on an isolated runner with
   temporary credentials.
3. Boot the artifact, run a smoke test, then scan for vulnerabilities and produce an SBOM.
   - Do not mark an untested image ready for deployment.
4. Publish by immutable identifier.
   - Record the base ID, source commit, build run, architecture, checks and artifact identity.
   - Sign and attest where your distribution tooling supports it.
5. Promote the approved identifier to staging, check health, and then promote to production
   with approval.
   - Keep a previously healthy artifact for rollback; retire unused releases under a retention policy.

## Write the Terraform deployment

Create `capstone/deploy/main.tf` in the workspace from Lab 01. This file
lets CI validate the deployment independently of the image build.

```hcl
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
```

## Run the validation gate

Run the following locally to rehearse the formatting and validation
steps before a release. They don't create a deployment.

```bash
cd "$PACKER_WORKSPACE/capstone/image"
packer init .
packer fmt -check .
packer validate -var-file=v1.pkrvars.hcl .
terraform -chdir=../deploy fmt -check
terraform -chdir=../deploy init -backend=false -input=false
terraform -chdir=../deploy validate
```

- CI should fail if any of these commands fails.
- Run the build and smoke test on a trusted Docker runner; access to a Docker
  socket is privileged.
- Don't give an untrusted pull request that socket, publishing credentials, or a
  cloud build role.

## Separate build and deploy permissions

- The build identity manages ephemeral build resources and publishes artifacts;
  the deploy identity reads approved artifacts and manages infrastructure.
- Don't bake credentials or production configuration into an image.
- Use encrypted artifact storage where appropriate, minimize what manifest
  uploads expose and review repository and registry access.
- Validate image provenance at promotion time, not just when producing the
  image.

- For two regions, associate each regional AMI copy with the same approved
  release record but keep its own AMI ID.
- For containers, deploy a registry digest, not the mutable `latest` tag.
- Copying or distributing an artifact is not the same as rebuilding it for every
  environment.
