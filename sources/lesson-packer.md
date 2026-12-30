Packer is HashiCorp's machine-image builder - the sibling of Terraform for
the other half of "build once, deploy many": Terraform creates the
infrastructure, Packer bakes the image that infrastructure runs (a Docker
image, an AWS AMI, a VM image). Instead of configuring a server after it
boots, you build an immutable artifact once and stamp out identical copies.

Packer uses the same HCL2 language as Terraform (`*.pkr.hcl` templates), and
the commands line up one to one:

| Terraform            | Packer            |
| -------------------- | ----------------- |
| `terraform init`     | `packer init .`   |
| `terraform fmt`      | `packer fmt`      |
| `terraform validate` | `packer validate` |
| `terraform apply`    | `packer build`    |

Unlike `terraform init`, `packer init` requires an explicit template path such as `.`, even when the template is in the current directory.

Install it first (the labs assume the HashiCorp tap):

```sh
brew tap hashicorp/tap
brew install hashicorp/tap/packer
# other platforms: https://developer.hashicorp.com/packer/install
```

Every template in this lab has the same three blocks:

- `packer { required_plugins { ... } }` - the plugins to install, like `required_providers`.
- `source "<builder>" "<name>" { ... }` - what to build. These labs use the `docker` builder.
- `build { sources = [...] }` - what to run, plus optional post-processors.

## 01. Basic: build an alpine Docker image

From `labs/11-Packer/01-Basic/packer_tutorial/docker-alpine.pkr.hcl`:

```hcl
packer {
  required_plugins {
    docker = {
      version = ">= 0.0.7"
      source  = "github.com/hashicorp/docker"
    }
  }
}

source "docker" "alpine" {
  image  = "alpine"
  commit = true
}

build {
  name    = "labs-packer"
  sources = ["source.docker.alpine"]
}
```

`commit = true` tells the builder to commit the container as a new image
instead of throwing it away.

Run it:

```sh
cd labs/11-Packer/01-Basic/packer_tutorial
packer init .
packer fmt .
packer validate .
packer build docker-alpine.pkr.hcl
docker images | grep -i alpine
```

## 02. Customising the image: Dockerfile-style changes

`labs/11-Packer/02-Dockerfile/packer_docker_tutorial/docker.pkr.hcl` starts
from `ubuntu` and applies `changes` - the same instructions a Dockerfile
would have:

```hcl
source "docker" "custom" {
  image  = "ubuntu"
  commit = true
  changes = [
    "USER root",
    "WORKDIR /var/www",
    #"RUN apt update",
    #"RUN apt upgrade",
    "CMD echo 'Hello from Docker container'"
  ]
}

build {
  name    = "labs-packer"
  sources = ["source.docker.custom"]

  post-processor "docker-tag" {
    repository = "nirgeier/packer"
    tags       = ["0.0.8", "packer-demo"]
  }
}
```

The `docker-tag` post-processor names and tags the resulting image - this is
how a build plugs into a registry pipeline (`docker push` the tagged image,
then reference it from Kubernetes or Terraform).

```sh
cd labs/11-Packer/02-Dockerfile/packer_docker_tutorial
packer init . && packer validate . && packer build docker.pkr.hcl
docker images | grep packer
```

## 03. A real-world image: nginx

The last lab builds a runnable nginx image with the full set of image
metadata:

```hcl
source "docker" "custom" {
  image  = "ubuntu"
  commit = true
  changes = [
    "USER www-data",
    "WORKDIR /var/www",
    "ENV HOSTNAME www.example.com",
    "VOLUME /test1 /test2",
    "EXPOSE 80 443",
    "LABEL version=1.0",
    "ONBUILD RUN date",
    "CMD [\"nginx\", \"-g\", \"daemon off;\"]",
    "ENTRYPOINT /var/www/start.sh"
  ]
}
```

Compare it with the Dockerfile reference: every entry maps to one Dockerfile
instruction, and `docker inspect` on the result shows the same metadata.

```sh
cd labs/11-Packer/03-Nginx/packer_docker_tutorial
packer init . && packer validate . && packer build docker.pkr.hcl
docker run --rm -p 8080:80 <image>   # then open http://localhost:8080
```

## 04. Where Packer fits with Terraform

The two tools split the lifecycle:

1. **Packer** builds and versions the image (`nginx:1.0`, `app:2026-01`).
2. **Terraform** references that image - a Kubernetes deployment
   (`image = "app:2026-01"`), an EC2 instance (`ami = "ami-..."`), a Helm
   chart value.
3. A change to the image becomes a new version, and Terraform rolls it out
   exactly like any other attribute change - plan, review, apply.

This is the immutable-infrastructure pattern: you never patch a running
server, you rebuild the image and replace it.

## 05. Cleanup

```sh
docker images                      # list the images you built
docker rmi <image-id>               # remove them
```
