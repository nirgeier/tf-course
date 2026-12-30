## Call the published module from a separate root

Complete Lab 07 or obtain the exact source address of a release your
instructor published from these labs. Keep the Lab 06 cluster running and
use the same terminal so the kubeconfig settings and `lab_kubectl` are
available. The Registry deployment uses its own root, state, and namespace.

```bash
REGISTRY_ROOT="$MODULES_WORKSPACE/registry-caller"
mkdir "$REGISTRY_ROOT" && cd "$REGISTRY_ROOT"
pwd
```

Stop if that directory already exists. Create `registry-caller/main.tf`
with the complete contents below. Replace `YOUR_GITHUB_OWNER/nginx/kubernetes`
with the exact source address from the Registry page. This lab uses `1.0.0`;
if your instructor supplied a different release, use its exact version.

```hcl
terraform {
  required_version = ">= 1.7.0"

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "= 2.38.0"
    }
  }
}

variable "kubeconfig_path" {
  description = "Path to the kubeconfig from Lab 06."
  type        = string
}

variable "kube_context" {
  description = "Kubeconfig context from Lab 06."
  type        = string
}

variable "namespace" {
  description = "Unused namespace for the separate Registry deployment."
  type        = string
  default     = "modules-registry-web"
}

variable "replicas" {
  description = "Desired number of nginx pods for this deployment."
  type        = number
  default     = 1
}

provider "kubernetes" {
  config_path    = pathexpand(var.kubeconfig_path)
  config_context = var.kube_context
}

module "web" {
  source    = "YOUR_GITHUB_OWNER/nginx/kubernetes"
  version   = "1.0.0"
  namespace = var.namespace
  replicas  = var.replicas
}

output "namespace" {
  value = module.web.namespace
}

output "service_name" {
  value = module.web.service_name
}

output "service_port" {
  value = module.web.service_port
}
```

## Pin, plan, and verify

```bash
cd "$REGISTRY_ROOT"
export TF_VAR_kubeconfig_path="$MODULES_KUBECONFIG"
export TF_VAR_kube_context="$MODULES_KUBE_CONTEXT"
lab_kubectl get namespace modules-registry-web --ignore-not-found -o name
```

The namespace check must print nothing. Stop if that namespace already exists.

```bash
terraform fmt -check
terraform init
terraform validate
terraform plan -out=registry.tfplan
terraform show -no-color registry.tfplan
```

- Look for a `terraform init` message downloading version `1.0.0` from the
  Registry instead of using a local path. The plan should add exactly the
  Namespace, Deployment, and Service in `modules-registry-web`.
- The module's `version` argument selects module code. The provider version
  in `required_providers` and its selection in `.terraform.lock.hcl` are
  separate; that lock file does not pin remote modules.

```bash
terraform apply registry.tfplan
REGISTRY_NS=$(terraform output -raw namespace)
REGISTRY_SVC=$(terraform output -raw service_name)
terraform output -raw service_port
lab_kubectl -n "$REGISTRY_NS" rollout status deployment/nginx --timeout=120s
lab_kubectl get --raw "/api/v1/namespaces/$REGISTRY_NS/services/http:$REGISTRY_SVC:http/proxy/" |
  grep -F 'Welcome to nginx!'
```

## Preview an upgrade without applying it

If a newer release is listed, review it before changing the pin. For
example, if `1.0.1` exists, replace just the `version` line inside
`module "web"` (not the provider version):

```hcl
  version   = "1.0.1"
```

```bash
terraform init -upgrade
terraform plan -out=registry-upgrade.tfplan
terraform show -no-color registry-upgrade.tfplan
```

Do not apply that preview. `init -upgrade` can also update providers within
their constraints; this root pins the Kubernetes provider separately.
To return to the original release before cleanup, restore the original
`version` line (shown for `1.0.0`) and reinitialize:

```hcl
  version   = "1.0.0"
```

```bash
terraform init -upgrade
```

Tag new releases as in Lab 07. Never move an existing release tag.

## Clean up the Registry deployment

```bash
cd "$REGISTRY_ROOT"
REGISTRY_NS=$(terraform output -raw namespace)
terraform destroy
terraform state list
lab_kubectl get namespace "$REGISTRY_NS" --ignore-not-found -o name
```

- Confirm only the Registry deployment's three objects are removed. Both
  checks should print nothing.
- Return to the original root from Lab 06 and clean up that deployment and
  the kind cluster. Don't delete a published module just to remove lab
  Kubernetes resources.
