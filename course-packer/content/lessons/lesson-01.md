## What Packer does

- Packer turns a base image plus a recipe into a reusable artifact.
- It boots a temporary build environment, optionally connects to it, provisions
  it, then captures and post-processes the result.
- Your pipeline tests and promotes that artifact; it does not need to run
  installation scripts on every deployed instance.

| Tool | Responsibility | Outputs |
| --- | --- | --- |
| Packer | Bake software and configuration into an image | AMI ID, container image, VM disk |
| Terraform | Manage infrastructure and select the image to deploy | Cloud resources, containers and state |
| Docker | Build or run containers | Local Docker image, running container |

- Immutable infrastructure means replacing a deployed workload with one created
  from a new image instead of patching the existing workload in place.
- Keep dynamic settings and secrets outside reusable images.
- A Dockerfile is usually the simpler choice when you only ship containers; the
  Docker builder here makes the Packer lifecycle easy to learn without a cloud
  account.

- Here is the big picture of how those pieces fit together: Packer's build lifecycle, a
  typical repository layout, key HCL blocks, and the release and rollback workflow.

![Packer big picture - build lifecycle, typical repository layout, key HCL blocks, and release workflow](../assets/packer-big-picture.png)

## Install and check the tools

- Install [Packer](https://developer.hashicorp.com/packer/install) (1.14+),
  [Docker](https://docs.docker.com/get-docker/) with a running local engine and
  [Terraform](https://developer.hashicorp.com/terraform/install) (1.6+).
- On macOS and Windows, install Docker Desktop or a compatible local engine.
- On Windows, run the examples in a Bash-compatible environment with working
  Docker integration.
- Use a Bash shell and install `curl`. Keep the same terminal for the labs.

```bash
packer version
terraform version
docker context show
docker info --format '{{.ServerVersion}}'
```

- `docker --version` proves only that the client exists.
- If `docker info` fails, start your engine and confirm the terminal is
  connected to the intended local context.
- Packer plugins and public base images require network access.

Point Terraform at the same engine. The Docker CLI can use a named
context, but the Terraform provider otherwise looks for the default
socket. This matters for local engines such as Docker Desktop and Kiri.

```bash
if [ -n "${DOCKER_CONTEXT:-}" ] || [ -z "${DOCKER_HOST:-}" ]; then
  DOCKER_HOST=$(docker context inspect "$(docker context show)" --format '{{.Endpoints.docker.Host}}') &&
    export DOCKER_HOST
fi
printf 'Docker endpoint: %s\n' "$DOCKER_HOST"
```

If the endpoint is empty or the lookup fails, stop and fix your Docker
connection. Repeat this setup if you open a new terminal.

## Start with an empty workspace

```bash
export PACKER_WORKSPACE="$HOME/packer-course-lab"
mkdir "$PACKER_WORKSPACE" &&
  mkdir -p "$PACKER_WORKSPACE/capstone/image" "$PACKER_WORKSPACE/capstone/deploy" &&
  cd "$PACKER_WORKSPACE"
pwd
```

If the directory already exists, choose a new path and rerun the block.
Set `PACKER_WORKSPACE` to that same absolute path if you reopen the
terminal. Use a disposable Docker engine or check that the course's
image tags, container names, and ports aren't already in use. These labs
are cumulative: run Bash blocks and save file blocks to the named paths.
You don't need to download the lab ZIP.

Create `.gitignore` at the workspace root:

```text
# Local Terraform initialization directory; terraform init can recreate it.
.terraform/

# State (including backups) tracks real containers. Keep it through destroy.
*.tfstate*

# Saved plans can contain input values and are tied to the state they used.
*.tfplan

# Generated Packer build metadata, its lock file, and optional debug log.
packer-manifest.json
packer-manifest.json.lock
packer.log
```

## What you will deliver

- You will bake v1 and v2 of an nginx page, prove that both images run, promote
  v2 using a reviewed Terraform plan, and return to v1 without rebuilding.
