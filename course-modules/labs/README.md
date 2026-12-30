# Deploy and Verify the Local Module

## Write the local caller

Start with the child module you wrote in Labs 01-05. Run the following in
the same Bash shell, then save the complete file below at
`module/examples/kind/main.tf`.

```bash
cd "$MODULES_WORKSPACE"
mkdir -p module/examples/kind
```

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
  description = "Dedicated kubeconfig for the disposable training cluster."
  type        = string
  default     = ".kube/config"
}

variable "kube_context" {
  description = "Explicit kubeconfig context for the training cluster."
  type        = string
  default     = "kind-modules-course"
}

variable "namespace" {
  description = "Unused namespace to dedicate to this deployment."
  type        = string
  default     = "modules-web"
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
  source    = "../.."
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

This directory is a separate Terraform root. `source = "../.."` loads the
child module you created. The root chooses the kubeconfig and context,
pins the Kubernetes provider, and forwards the child outputs.

If using the finished reference download instead, open its directory
containing `module/` and run `export MODULES_WORKSPACE="$PWD"`. The caller
is already included there.

## Prepare an isolated cluster

Install [Docker](https://docs.docker.com/engine/install/),
[kind](https://kind.sigs.k8s.io/docs/user/quick-start/#installation), and
[kubectl](https://kubernetes.io/docs/tasks/tools/). Start Docker. `curl`
is only needed for the optional local port-forward check.

```bash
cd "$MODULES_WORKSPACE/module/examples/kind"
docker info --format '{{.ServerVersion}}'
kind version
kubectl version --client
kind get clusters
test ! -e .kube/config && test ! -L .kube/config && echo "Lab kubeconfig path is unused."
```

If `modules-course` is listed or the kubeconfig path isn't free, stop.
Use a clean lab environment; do not overwrite another cluster's configuration.

Create the kind cluster:

```bash
mkdir -p .kube
kind create cluster --name modules-course --image kindest/node:v1.37.0 \
  --kubeconfig "$PWD/.kube/config" --wait 180s
export MODULES_KUBECONFIG="$PWD/.kube/config"
export MODULES_KUBE_CONTEXT=kind-modules-course
```

Alternatively, use a disposable **test** cluster with an existing
kubeconfig. Replace both example values below with yours and skip `kind create`
and `kind delete`.

```bash
export MODULES_KUBECONFIG="/absolute/path/to/test-kubeconfig"
export MODULES_KUBE_CONTEXT="your-test-context"
```

Whichever cluster you use, point both Terraform and `kubectl` at the same
explicit context. Keep these settings for the tasks and Lab 08.

```bash
export TF_VAR_kubeconfig_path="$MODULES_KUBECONFIG"
export TF_VAR_kube_context="$MODULES_KUBE_CONTEXT"
lab_kubectl() {
  kubectl --kubeconfig "$MODULES_KUBECONFIG" --context "$MODULES_KUBE_CONTEXT" "$@"
}
lab_kubectl get nodes
lab_kubectl get namespace modules-web --ignore-not-found -o name
```

Wait for a `Ready` node. The namespace check must print nothing before
you deploy. Stop if it prints a name: this module owns every Namespace
it creates, and destroying that Namespace also removes other objects in it.

## Apply the module through the root

```bash
cd "$MODULES_WORKSPACE/module/examples/kind"
terraform fmt -check
terraform init
terraform validate
terraform plan -out=nginx.tfplan
terraform show -no-color nginx.tfplan
```

- Review the saved plan before applying it. It should add exactly one
  Namespace, one Deployment, and one ClusterIP Service. Stop if it shows
  unrelated resources or tries to claim an existing namespace.

```bash
terraform apply nginx.tfplan
NS=$(terraform output -raw namespace)
SVC=$(terraform output -raw service_name)
terraform output -raw service_port
lab_kubectl -n "$NS" rollout status deployment/nginx --timeout=120s
lab_kubectl -n "$NS" get deployment,pods,service
lab_kubectl -n "$NS" get endpointslices -l "kubernetes.io/service-name=$SVC"
```

- Expect `modules-web`, `nginx`, Service port `80`, and one Ready replica.
- An EndpointSlice with a matching Pod IP shows the Service selected the
  Pod. An empty endpoint list after rollout suggests a selector mismatch.

## Verify the HTTP response and scale

```bash
lab_kubectl get --raw "/api/v1/namespaces/$NS/services/http:$SVC:http/proxy/" |
  grep -F 'Welcome to nginx!'
```

This exercises the Service through the Kubernetes API proxy. To view the
same page in your browser, keep this command running in the lab terminal:

```bash
lab_kubectl -n "$NS" port-forward "service/$SVC" 18080:80
```

Open <http://127.0.0.1:18080/> or run this from a second terminal. Stop
forwarding with Ctrl-C in the lab terminal when done.

```bash
curl -fsS http://127.0.0.1:18080/ | grep -F 'Welcome to nginx!'
```

```bash
terraform plan -var='replicas=2' -out=scale.tfplan
```

- The plan should update the Deployment in place without replacing the
  Namespace or Service. Apply only if that is what you see.

```bash
terraform apply scale.tfplan
lab_kubectl -n "$NS" rollout status deployment/nginx --timeout=120s
lab_kubectl -n "$NS" get deployment nginx
lab_kubectl get --raw "/api/v1/namespaces/$NS/services/http:$SVC:http/proxy/" |
  grep -F 'Welcome to nginx!'
```

- Expect two Ready replicas and the same HTTP response.
- If rollout fails, check image pulls, probe failures, and available resources:

```bash
lab_kubectl -n "$NS" get pods -l app.kubernetes.io/name=nginx
lab_kubectl -n "$NS" describe pods -l app.kubernetes.io/name=nginx
```

## Destroy the lab resources

- Run this after Task 02 and Lab 08 if you want to reuse the cluster.
  Clean up those separate deployments before deleting the cluster.
- Use the same root, kubeconfig, and context. Keep state until after destroy.

```bash
cd "$MODULES_WORKSPACE/module/examples/kind"
NS=$(terraform output -raw namespace)
terraform destroy -var='replicas=2'
terraform state list
lab_kubectl get namespace "$NS" --ignore-not-found -o name
```

- Approve only the three lab deletions. The state and namespace checks
  should print nothing.
- Delete the kind cluster you created for this lab only after cleanup:

```bash
kind delete cluster --name modules-course --kubeconfig "$MODULES_KUBECONFIG"
```

After you no longer need the cluster, clear the settings from this terminal:

```bash
unset TF_VAR_kubeconfig_path TF_VAR_kube_context MODULES_KUBECONFIG MODULES_KUBE_CONTEXT
unset -f lab_kubectl
```
