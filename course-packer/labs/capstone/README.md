# Capstone: Build, Deploy and Roll Back a Web Image

- Build two nginx images with Packer and deploy them to local Docker with
  Terraform.
- Verify the HTTP response after each deployment, then roll back by selecting
  the previous artifact without rebuilding it.

- Packer builds the images from `image/` and stores them in Docker.
- Terraform manages the running container from `deploy/`.
- Destroying the container does not remove the baked images.

## 1. Prepare your workspace

- Install Packer 1.14+, Terraform 1.6+, and Docker with a running local engine.
- You also need `curl` and internet access for plugins and the base
  image.
- Use a Bash-compatible shell and keep the same terminal open.
- No AWS credentials are needed.

- Use the workspace you created in Lab 01: Lab 02 gives you `image/bake.sh`,
  `image/web.pkr.hcl`, and `image/v1.pkrvars.hcl`; Lab 07 gives you
  `deploy/main.tf`. No download is required.
- If using the optional finished reference, first run
  `export PACKER_WORKSPACE="$PWD"` from its root (the folder containing `capstone/`).

```bash
cd "$PACKER_WORKSPACE/capstone"
docker info --format '{{.ServerVersion}}'
if [ -n "${DOCKER_CONTEXT:-}" ] || [ -z "${DOCKER_HOST:-}" ]; then
  DOCKER_HOST=$(docker context inspect "$(docker context show)" --format '{{.Endpoints.docker.Host}}') &&
    export DOCKER_HOST
fi
printf 'Docker endpoint: %s\n' "$DOCKER_HOST"
packer version
terraform version
```

- Stop if the endpoint lookup fails or prints an empty value. Terraform
  must reach the same Docker engine where Packer built the images.
- The deployment uses port `18080` and container name `packer-course-app` by
  default.
- Use a Docker engine you control; the labs use the local tags
  `packer-course-web:v1` and `packer-course-web:v2`.

If the deployment defaults are taken, set unused values before continuing
and keep them until cleanup. Check that the examples below are free first:

```bash
export TF_VAR_host_port=18081
export TF_VAR_container_name=packer-course-app-alt
```

## 2. Initialize and validate the image template

- From `capstone/`, enter `image/`.
- `packer init .` installs the pinned Docker plugin; `packer validate` checks
  the template without building an image.
- The `release` input controls both the image tag and the page content.

```bash
cd image
packer init .
packer fmt -check .
packer inspect .
packer validate -var-file=v1.pkrvars.hcl .
```

## 3. Record the approved v1 image

If v1 is not already in the local engine, build and smoke-test it as in
Labs 02 and 06. Otherwise keep the exact image you already tested.

```bash
V1_ID=$(docker image inspect packer-course-web:v1 --format '{{.Id}}')
printf 'v1: %s\n' "$V1_ID"
cat packer-manifest.json
```

- Look for `release: v1` in the manifest's `custom_data` and a `sha256:` ID in
  the command output.
- A local image ID identifies an image in this Docker engine; it is not a
  registry digest.

## 4. Build and compare release v2

Create `capstone/image/v2.pkrvars.hcl`:

```hcl
# Pass -var-file=v2.pkrvars.hcl to build the candidate release with the same
# recipe. Both local tags can coexist, so testing v2 doesn't overwrite v1.
release = "v2"
```

```bash
packer validate -var-file=v2.pkrvars.hcl .
packer build -var-file=v2.pkrvars.hcl .
V2_ID=$(docker image inspect packer-course-web:v2 --format '{{.Id}}')
printf 'v2: %s\n' "$V2_ID"
test "$V1_ID" != "$V2_ID"
docker run --rm --entrypoint cat "$V2_ID" /usr/share/nginx/html/index.html
```

- The file should say `Packer workshop release v2`.
- Both images remain available, so deployment can select either without invoking
  Packer again.

Boot the candidate on the now-free Lab 06 smoke port before promoting it:

