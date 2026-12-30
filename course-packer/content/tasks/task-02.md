## Before you start
Create the complete `bake.sh`, `web.pkr.hcl`, and `v1.pkrvars.hcl` from
Lab 02. If you already built v1 in the lab, skip the build and inspect it.
## Scope
Build v1 without AWS credentials.
## Exercises
1. Initialize and validate the template, then build with `v1.pkrvars.hcl`.
2. Capture the image ID and read the HTML file from the image.
## Goal
Verify the file contains `Packer workshop release v1`.

## Solution

```bash
cd "$PACKER_WORKSPACE/capstone/image"
packer init .
packer fmt -check .
packer validate -var-file=v1.pkrvars.hcl .
packer build -var-file=v1.pkrvars.hcl .
```

```bash
V1_ID=$(docker image inspect packer-course-web:v1 --format '{{.Id}}')
printf '%s\n' "$V1_ID"
docker run --rm --entrypoint cat "$V1_ID" /usr/share/nginx/html/index.html |
  grep -F 'Packer workshop release v1'
```
