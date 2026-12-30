- Real projects need **dev / staging / prod** from the same code.
- This lab compares the two mainstream approaches - separate directories and workspaces -
  and wires each environment to its own remote state (covered in the DevOps Directive
  course, "Managing Multiple Environments", and in the Kubesimplify crash course).

---

## 01. Option A - separate directories + shared modules

- The most explicit approach: one root configuration per environment, all reusing the same
  modules.

```
infra/
  modules/
    web/                    main.tf, variables.tf, outputs.tf
  envs/
    dev/
      main.tf               module "web" { source = "../../modules/web" ... }
      backend.tf            s3 key = "dev/terraform.tfstate"
      dev.tfvars
    prod/
      main.tf               module "web" { source = "../../modules/web" ... }
      backend.tf            s3 key = "prod/terraform.tfstate"
      prod.tfvars
```

```hcl

terraform {
  backend "s3" {
    bucket         = "my-tf-state"
    key            = "dev/terraform.tfstate"     # one state per environment
    region         = "us-east-1"
    dynamodb_table = "tf-locks"
  }
}
```

```sh
cd envs/dev  && terraform init && terraform apply -var-file=dev.tfvars
cd ../prod   && terraform init && terraform apply -var-file=prod.tfvars
```

- Advantages: everything about an environment is visible in one folder; different provider
  accounts/regions per env are trivial; blast radius is physically separated.

---

## 02. Option B - workspaces

- Terraform's built-in mechanism: one configuration, several isolated state files selected
  by name (lesson 15 covers the commands):

```sh
terraform workspace new dev
terraform workspace new prod
terraform workspace select prod
terraform apply -var="instance_count=3"
```

- Each workspace keeps its own state; `terraform.workspace` lets the config branch on the environment:

```hcl
locals {
  instance_count = terraform.workspace == "prod" ? 3 : 1
}
```

> **Warning**
> Workspaces share the *same backend configuration* - you cannot point dev
> at one AWS account and prod at another. For that (and for per-env approval
> flows), separate directories win. Many teams therefore use workspaces only
> for short-lived feature environments.

---

## 03. Share data between environments

- Whatever the layout, environments consume each other through outputs:

```hcl
data "terraform_remote_state" "network" {
  backend = "s3"
  config = {
    bucket = "my-tf-state"
    key    = "dev/network/terraform.tfstate"
    region = "us-east-1"
  }
}

output "vpc_id" {
  value = data.terraform_remote_state.network.outputs.vpc_id
}
```

---

## 04. Rule of thumb

| Need                                | Use                          |
| ----------------------------------- | ---------------------------- |
| Different accounts / regions / VPCs | Separate directories         |
| Identical infra, many temp envs     | Workspaces                   |
| Team visibility & PR-per-env        | Separate directories         |
| Quick local experiments             | Workspaces or `local_file`   |

---

## 05. Cleanup

```sh
terraform workspace select default
terraform workspace delete dev
terraform workspace delete prod
terraform destroy -auto-approve
```