```bash
docker run -d --name packer-course-smoke -p 127.0.0.1:18082:80 "$V2_ID"
curl -fsS --retry 10 --retry-connrefused http://127.0.0.1:18082/ | grep -F 'Packer workshop release v2'
docker logs packer-course-smoke
docker rm -f packer-course-smoke
```

Stop if the HTTP check fails. Don't promote a candidate that didn't boot.

## 5. Plan and deploy v1 with Terraform

- Move to `deploy/` and initialize its pinned Docker provider.
- The plan should add exactly one container.
- Stop if it proposes anything else on your first run.

```bash
cd ../deploy
terraform init
terraform validate
terraform plan -var="image_id=$V1_ID" -out=v1.tfplan
terraform show -no-color v1.tfplan
```

After reviewing the plan:

```bash
terraform apply v1.tfplan
URL=$(terraform output -raw url)
printf '%s\n' "$URL"
curl --fail --silent --show-error --retry 10 --retry-connrefused "$URL" | grep -F 'Packer workshop release v1'
```

- Terraform binds the published port to `127.0.0.1`.
- You can also paste the printed `terraform output -raw url` into your browser.
- If the terminal was closed, restore both IDs with `docker image inspect` as
  shown above.

## 6. Promote v2 and verify HTTP

```bash
terraform plan -var="image_id=$V2_ID" -out=v2.tfplan
terraform show -no-color v2.tfplan
```

After reviewing the replacement:

```bash
terraform apply v2.tfplan
curl --fail --silent --show-error --retry 10 --retry-connrefused "$URL" | grep -F 'Packer workshop release v2'
```

- Confirm the plan shows one replacement
  (`1 to add, 0 to change, 1 to destroy`).
- The example reuses a single name and host port, so it is **not** a
  zero-downtime rollout.
- In production, introduce multiple instances, health gates and traffic
  shifting.

## 7. Roll back to the exact v1 image

```bash
terraform plan -var="image_id=$V1_ID" -out=rollback.tfplan
terraform show -no-color rollback.tfplan
```

After reviewing the rollback:

```bash
terraform apply rollback.tfplan
curl --fail --silent --show-error --retry 10 --retry-connrefused "$URL" | grep -F 'Packer workshop release v1'
```

- Do not reuse the original `v1.tfplan`: it represents an older Terraform state.
- A fresh plan uses the current state and the same v1 artifact.

## 8. Clean up and check your result

- Run `destroy`, review the single container deletion and type `yes`.
- If you stopped after promoting v2, pass `V2_ID` instead.
- Remove only the artifacts created for this lab.

```bash
terraform destroy -var="image_id=$V1_ID"
terraform state list
rm -f v1.tfplan v2.tfplan rollback.tfplan
docker image rm packer-course-web:v1 packer-course-web:v2
rm -f ../image/packer-manifest.json
```

- The state list should be empty.
- You have completed the lab when HTTP returned `v1`, then `v2`, then `v1` again
  and the deployment was destroyed.
- If cleanup fails because an image is in use, inspect `docker ps -a` and
  resolve the resource that owns it instead of forcing deletion.

## If a checkpoint fails

| Symptom | What to check |
| --- | --- |
| Packer can't find the template, script, or variables | Run from `capstone/image/`. Check the filenames and that `-var-file=v1.pkrvars.hcl` or `-var-file=v2.pkrvars.hcl` matches the release you want. |
| Packer or Terraform can't reach Docker | Run `docker context show` and `docker info`. Make sure both tools use the same local engine; check for `DOCKER_HOST` or context overrides in the shell. |
| Terraform rejects `image_id` or can't find it | Read the image's `.Id` with `docker image inspect`. Don't pass the tag, a registry digest, or an ID from another engine. |
| Terraform can't bind the name or port | Check for an existing container or another process using the port. Choose unused values for `TF_VAR_container_name` and `TF_VAR_host_port` before creating a new deployment. |
| HTTP shows the wrong release | Compare the `.Id` you supplied with `docker inspect <container-name> --format '{{.Image}}'`. Read the page from that image to see whether it was baked with the expected release. |
| Terraform says the saved plan is stale | Plan again with the intended image ID. Don't delete state or reuse a saved plan from before the previous apply. |
