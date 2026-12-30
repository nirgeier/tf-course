## Before you start
Build v1 and enter `capstone/deploy`.
## Scope
Review a Terraform plan; no apply required.
## Exercises
1. Obtain the full v1 image ID and supply it to `terraform plan`.
2. Find the image and local port inputs in the resource.
3. Explain what would happen if you applied a different image ID after v1.
## Goal
Explain where Packer stops and Terraform takes over.

## Solution

```bash
cd "$PACKER_WORKSPACE/capstone/deploy"
V1_ID=$(docker image inspect packer-course-web:v1 --format '{{.Id}}')
terraform init
terraform plan -var="image_id=$V1_ID" -out=review.tfplan
terraform show -no-color review.tfplan
```

Find `docker_container.web` with that image ID, internal port 80 and
the chosen host port on `127.0.0.1`. A different image ID after deploy
would replace the container. Do not apply this practice plan.

```bash
rm -f review.tfplan
```
