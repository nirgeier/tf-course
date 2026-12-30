## Write the Docker app

The app is a static HTML page served by nginx on container port 80.
The base image supplies nginx and its startup command, so you only write
the page. A build-time `RELEASE` value gives each image its own response.

```bash
cd "$PACKER_WORKSPACE/capstone/image"
```

Create `capstone/image/bake.sh`:

```sh
#!/bin/sh
set -eu

# Packer supplies RELEASE from the validated template variable. An unset
# value fails the build rather than baking a page without a release.
# Write into nginx's document root inside the build container, not the host.
printf '%s\n' \
  '<!doctype html><html lang="en"><meta charset="utf-8"><title>Packer workshop</title>' \
  "<h1>Packer workshop release ${RELEASE}</h1></html>" \
  > /usr/share/nginx/html/index.html
```

The first line selects the shell available in Alpine. `set -eu` stops on
an error or an unset variable. Only the heading substitutes `RELEASE`.
Don't run this script on the host: the target path belongs to nginx inside
the image.

## Build and run it directly with Docker

Create `capstone/image/Dockerfile`. This is the Docker-only comparison;
Packer won't read it.

```dockerfile
FROM nginx:alpine
ARG RELEASE=v1
COPY bake.sh /tmp/bake.sh
RUN RELEASE="$RELEASE" sh /tmp/bake.sh && \
    nginx -t && test -s /usr/share/nginx/html/index.html && \
    rm /tmp/bake.sh
```

The final `.` is the build context containing the Dockerfile and script.
The build argument becomes an environment variable only for the script.
Test on an unused loopback port (`18083` below); Docker forwards that
port to nginx's port 80.

```bash
docker build --build-arg RELEASE=v1 -t packer-course-web:docker-baseline .
docker run -d --name packer-course-baseline -p 127.0.0.1:18083:80 packer-course-web:docker-baseline
curl -fsS --retry 10 --retry-connrefused http://127.0.0.1:18083/ | grep -F 'Packer workshop release v1'
docker logs packer-course-baseline
```

Open <http://127.0.0.1:18083/> to see the heading. Remove the comparison
container and image before continuing:

```bash
docker rm -f packer-course-baseline
docker image rm packer-course-web:docker-baseline
```

## Write the Packer recipe for the same app

Create `capstone/image/web.pkr.hcl`:

```hcl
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
```

Create `capstone/image/v1.pkrvars.hcl`:

```hcl
# Pass -var-file=v1.pkrvars.hcl from this directory. Builds the initial
# packer-course-web:v1 image and bakes "Packer workshop release v1" into
# its page. Keep that exact image ID for the rollback.
release = "v1"
```

Unlike the Dockerfile, Packer connects to a temporary container to run
the script and checks. It commits the resulting filesystem and then tags
and records the image. Both builds run nginx using the base image's
default command.

## Follow the build pipeline

- Run these commands from the `capstone/image` directory you just populated.
- `web.pkr.hcl` declares a plugin, one Docker source, and a build that uses the
  source.
- `bake.sh` writes the page, and `v1.pkrvars.hcl` supplies the release string.

```bash
cd "$PACKER_WORKSPACE/capstone/image"
packer init .
packer fmt -check .
packer inspect .
packer validate -var-file=v1.pkrvars.hcl .
packer build -var-file=v1.pkrvars.hcl .
```

| Command | What to look for |
| --- | --- |
| `init` | Resolves the declared plugin; it does not provision anything |
| `fmt -check` | Reports formatting differences without modifying files |
| `inspect` | Lists variables and build components |
| `validate` | Checks configuration without running the build |
| `build` | Starts Docker, runs provisioners, commits and tags the artifact |

- Packer expects the final argument to identify a template file or directory.
- `packer init`, `packer validate` and `packer build` print usage without that
  argument; pass `.` explicitly even when the template is in the current
  directory.
- A directory combines the `.pkr.hcl` files within it; it is not a recursive
  search into subdirectories.

## Verify the artifact

```bash
docker image inspect packer-course-web:v1 --format '{{.Id}}'
docker run --rm --entrypoint cat packer-course-web:v1 /usr/share/nginx/html/index.html
```

- Look for `Packer workshop release v1`.
- `--rm` removes the one-shot container once `cat` exits.
- Keep the image for the later labs. Lab 06 boots it and checks HTTP.
