## Before you start
Install the tools listed in Lab 01. No download is needed.
## Scope
Local toolchain only.
## Exercises
1. Check Packer and Terraform versions.
2. Check the Docker context and query the running engine.
3. Identify which tool builds the artifact and which owns runtime state.
## Goal
Open a new workspace in a working local environment.

## Solution

```bash
packer version
terraform version
docker context show
docker info --format '{{.ServerVersion}}'
```

Export the Docker endpoint so Terraform can reach the same local engine:

```bash
if [ -n "${DOCKER_CONTEXT:-}" ] || [ -z "${DOCKER_HOST:-}" ]; then
  DOCKER_HOST=$(docker context inspect "$(docker context show)" --format '{{.Endpoints.docker.Host}}') &&
    export DOCKER_HOST
fi
printf 'Docker endpoint: %s\n' "$DOCKER_HOST"
```

If you haven't made the Lab 01 workspace yet:

```bash
export PACKER_WORKSPACE="$HOME/packer-course-lab"
mkdir "$PACKER_WORKSPACE" &&
  mkdir -p "$PACKER_WORKSPACE/capstone/image" "$PACKER_WORKSPACE/capstone/deploy" &&
  cd "$PACKER_WORKSPACE"
pwd
```

Docker must report a server version. Packer builds the image; Terraform
tracks the deployed container in state.
