## Terraform docs - `terraform plan -destroy` and `-refresh-only`

- Docs: [https://developer.hashicorp.com/terraform/cli/commands/plan](https://developer.hashicorp.com/terraform/cli/commands/plan)

#### Notes

- `terraform plan` has two special modes: a plan that **only destroys**, and a plan that **only reconciles** the state with reality.

## 01. Plan a full teardown: `-destroy`

```sh
terraform plan -destroy          # preview destroying everything
terraform plan -destroy -out=destroy.tfplan
terraform apply destroy.tfplan   # execute exactly that preview
```

- `-destroy` plans the removal of every resource in the state - the preview of `terraform destroy`.
- Reviewing the destroy plan before applying it catches "oh wait, this one is production" moments.

## 02. Drift check without changes: `-refresh-only`

```sh
terraform plan -refresh-only     # update state from reality, no config changes
terraform apply -refresh-only    # execute the refresh
```

- `-refresh-only` updates the state file to match the real world **without planning any config changes** - perfect for scheduled drift detection in CI.
- It will not fix drift; it only makes the state honest.
- Next, a normal plan shows what config changes are needed.

## 03. Narrow the blast radius

  | Flag                    | Effect                                        |
  | ----------------------- | --------------------------------------------- |
  | `-destroy`              | plan only removals                            |
  | `-refresh-only`         | plan only state reconciliation                |
  | `-refresh=false`        | skip the refresh step entirely (faster plans) |
  | `-out=file`             | save the plan for exact re-apply              |

- Combining modes: `-destroy` and `-refresh-only` are mutually exclusive - Terraform rejects the combination.

## 04. Hands-On

- 1.
- Run `terraform plan -destroy` and count the resources it would remove.
- 2.
- Delete a resource by hand (outside Terraform), run `terraform plan -refresh-only`, and observe the state update with
  no config diff.
- 3.
- Run a normal `terraform plan` afterwards - it now proposes recreating the deleted resource.
