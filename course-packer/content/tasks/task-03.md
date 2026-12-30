## Before you start
Initialize the local image template.
## Scope
Inputs and build targeting.
## Exercises
1. Build the `web.docker.nginx` target with the release `preview-1`.
2. Enter an invalid release and identify the error.
3. Remove the scratch image.
## Goal
Control one build without editing its template.

## Solution

```bash
cd "$PACKER_WORKSPACE/capstone/image"
packer build -only=web.docker.nginx -var='release=preview-1' .
docker image inspect packer-course-web:preview-1 --format '{{.Id}}'
```

This next command should fail validation, not start a build:

```bash
packer validate -var='release=Invalid Tag' .
```

```bash
docker image rm packer-course-web:preview-1
```
