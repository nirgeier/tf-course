## Terraform docs - `terraform import` and the `import` block

Docs: [https://developer.hashicorp.com/terraform/cli/commands/import](https://developer.hashicorp.com/terraform/cli/commands/import) and [https://developer.hashicorp.com/terraform/language/import](https://developer.hashicorp.com/terraform/language/import)

#### Notes

- Importing brings **existing infrastructure** under Terraform management: the resource stays running, Terraform just starts tracking it in state.
- There are two ways to do it: the classic **`terraform import` CLI command** and the declarative **`import` block** in HCL (Terraform 1.5+).

## 01. Import from the CLI

- The command takes a resource **address** from your configuration and a **provider-specific ID** of the real resource:

  ```sh
  # address                      provider ID
  terraform import kubernetes_namespace.demo codewizard
  terraform import aws_s3_bucket.logs my-bucket-name
  terraform import aws_instance.web i-0123456789abcdef0
  ```

- The address must already exist in your `.tf` files with a matching `resource` block - import only writes state, it never generates configuration.
- After importing, always run:

  ```sh
  terraform plan    # shows the diff between real attributes and your config
  ```

- Expect a diff on the first plan: anything the real resource has that your config does not set will show up. Adjust the config (or use `-generate-config-out`, see section 04) until the plan is clean.

## 02. Import CLI flags that matter

  | Command                                | Description                                          |
  | -------------------------------------- | ---------------------------------------------------- |
  | `terraform import ADDR ID`             | import one resource                                  |
  | `terraform import -provider='aws.west' ADDR ID` | pick a provider instance explicitly      |
  | `terraform import -var-file=prod.tfvars ADDR ID` | supply variables the config needs        |
  | `terraform import -config=other/ ADDR ID`        | import against a different config        |

- Multiple providers? The ID format differs per provider - for AWS it is usually the resource name or ARN; check the provider docs for the exact ID.

## 03. Import with HCL: the `import` block

- Since Terraform 1.5 you can declare imports as code - reviewable in PRs, idempotent, and no separate CLI invocation:

  ```hcl
  import {
    to = kubernetes_namespace.demo
    id = "codewizard"
  }
  ```

- `to` is the resource address, `id` the real resource ID - exactly the same pair the CLI takes, but stored in configuration.
- Run it with a normal apply:

  ```sh
  terraform plan     # shows "N import will be performed"
  terraform apply    # imports, then the block becomes a no-op
  ```

- The block only runs while the resource is missing from state; after a successful import it is silently skipped, so it is safe to keep or delete afterwards.

## 04. Bulk imports with `for_each`

- The `import` block supports `for_each` - import dozens of resources from a list or map:

  ```hcl
  variable "namespace_ids" {
    type = set(string)
    default = ["codewizard", "legacy-app", "monitoring"]
  }

  import {
    for_each = var.namespace_ids
    to       = kubernetes_namespace.this[each.key]
    id       = each.value
  }
  ```

- Or generate configuration for what you imported:

  ```sh
  terraform plan -generate-config-out=generated.tf
  ```

- Terraform writes resource blocks matching the imported state - the fastest way to bootstrap config for a large existing estate.

## 05. CLI vs HCL import - which to use?

  | Aspect          | `terraform import` (CLI)          | `import` block (HCL)              |
  | --------------- | --------------------------------- | --------------------------------- |
  | Available since | Terraform 0.7+                    | Terraform 1.5+                    |
  | Reviewable      | no - runs ad hoc                  | yes - lives in the repo, in PRs   |
  | Bulk imports    | shell loop over IDs               | native `for_each`                 |
  | Idempotent      | errors if already in state        | skips silently                    |
  | One-off fixes   | ideal                             | overkill                          |
  | Team handover   | knowledge in someone's shell history | knowledge in the repository   |

- Rule of thumb: **one-off rescue imports** with the CLI, **planned adoption of existing infrastructure** with `import` blocks.

## 06. Renaming instead of importing: `moved`

- If you are refactoring (not adopting), the `moved` block rewrites the address in state without touching the resource:

  ```hcl
  moved {
    from = kubernetes_namespace.old_name
    to   = kubernetes_namespace.this[0]
  }
  ```

- `terraform plan` then shows only the rename - no destroy/create churn.

## 07. Hands-On

1. Create a resource manually (`kubectl create ns imported-demo` or an AWS resource of your choice).
2. Write the `resource` block for it and import with the CLI: `terraform import <address> <id>`.
3. `terraform plan` - clean up the diff until it is empty.
4. `terraform state rm <address>`, then import the same resource again using an `import` block and apply.
5. Compare the two plans side by side and note what each approach leaves behind in the repo.

---

## 08. Hands-On Lab: import a live namespace into Terraform

- The sections above explain import in general; this lab walks a real resource end-to-end: create it outside Terraform, import it with the CLI, clean up the diff, detach with `state rm`, modify it by hand and import again to see the drift.

### 08.01. Getting started

- For this Lab we will create a namespace in our cluster and them we will import it

  ```sh
  # Clean any previous data is any
  $ kubectl delete ns codewizard
  namespace "codewizard" deleted

  # Create the desired namespace
  $ kubectl create ns codewizard
  namespace/codewizard created

  # Add label to our namespace
  $ kubectl label ns codewizard demo=terraform
  namespace/codewizard labeled
  ```

### 01.02. Set the `kubeapi` port

- In order to be able to work with localhost we need to set the `kubeapi` port so terraform will be able to use it.
  ```sh
  # Set the desired port for kubeapi.
  # This port will be set under the kubernetes provider
  kubectl proxy --port=34567 --address='0.0.0.0' --accept-hosts='^.*' &
  ```

### 01.03. Set the `kubernetes` provider

- In this sample since we will need to import we add the host entry

  ```hcl
  # Add the kubernetes provider
  provider "kubernetes" {
    # Set the minikbue context
    # Tell Terraform that we are running our cluster under Minikube.
    config_context_cluster = "minikube"

    # Set the path to the kubeconfig
    config_path = "~/.kube/config"

    # We need to set this port or the import might fail
    # This is the same port as we defined in the previous step
    host = "http://localhost:34567"
  }

  ```

### 08.02. Import the namespace

- Lets import the existing namespace with terraform
- The import command for importing namespace is the following:

```hcl
$ terraform import kubernetes_namespace.codewizard_namespace codewizard
```

- If we did not set the kubeapi port we will likely to get error like:

  ```sh
  kubernetes_namespace.codewizard_namespace: Importing from ID "codewizard"...
  kubernetes_namespace.codewizard_namespace: Import prepared!
  Prepared kubernetes_namespace for import
  kubernetes_namespace.codewizard_namespace: Refreshing state... [id=codewizard]

  # This is the error that we might get if the port is not set (the default is port 80)
  Error: Get "http://localhost/api/v1/namespaces/codewizard": dial tcp [::1]:80: connect: connection refused
  ```

### 02.01. Add the missing configuration

- We expect to get the following error:

  ```hcl
  Error: resource address "kubernetes_namespace.codewizard_namespace" does not exist in the configuration.

  Before importing this resource, please create its configuration in the root module. For example:

  resource "kubernetes_namespace" "codewizard_namespace" {
    # (resource arguments)
  }
  ```

> **In order to use Terraform import with a remote state backend,**  
> **you may need to set local variables equivalent to the remote workspace variables.**

- Lets fix it by adding the code above to our main.tf
  ```hcl
  # Add this line to the main.tf
  resource "kubernetes_namespace" "codewizard_namespace" {}
  ```

### 02.02. Try to import again

- Once we added the missing configuration we can try and import again
- Now we expect to see the success message: `Import successful!`

  ```hcl
  $ terraform import kubernetes_namespace.codewizard_namespace codewizard

  kubernetes_namespace.codewizard_namespace: Importing from ID "codewizard"...
  kubernetes_namespace.codewizard_namespace: Import prepared!
    Prepared kubernetes_namespace for import
  kubernetes_namespace.codewizard_namespace: Refreshing state... [id=codewizard]

  Import successful!

  The resources that were imported are shown above. These resources are now in
  your Terraform state and will henceforth be managed by Terraform.
  ```

### 02.03. Check the import

- First lets see the resource name
  ```hcl
  $ terraform state list
  kubernetes_namespace.codewizard_namespace
  ```
- Now lets see what was imported.

  ```hcl
  $ terraform show

  # kubernetes_namespace.codewizard_namespace:
  resource "kubernetes_namespace" "codewizard_namespace" {
      id = "codewizard"

      metadata {
          annotations      = {}
          generation       = 0
          labels           = {
            "role" = "terraform"
          }
          labels           = {}
          name             = "codewizard"
          resource_version = "10266"
          uid              = "30746c98-f7de-426c-9cea-0190aabbeff8"
      }

      timeouts {}
  }
  ```

### 08.03. Modify the namespace

### 03.01. Add label to the namespace

- Lets add some label to the namespace

  ```sh
  kubectl label ns codewizard test-label=123
  ```

- Test that the label was added

  ```sh
  kubectl describe ns codewizard
  ```

### 03.01. Remove the existing resource form terraform

- Lets remove the existing namespace and re-import it to see if terraform will pick the added labels

  ```hcl
  $ terraform state rm kubernetes_namespace.codewizard_namespace

  Removed kubernetes_namespace.codewizard_namespace
  Successfully removed 1 resource instance(s).
  ```

### 03.02. Import again to view changes

```hcl
$ terraform import kubernetes_namespace.codewizard_namespace codewizard
kubernetes_namespace.codewizard_namespace: Importing from ID "codewizard"...
kubernetes_namespace.codewizard_namespace: Import prepared!
  Prepared kubernetes_namespace for import
kubernetes_namespace.codewizard_namespace: Refreshing state... [id=codewizard]

Import successful!

The resources that were imported are shown above. These resources are now in
your Terraform state and will henceforth be managed by Terraform.
```

### 03.02. Verify changes

- Verify that terraform grab the labels that we added

  ```hcl
  $ terraform show

  # kubernetes_namespace.codewizard_namespace:
  resource "kubernetes_namespace" "codewizard_namespace" {
      id = "codewizard"

      metadata {
          annotations      = {}
          generation       = 0
          labels           = {
              "role" = "terraform"
              "test-label" = "123" <--------------- The label we added
          }
          name             = "codewizard"
          resource_version = "17517"
          uid              = "30746c98-f7de-426c-9cea-0190aabbeff8"
      }

      timeouts {}
  }
  ```

### 08.04. `Terraform refresh`

- We can do the update which we did previously mush easier and faster with `terraform refresh`
- Lets update the namespace

  ```sh
  $ kubectl label ns codewizard test-label2=12345 --overwrite

  namespace/codewizard labeled
  ```

### 04.01. Load the changes

- Lets user `terraform refresh` to load the changes

  ```hcl
  $ terraform refresh

  kubernetes_namespace.codewizard_namespace: Refreshing state... [id=codewizard]
  ```

### 04.02. Review changes

```hcl
terraform show
# kubernetes_namespace.codewizard_namespace:
resource "kubernetes_namespace" "codewizard_namespace" {
  id = "codewizard"

  metadata {
      annotations      = {}
      generation       = 0
      labels           = {
          "role" = "terraform"
          "test-label"  = "12345"
          "test-label2" = "12345"
      }
      name             = "codewizard"
      resource_version = "18253"
      uid              = "30746c98-f7de-426c-9cea-0190aabbeff8"
  }

  timeouts {}
}
```

### 08.05. Cleanup

- Delete all the created resources
  ```hcl
  terraform destroy -auto-approve
  ```
