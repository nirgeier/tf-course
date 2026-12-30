## Before you start
Use the files you created in Labs 01, 02 and 07 and the complete
`v2.pkrvars.hcl` from Lab 09. Start with a clean deployment state and keep
the original tested v1 image.
## Scope
One local Terraform-managed application.
## Exercises
1. Bake v1 and v2 and verify their IDs differ.
2. Deploy v1, promote v2 and roll back to v1 with a fresh plan.
3. Record the three HTTP results and destroy the deployment.
## Goal
Deliver two immutable releases and demonstrate a verified rollback.

## Solution

```bash
cd "$PACKER_WORKSPACE/capstone/image"
packer init .
V1_ID=$(docker image inspect packer-course-web:v1 --format '{{.Id}}')
packer validate -var-file=v2.pkrvars.hcl .
packer build -var-file=v2.pkrvars.hcl .
V2_ID=$(docker image inspect packer-course-web:v2 --format '{{.Id}}')
test "$V1_ID" != "$V2_ID"
printf 'v1: %s\nv2: %s\n' "$V1_ID" "$V2_ID"
```

Stop if the IDs match. Check the candidate before approving it:

```bash
docker run -d --name packer-course-smoke -p 127.0.0.1:18082:80 "$V2_ID"
curl -fsS --retry 10 --retry-connrefused http://127.0.0.1:18082/ |
  grep -F 'Packer workshop release v2'
docker rm -f packer-course-smoke
```

Stop if the smoke check failed. Plan the first deployment:

```bash
cd "$PACKER_WORKSPACE/capstone/deploy"
terraform init
terraform plan -var="image_id=$V1_ID" -out=v1.tfplan
terraform show -no-color v1.tfplan
```

Only proceed if the plan adds one container:

```bash
terraform apply v1.tfplan
URL=$(terraform output -raw url)
curl -fsS --retry 10 --retry-connrefused "$URL" | grep -F 'Packer workshop release v1'
terraform plan -var="image_id=$V2_ID" -out=v2.tfplan
terraform show -no-color v2.tfplan
```

Review the replacement before running the next block:

```bash
terraform apply v2.tfplan
curl -fsS --retry 10 --retry-connrefused "$URL" | grep -F 'Packer workshop release v2'
terraform plan -var="image_id=$V1_ID" -out=rollback.tfplan
terraform show -no-color rollback.tfplan
```

Review the rollback plan, then verify v1 again:

```bash
terraform apply rollback.tfplan
curl -fsS --retry 10 --retry-connrefused "$URL" | grep -F 'Packer workshop release v1'
```

Stop if any response does not match. Approve only the lab container's deletion:

```bash
terraform destroy -var="image_id=$V1_ID"
terraform state list
rm -f v1.tfplan v2.tfplan rollback.tfplan
docker image rm packer-course-web:v1 packer-course-web:v2
rm -f ../image/packer-manifest.json
```

State should be empty. The recorded HTTP results should be v1, v2, v1.
