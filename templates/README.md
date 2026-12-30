# Terraform Project Template

A ready-to-run starter configuration in the structure the course recommends
(Module 2 of the syllabus): one file per concern, inputs in `variables.tf`,
outputs in `outputs.tf`, shared values in `modules/globals`.

It targets the **Kubernetes provider against a kind cluster**, so you can run it
with no cloud account:

```sh
kind create cluster --name tf-course --image kindest/node:v1.37.0
kubectl proxy --port=34567 --address='0.0.0.0' --accept-hosts='^.*' &

cd templates
terraform init
terraform plan
terraform apply
terraform destroy
```

## Layout

```
templates/
  main.tf                  resources (namespace)
  providers.tf             provider configuration
  variables.tf             all inputs
  outputs.tf               values returned to the caller
  terraform.tfvars         (copy from .example) your values
  versions.tf              Terraform + provider version constraints
  .gitignore               never commit state / secrets
  modules/
    globals/               shared values, re-exported as outputs
```

## Rules of thumb

- `main.tf` holds resources; keep `variables.tf` / `outputs.tf` per concern.
- Name files after what they contain, not after environments.
- Never commit `*.tfstate`, `.terraform/` or real credentials.
- Copy this folder as the starting point of every new project.