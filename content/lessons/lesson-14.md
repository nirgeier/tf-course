## Terraform docs - `terraform apply` flags

- Docs: [https://developer.hashicorp.com/terraform/cli/commands/apply](https://developer.hashicorp.com/terraform/cli/commands/apply)

#### Notes

- `terraform apply` is where changes become real - the flags below control **what** gets applied and **whether you get asked**.

## 01. `-auto-approve`: skip the confirmation

```sh
terraform apply -auto-approve    # no "Do you want to perform these actions?"
```

- Handy in sandboxes and scripts; **dangerous in production** - you skip the last human review of the plan.
- Safer pattern: review the plan file first, then apply exactly it (approval is implicit because you applied the reviewed artifact):

  ```sh
  terraform plan -out=tfplan
  terraform apply tfplan         # no prompt, but only what you reviewed
  ```

## 02. `-target`: apply a subset

```sh
terraform apply -target=kubernetes_namespace.demo
terraform apply -target=module.network   # whole subtree
```

- Applies only the addressed resource (and its dependencies) - an emergency tool for un-sticking a broken apply.
- **Not** a normal workflow: `-target` can leave the configuration and state inconsistent.
- Fix the code instead, and re-run without `-target` as soon as possible.

## 03. `-replace`: force recreation

```sh
terraform apply -replace=aws_instance.web
terraform apply -replace='module.pod[0].kubernetes_pod.this'
```

- Marks a specific resource for recreation on the next apply - the surgical alternative to `-target` when one resource is wedged.
- Prefer `terraform taint`-style replacement through code or `force-replace` provider arguments where available.

## 04. Flags at a glance

  | Flag                        | Effect                                    | When to use            |
  | --------------------------- | ----------------------------------------- | ---------------------- |
  | `-auto-approve`             | skip the confirmation prompt              | sandboxes, CI          |
  | `tfplan` (saved plan)       | apply exactly the reviewed plan           | production, always     |
  | `-target=ADDR`              | apply a subset of resources               | emergencies only       |
  | `-replace=ADDR`             | recreate one resource                     | stuck resource         |
  | `-refresh=false`            | skip the state refresh before planning    | huge states, CI speed  |

## 05. Hands-On

- 1.
- Apply with `-auto-approve` in your sandbox and note the missing prompt.
- 2. `terraform plan -out=tfplan`, then `terraform apply tfplan` - compare the safety of both flows.
- 3.
- Break one resource on purpose and repair it with `terraform apply -replace=<address>`.
