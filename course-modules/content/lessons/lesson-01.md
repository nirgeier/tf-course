## Start with the module contract

- A **root module** is the directory where you run Terraform. It chooses the
  Kubernetes cluster and calls a reusable **child module** with a `module` block.
- Our child module creates one **Namespace**, one nginx **Deployment**, and
  one **ClusterIP Service**. It does not create a cluster, configure the
  Kubernetes provider, or open a public port.
- The caller provides `namespace`. It can override `replicas` (default `1`)
  and `image` (default `nginx:alpine`).
- The module returns `namespace`, `service_name`, and `service_port`. The
  caller uses these values instead of hardcoding what is deployed.
- The Namespace is owned by this module. Destroying it also deletes anything
  else placed inside it; give the exercise an unused namespace.

## Start with an empty workspace

Use a Bash shell and [Terraform 1.7 or newer](https://developer.hashicorp.com/terraform/install).
The first `terraform init` needs access to the provider registry. You do not
need a cluster until Lab 06 or a GitHub account until Lab 07.

```bash
terraform version
export MODULES_WORKSPACE="$HOME/terraform-modules-lab"
mkdir "$MODULES_WORKSPACE" &&
  mkdir -p "$MODULES_WORKSPACE/module/tests" "$MODULES_WORKSPACE/module/examples/kind" &&
  cd "$MODULES_WORKSPACE"
pwd
```

If the directory already exists, choose a new name in the `export` command
and try again. Keep the same terminal for the labs; if you reopen it, set
`MODULES_WORKSPACE` to the absolute path you just created.

Use **Copy** on blocks that show a file and save the content to the named
path. Run `bash` blocks in your terminal. Labs build on the preceding lab;
files you already wrote stay in place unless the next step says to replace
them. The download is only a finished reference.

Create `.gitignore` at the workspace root:

```text
# Never publish local cluster credentials, provider caches, state, or plan files.
.kube/
.terraform/
.terraform.lock.hcl
*.tfstate*
*.tfplan
*.tfvars
*.tfvars.json
crash.log
```

By Lab 07 your workspace will contain the following files. You will write
each of them in the lab that introduces it.

```text
.gitignore
module/
  main.tf                 Namespace, Deployment, and Service
  variables.tf            Inputs and validation
  outputs.tf              Values callers can read
  versions.tf             Terraform and provider requirements
  tests/nginx.tftest.hcl   Tests that run with a mock provider
  examples/kind/main.tf   Root module, provider configuration, and local call
  README.md               Documentation shown to module users
```

## Separate requirements from configuration

- Create `module/versions.tf` with the following content. It declares the
  `hashicorp/kubernetes` provider source and the supported version range.
  The reusable module has no `provider`
  block and does not read the caller's kubeconfig.

```hcl
terraform {
  required_version = ">= 1.7.0"

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 2.38.0, < 3.0.0"
    }
  }
}
```

## Initialize the child module

```bash
cd "$MODULES_WORKSPACE/module"
terraform fmt -check
terraform init -backend=false
terraform validate
```

Expect Terraform to install a Kubernetes provider in the allowed range and
report that the configuration is valid. Leave the local provider files in
place for Labs 02-05.

- `module/examples/kind/main.tf` pins one provider version for this course
  and supplies the kubeconfig path and context. Child resources inherit
  that provider configuration from the root.
- The local caller uses `source = "../.."` because its folder is two
  levels under the module root. Lab 08 writes a separate caller with a
  Registry address.
