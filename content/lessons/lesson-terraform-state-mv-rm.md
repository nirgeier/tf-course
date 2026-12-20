## Terraform docs - `terraform state mv`, `rm` and `replace-provider`

Docs: [https://developer.hashicorp.com/terraform/cli/commands/state](https://developer.hashicorp.com/terraform/cli/commands/state)

#### Notes

- The `terraform state` subcommands manipulate the state file directly - they change what Terraform **tracks**, never the real infrastructure.

## 01. `state mv` - rename or relocate a resource

```sh
terraform state list
# kubernetes_namespace.codewizard

terraform state mv kubernetes_namespace.codewizard kubernetes_namespace.demo
terraform state mv module.old.module.new        # whole modules can move too
```

- Use it when you refactor addresses in `.tf` files - without `mv`, Terraform would plan a destroy + create.
- Terraform 1.1+ has a declarative equivalent, the `moved` block:

  ```hcl
  moved {
    from = kubernetes_namespace.codewizard
    to   = kubernetes_namespace.demo
  }
  ```

- Prefer `moved`: it is reviewable code that runs on everyone's next plan, not a one-off command in someone's shell history.

## 02. `state rm` - stop tracking, keep running

```sh
terraform state rm kubernetes_namespace.codewizard
```

- Removes the resource from state - Terraform will no longer manage or destroy it. The real resource keeps running.
- Typical uses: handing a resource to another stack, or detaching before re-importing it under a new address.
- There is also a declarative `removed` block for planning the detach in code:

  ```hcl
  removed {
    from    = kubernetes_namespace.codewizard
    provider = kubernetes
  }
  ```

## 03. `state replace-provider` - re-point to a new provider

```sh
# after moving from hashicorp/aws to a company mirror
terraform state replace-provider hashicorp/aws mycorp/aws
```

- Rewrites provider references in state - required when a provider changes its source name, otherwise every resource looks like a destroy/create.

## 04. `state pull` / `state push` - move state between backends

```sh
terraform state pull > backup.tfstate    # download from remote backend
terraform state push new-backend.tfstate # upload (rare, dangerous - use migrate)
```

- `pull` is a safe backup/inspection tool. `push` can overwrite remote state - prefer the backend's `terraform init -migrate-state` for moving between backends.

  | Command                       | Description                                   |
  | ----------------------------- | --------------------------------------------- |
  | `state list`                  | list addresses in state                       |
  | `state mv SRC DST`            | rename / relocate an address                  |
  | `state rm ADDR`               | detach a resource (it keeps running)           |
  | `state show ADDR`             | dump one resource's attributes                 |
  | `state replace-provider A B`  | re-point state at a new provider source        |
  | `state pull` / `state push`   | download / upload state (push with caution)    |

## 05. Golden rules

- Back up first: `terraform state pull > backup-$(date +%F).tfstate`.
- After any state surgery, run `terraform plan` - it must show **no changes**.
- Remember the declarative twins: `moved`, `removed` and `import` blocks do all of this as reviewable code.

## 06. Hands-On

1. Apply the lab config, then `terraform state mv` a resource to a new address (edit the `.tf` accordingly) and confirm the plan is clean.
2. `terraform state rm` a resource and verify `terraform plan` no longer mentions it.
3. Pull a state backup, and re-import or re-`mv` the resource back.
