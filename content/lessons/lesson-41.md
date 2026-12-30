- The capstone: a complete, real-world Terraform project - the practice project from the
  Kubesimplify crash course, shaped into this course's final lab.
- You will provision a small application stack on AWS: networking, a database, an
  application server and a remote state backend, organized with modules.

- Reference implementations:

- Course repo: <https://github.com/kubesimplify/terraform-crash-course-2024>
- Demo application: <https://github.com/verma-kunal/nodejs-mysql>

---

## 01. What we are building

```
            ┌────────────────────────── VPC ──────────────────────────┐
            │  public subnet                private subnet            │
  internet ─┼─► EC2 (Node.js app) ────────► RDS (MySQL)               │
            │     user_data install            no public access       │
            └─────────────────────────────────────────────────────────┘
  state: S3 bucket + DynamoDB lock, one key per environment
  code:  modules/{networking,security,database,app} + root main.tf
```

- Components:

| Component      | Terraform resource                        |
| -------------- | ----------------------------------------- |
| VPC + subnets  | `aws_vpc`, `aws_subnet`, route tables     |
| Security       | `aws_security_group` (app: 80/443, db: 3306 from app only) |
| Database       | `aws_db_instance` (MySQL)                 |
| App server     | `aws_instance` + `user_data` (Node.js + MySQL driver) |
| Keys           | `aws_key_pair`                            |
| State backend  | `aws_s3_bucket` + `aws_dynamodb_table`    |

---

## 02. Scaffold the project

```
terraform-capstone/
  main.tf                 root: calls the modules
  versions.tf             required_version + providers
  providers.tf            aws provider, region from variable
  variables.tf            region, cidr, instance type, db size...
  outputs.tf              app public IP / DNS, db endpoint
  backend.tf              s3 backend (created after bootstrap)
  terraform.tfvars        your values (gitignored)
  modules/
    networking/           vpc, subnets, internet gateway, routes
    security/             security groups (app, db, bastion)
    database/             aws_db_instance
    app/                  aws_instance + templatefile user_data
```

- Build them bottom-up: networking first, then security, database, app - `terraform apply` each layer and
  `terraform plan` the next.

---

## 03. Templates: user_data as a templatefile

- The app server installs itself at boot.
- Keep the script a template so values (DB endpoint, app port) are injected, not
  concatenated:

```hcl

#!/bin/bash
yum update -y
yum install -y mysql
curl -fsSL https://rpm.nodesource.com/setup_20.x | bash -
yum install -y nodejs
# clone the demo app and point it at the database
git clone https://github.com/verma-kunal/nodejs-mysql /opt/app
sed -i "s/localhost/${db_endpoint}/" /opt/app/db.js
systemctl enable --now app
```

```hcl
resource "aws_instance" "app" {
  # ...
  user_data = templatefile("${path.module}/user_data.tftpl", {
    db_endpoint = var.db_endpoint
  })
}
```

---

## 04. Bootstrap, then switch to remote state

- 1.
- Create the state bucket + lock table with a tiny bootstrap config (lesson 17 did exactly
  this).
- 2.
- Declare `backend "s3"` in `backend.tf` and `terraform init -migrate-state`.
- 3.
- From now on, every environment applies from CI (lesson 25) - not laptops.

---

## 05. Verify

```sh
terraform output app_public_ip
curl http://$(terraform output -raw app_public_ip)   # the Node.js app
terraform plan -detailed-exitcode; echo $?           # 0 = no drift
```

- Then tear it all down - `terraform destroy` per layer, bootstrap bucket last.

---

## 06. Extensions (when you want more)

- Add an **ALB** + ACME certificate instead of a bare EC2 IP.
- Split dev/prod into directories (lesson 23) and wire dev → prod outputs.
- Add `terraform test` scenarios (lesson 24) and the GitHub Actions
  pipeline (lesson 25) to the repo.
- Replace the MySQL user/password in `user_data` with a Vault / Secrets
  Manager lookup (syllabus module 10).
