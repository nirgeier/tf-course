## Terraform CLI docs - `terraform force-unlock`

- Docs: [https://developer.hashicorp.com/terraform/cli/commands/force-unlock](https://developer.hashicorp.com/terraform/cli/commands/force-unlock)

#### Notes

- `terraform force-unlock` forcibly releases the state lock - use it when a previous operation died and left the state locked.

## 01. When you need it

- Remote backends (S3 + DynamoDB, Terraform Cloud, ...) take a **lock** so two operations never write the state at once.
- If a run is interrupted (Ctrl-C, crashed runner, killed laptop), the lock can stay behind:

  ```text
  Error acquiring the state lock
  Lock Info:
    ID:            b1c2d3...
    Operation:     OperationTypeOperationApply
    Who:           user@host
  ```

## 02. Releasing the lock

```sh
terraform force-unlock <LOCK-ID>        # the ID is printed in the error
terraform force-unlock -force <LOCK-ID> # skip the confirmation prompt (CI)
```

- Before unlocking, make sure **no other operation is actually running** - unlocking a live run can corrupt the state.

  | Command                              | Description                            |
  | ------------------------------------ | -------------------------------------- |
  | `terraform force-unlock <ID>`        | release the lock after confirmation    |
  | `terraform force-unlock -force <ID>` | release without prompting (automation) |

## 03. Hands-On

- On the S3 backend lab, interrupt `terraform apply` mid-run, confirm the lock error, then release it with `terraform force-unlock` and run `terraform plan` again to prove the state is healthy.
