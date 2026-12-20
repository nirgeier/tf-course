## 07. Azure DevOps: the pipeline is Terraform too

`labs/cicd/azure-devops` (TerraformLabs `Samples/Azure-devops-pipeline-setup`)
takes the idea one step further than the GitHub Actions examples: the
pipeline itself - variable group, build definition, secrets - is provisioned
by Terraform.

| File | What it provisions |
| --- | --- |
| `terraform.tf` | Required providers (`azuredevops`, `azurerm`, `azuread`) + an `azurerm` remote backend. |
| `variables.tf` | `yamldecode(file("../dev-setup.yml"))` into `local.config`, then builds `local.pipeline_variables` (a map used by the key vault). |
| `azuread.tf` | The service principal password (`random_password` + `azuread_service_principal_password`). |
| `azuredevops.tf` | The `azuredevops` provider (org URL + PAT), the project/repo data sources, a variable group and a YAML build definition with a schedule. |
| `azurekeyvault.tf` | Every pipeline variable written into Key Vault secrets with `for_each`. |
| `azurestorage.tf` | A SAS token for the state storage account. |

Details worth noticing:

- `for_each = local.pipeline_variables` on `azurerm_key_vault_secret` is
  lesson 14's loop applied to credentials - one secret per map entry.
- The build definition declares its own repository, YAML path and schedule:
  pipelines as code, managed as code.
- The provider block needs a real Azure DevOps personal access token, and
  `../dev-setup.yml` supplies project, repository and subscription names.
  Treat it as a reference architecture, not a runnable sandbox - it touches
  a real Azure organization.
- The plan/apply shape is identical to the GitHub Actions workflow: review
  the plan, merge, apply. Only the runner changes.
