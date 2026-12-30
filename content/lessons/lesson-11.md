## Terraform CLI docs - `terraform show`

- Docs: [https://developer.hashicorp.com/terraform/cli/commands/show](https://developer.hashicorp.com/terraform/cli/commands/show)

#### Notes

- The `terraform show` command outputs and updates configuration files, state files, and planned changes in a human-readable format.

## 01. Show the current state

```sh
terraform show                 # human-readable state
terraform show -json           # machine-readable state (for scripts)
terraform show terraform.tfstate   # an explicit state file
```

- Without arguments `show` reads the state of the current workspace.
- The state view lists every managed resource with its attributes - this is the ground truth of what Terraform believes exists.

## 02. Show a saved plan

```sh
terraform plan -out=tfplan     # save the plan
terraform show tfplan          # inspect exactly what apply would do
terraform apply tfplan         # apply that exact plan
```

- Showing a plan file is the safest review loop: what you approve is byte-for-byte what gets applied.

## 03. Show with filters

  | Command                            | Description                              |
  | ---------------------------------- | ---------------------------------------- |
  | `terraform show -json`             | JSON output for tooling                  |
  | `terraform show -state=path`       | read state from a specific path          |
  | `terraform show -no-color`         | strip ANSI colors (logs, CI)             |

## 04. Hands-On

- Save a plan with `terraform plan -out=tfplan`, display it with `terraform show tfplan`, and count the resources it declares with `terraform show -json tfplan | jq '.planned_values.root_module | keys'`.
