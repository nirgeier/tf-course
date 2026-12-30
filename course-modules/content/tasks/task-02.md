# Verify and scale nginx

## Before you start
Use the disposable cluster and full caller you created in Lab 06. Keep
the same Bash terminal with `MODULES_WORKSPACE`, the Lab 06 kubeconfig
variables, and `lab_kubectl`. The task uses a new Terraform root and
namespace so it won't change your Lab 06 deployment.

## Exercises
1. Review the resource addresses before applying the saved plan.
2. Confirm one ready replica and the nginx response through the Service.
3. Scale to two replicas and verify that the Service still reaches nginx.
4. Destroy the example and confirm its namespace and state are empty.

## Goal
Show how a caller update changes the Deployment without recreating its Service.

## Solution

### Set up a separate root

```bash
TASK_ROOT="$MODULES_WORKSPACE/module/examples/kind-task"
mkdir "$TASK_ROOT" &&
  cp "$MODULES_WORKSPACE/module/examples/kind/main.tf" "$TASK_ROOT/main.tf" &&
  cd "$TASK_ROOT"
pwd
lab_kubectl get namespace modules-task-web --ignore-not-found -o name
```

Stop if the directory already exists, if `pwd` isn't the new `kind-task`
root, or if the namespace check prints a name. The file is the complete
caller you wrote in Lab 06; keeping the same directory depth makes its
`source = "../.."` work here too.

### Review and apply the initial plan

```bash
terraform init
terraform validate
terraform plan -var='namespace=modules-task-web' -out=task.tfplan
terraform show -no-color task.tfplan
```

Expect only three additions: the Namespace, Deployment, and Service.

```bash
terraform apply task.tfplan
TASK_NS=$(terraform output -raw namespace)
TASK_SVC=$(terraform output -raw service_name)
lab_kubectl -n "$TASK_NS" rollout status deployment/nginx --timeout=120s
lab_kubectl -n "$TASK_NS" get deployment nginx
lab_kubectl get --raw "/api/v1/namespaces/$TASK_NS/services/http:$TASK_SVC:http/proxy/" |
  grep -F 'Welcome to nginx!'
```

Expect one ready replica and the nginx welcome page.

### Scale and verify without replacing the Service

```bash
terraform plan -var='namespace=modules-task-web' -var='replicas=2' -out=task-scale.tfplan
terraform show -no-color task-scale.tfplan
```

Expect one in-place Deployment update, with no replacements or Service changes.

```bash
terraform apply task-scale.tfplan
lab_kubectl -n "$TASK_NS" rollout status deployment/nginx --timeout=120s
lab_kubectl -n "$TASK_NS" get deployment nginx
lab_kubectl get --raw "/api/v1/namespaces/$TASK_NS/services/http:$TASK_SVC:http/proxy/" |
  grep -F 'Welcome to nginx!'
```

Expect two ready replicas and the same HTTP response.

### Clean up just the task deployment

```bash
cd "$TASK_ROOT"
terraform destroy -var='namespace=modules-task-web' -var='replicas=2'
terraform state list
lab_kubectl get namespace "$TASK_NS" --ignore-not-found -o name
cd "$MODULES_WORKSPACE"
```

Approve only the deletions in `modules-task-web`. Both checks should be
empty. Leave the cluster running for Lab 08.
