### Terraform CLI Docs - `terraform refresh`

- Docs: [https://www.terraform.io/docs/cli/commands/refresh.html](https://www.terraform.io/docs/cli/commands/refresh.html)

#### Notes

- The `terraform refresh` command reads the current settings from all managed remote objects and updates the Terraform state to match.
- This **won't modify** your real remote objects, but it **will modify** the the Terraform state.
- This ensures Terraform has an accurate view of what is in the current environment.
- You shouldn't typically need to use this command, because Terraform automatically performs the same refreshing actions as a part of creating a plan in both the `terraform plan` and `terraform apply` commands.
- This command is here primarily for backward compatibility, but we don't recommend using it because it provides no opportunity to review the effects of the operation before updating the state.

### 01. `terraform refresh` without exiting resources

```hcl
$ terraform refresh
╷
│ Warning: Empty or non-existent state
│
│ There are currently no resources tracked in the state, so there is nothing to refresh.
```

### 02. Refresh existing resource

- If there are no changes:

```hcl
$ terraform refresh
kubernetes_namespace.codewizard_namespace: Refreshing state... [id=codewizard]
```

### 03. Create a change

- Lets create a change and than refresh

```sh
# Add label to the desired namespace
kubectl label ns codewizard role=admin
```

### 04. Refresh the changes

- Refresh and check the changes

```hcl
$ terraform refresh

kubernetes_namespace.codewizard_namespace: Refreshing state... [id=codewizard]
```

### 05. View the changes

```hcl
# use the `terraform state` command with the resource name to view the changes

$ terraform state show kubernetes_namespace.codewizard_namespace

# kubernetes_namespace.codewizard_namespace:
resource "kubernetes_namespace" "codewizard_namespace" {
    id = "codewizard"

    metadata {
        annotations      = {}
        generation       = 0
        labels           = {
            "role" = "admin" <-------- Here is our change
        }
        name             = "codewizard"
        resource_version = "903"
        uid              = "922b6194-5870-4759-b94f-146785cd319b"
    }
}
```
