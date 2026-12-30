## Terraform CLI docs - `terraform version`

- Docs: [https://developer.hashicorp.com/terraform/cli/commands/version](https://developer.hashicorp.com/terraform/cli/commands/version)

#### Notes

- The `terraform version` command prints the Terraform version currently in use.
- It is the cheapest sanity check you can run: it tells you which binary your shell will actually execute.

## 01. Why check the version first

- Terraform 0.13+ moved providers into separate plugins - configurations are **not** portable across major versions.
- Teams standardize the version with a `required_version` constraint:

  ```hcl
  terraform {
    required_version = ">= 1.6.0"
  }
  ```

- `terraform version` is the first thing to run when a teammate reports "it works on my machine".

## 02. Useful flags

  | Command                      | Description                                        |
  | ---------------------------- | -------------------------------------------------- |
  | `terraform version`          | print the Terraform version                        |
  | `terraform version -json`    | machine-readable output (for scripts and CI)       |
  | `terraform -version`         | same command, flag style                            |
  | `terraform version` (in dir) | also shows any `.terraform.lock.hcl` provider info |

## 03. Hands-On

- Run `terraform version -json` and pipe it to `jq -r .terraform_version` to print just the number.
- Add a `required_version` block to the lab configuration and run `terraform init` - then install or switch versions and watch `terraform` refuse to run when the constraint is not met.
