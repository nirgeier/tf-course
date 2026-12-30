## Define and validate the namespace input

- Create `module/variables.tf` with this complete definition. Without
  `default`, the caller must supply the input.
- Require the caller to choose the name so that two deployments do not
  silently target the same namespace.
- Kubernetes namespace names are at most 63 characters. This validation
  also rejects uppercase letters, underscores, and leading or trailing hyphens.

```hcl
variable "namespace" {
  description = "Name of the dedicated namespace this module creates and owns."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$", var.namespace))
    error_message = "Use 1 to 63 lowercase letters, digits or hyphens, starting and ending with a letter or digit."
  }
}
```

## Create the Namespace

Create `module/main.tf` with this complete content:

```hcl
resource "kubernetes_namespace_v1" "app" {
  metadata {
    name = var.namespace
  }
}
```

- Later resources set `metadata.namespace` to
  `kubernetes_namespace_v1.app.metadata[0].name`, not `var.namespace`.
- Both expressions give the same string, but only the resource reference
  tells Terraform to create the Namespace first and remove it last.
- A name change replaces the Namespace. Check that a planned change will
  not delete data or workloads you did not intend to manage.

## Check your work

```bash
cd "$MODULES_WORKSPACE/module"
terraform fmt -check
terraform validate
```

No cluster is needed. `validate` checks the configuration; Lab 05 uses
mocked plans to check both a valid name and an invalid name.
