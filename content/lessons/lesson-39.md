- How a team actually ships Terraform: plans on pull requests, applies on merge, credentials
  that never sit in a repository.
- This lab follows the DevOps Directive course ("Developer Workflows and Automation") and
  the syllabus' CI/CD module.

---

## 01. The standard workflow

```
feature branch → PR → CI: fmt/validate/tflint → CI: terraform plan (comment)
     → review → merge → CI: terraform apply → state updated, infra live
```

- The golden rule: **nobody applies from a laptop**.
- The plan a reviewer saw on the PR is the plan that gets applied - same code, same
  variables.

---

## 02. GitHub Actions: plan on PR

```yaml

name: Terraform
on:
  pull_request:
  push:
    branches: [main]

permissions:
  id-token: write      # OIDC - no long-lived keys
  contents: read
  pull-requests: write # comment the plan on the PR

jobs:
  plan:
    runs-on: ubuntu-latest
    if: github.event_name == 'pull_request'
    steps:
      - uses: actions/checkout@v4
      - uses: hashicorp/setup-terraform@v3
      - uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: arn:aws:iam::123456789012:role/terraform
          aws-region: us-east-1

      - run: terraform fmt -check -recursive
      - run: terraform init
      - run: terraform validate
      - name: Plan
        run: terraform plan -out=tfplan
      - run: terraform show -no-color tfplan > plan.txt

      - name: Comment plan on PR
        uses: actions/github-script@v7
        with:
          script: |
            const body = require('fs').readFileSync('plan.txt','utf8');
            github.rest.issues.createComment({
              issue_number: context.issue.number,
              owner: context.repo.owner, repo: context.repo.repo,
              body: '```\n' + body.slice(0, 60000) + '\n```'
            });
```

---

## 03. GitHub Actions: apply on merge

```yaml
  apply:
    runs-on: ubuntu-latest
    if: github.ref == 'refs/heads/main' && github.event_name == 'push'
    steps:
      - uses: actions/checkout@v4
      - uses: hashicorp/setup-terraform@v3
      - uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: arn:aws:iam::123456789012:role/terraform
          aws-region: us-east-1
      - run: terraform init
      - run: terraform apply -auto-approve
```

- Notes:

- **OIDC** (`role-to-assume`) replaces stored access keys entirely.
- `-auto-approve` is safe *here* because the approved artifact is the plan
  reviewed on the PR; the same flag on a laptop skips the review.
- Remote state + locking (lesson 17) is what makes two pipelines safe.

---

## 04. Reproducible plans: plan files

```sh
terraform plan -out=tfplan     # freeze the exact plan
terraform show tfplan           # inspect it
terraform apply tfplan          # apply exactly what was approved
```

- Saving `tfplan` as a CI artifact lets a reviewer download the identical plan that production
  will receive.

---

## 05. Terraform Cloud / alternative runners

- The same workflow exists as a service: connect the Git repo, Terraform Cloud runs plan on
  VCS-driven PRs, shows the plan in the UI, requires manual approval, then applies - with
  Sentinel policies and cost estimation built in.
- GitLab CI (`terraform` + `gitlab` S3 backend), Jenkins and Azure DevOps pipelines follow the
  identical plan/apply shape.

---

## 06. Try it locally

```sh
# simulate the CI checks on the capstone project
terraform fmt -check -recursive
terraform init -backend=false
terraform validate
terraform plan -out=tfplan && terraform show tfplan | head -40
```

---

## 07. Azure DevOps: the pipeline is Terraform too

- `labs/cicd/azure-devops` (TerraformLabs `Samples/Azure-devops-pipeline-setup`) takes the idea one step further than the GitHub Actions
  examples: the pipeline itself - variable group, build definition, secrets - is provisioned
  by Terraform.

| File | What it provisions |
| --- | --- |
| `terraform.tf` | Required providers (`azuredevops`, `azurerm`, `azuread`) + an `azurerm` remote backend. |
| `variables.tf` | `yamldecode(file("../dev-setup.yml"))` into `local.config`, then builds `local.pipeline_variables` (a map used by the key vault). |
| `azuread.tf` | The service principal password (`random_password` + `azuread_service_principal_password`). |
| `azuredevops.tf` | The `azuredevops` provider (org URL + PAT), the project/repo data sources, a variable group and a YAML build definition with a schedule. |
| `azurekeyvault.tf` | Every pipeline variable written into Key Vault secrets with `for_each`. |
| `azurestorage.tf` | A SAS token for the state storage account. |

- Details worth noticing:

- `for_each = local.pipeline_variables` on `azurerm_key_vault_secret` is
  lesson 14's loop applied to credentials - one secret per map entry.
- The build definition declares its own repository, YAML path and schedule:
  pipelines as code, managed as code.
- The provider block needs a real Azure DevOps personal access token, and `../dev-setup.yml` supplies
  project, repository and subscription names.
- Treat it as a reference architecture, not a runnable sandbox - it touches a real Azure
  organization.
- The plan/apply shape is identical to the GitHub Actions workflow: review the plan, merge,
  apply.
- Only the runner changes.
