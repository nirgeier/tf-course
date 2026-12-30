## The environment design

- The project uses one local Kubernetes cluster and three separate namespaces.
- This lab uses an existing cluster.
- The capstone in Lab 07 starts from a fresh [kind](https://kind.sigs.k8s.io/docs/user/quick-start/) cluster.
- Each namespace has its own ConfigMap, Deployment, and ClusterIP Service.
- There are two independently tracked units per environment: the namespace
  unit and the app unit.
- Separate namespaces and state files are useful for this lab; production
  typically also has separate credentials, backends, policies, and often
  clusters.

| Environment | Namespace | Replicas | Page body |
| --- | --- | --- | --- |
| dev | `tg-dev` | 1 | `Hello from dev` |
| staging | `tg-staging` | 2 | `Hello from staging` |
| prod | `tg-prod` | 3 | `Hello from prod` |

## Follow the environment variables

```text
kubernetes/
  root.hcl                          Shared backend and generated provider
  live/
    environments.hcl                Message, image, and replica count per environment
    terragrunt.stack.hcl             Expands one stack per environment key
  catalog/
    stacks/environment/             One topology instantiated three times
    units/namespace/ and units/app/  Reusable Terragrunt unit configurations
  modules/
    namespace/ and app/              Terraform code for the actual resources
```

- `live/environments.hcl` holds the non-sensitive settings.
- The live stack reads that file with `read_terragrunt_config`.
- Its `expansion` block runs `for_each` over the environment map: keys
  (`dev`, `staging`, `prod`) become stable directory names and values become
  instance-specific settings.

```hcl
stack "environment" {
  expansion {
    for_each = local.environments
  }

  source = "../catalog/stacks/environment"
  path   = each.key
  values = merge(each.value, { environment = each.key })
}
```

- The nested stack passes the necessary values to each unit.
- The app unit sends `values.replicas` to `inputs.replicas`; the `.tf`
  module validates `var.replicas` and uses it in the Deployment.
- The namespace is not another hard-coded input: `autoinclude` creates a
  dependency on the namespace unit, whose output the app consumes.

## Shared settings and guardrails

- Both units include `root.hcl` with `merge_strategy = "deep"`.
- This keeps each unit's own `terraform.source` and the root's
  `extra_arguments` and `before_hook`.
- The shared config sets a lock wait time, generates a Kubernetes provider
  with a lab-only kubeconfig and context, and places state under `.state/`
  outside the generated tree.
- On apply and destroy the hook checks that the intended cluster's API is
  ready before making changes.

## Inspect the generated topology

```bash
cd kubernetes/live
terragrunt hcl fmt --check
terragrunt stack generate
terragrunt find --filter 'type=unit'
terragrunt dag graph
```

- There should be six units: `namespace` and `app` for each of `dev`,
  `staging`, and `prod`.
- The graph has three edges, each connecting an app to its own namespace.
- `stack generate` only writes configuration and does not need a Kubernetes
  cluster.

- Read the generated staging app's values and dependency wiring:

```bash
cat .terragrunt-stack/staging/.terragrunt-stack/app/terragrunt.values.hcl
cat .terragrunt-stack/staging/.terragrunt-stack/app/terragrunt.autoinclude.hcl
```

- Check that the values file has staging's two replicas and message, and
  that the autoinclude file depends on its sibling `../namespace`, not dev
  or prod.

## Validate and plan without a cluster

```bash
terragrunt hcl validate --inputs --strict
terragrunt stack run plan
```

- Run validation **after** `stack generate`: raw catalog templates need
  `values` from the stack, so the generated units are the real configuration
  to check.
- `terragrunt hcl validate --inputs --strict` downloads each unit's module and checks that every `inputs` key matches a declared `variable`
  and that all required variables are supplied.
- Expect `All variables passed in by terragrunt are in use` and `All required inputs are passed in by terragrunt`.
- Warnings about a dependency having "no outputs, but mock outputs provided" are expected
  before the first apply: no namespace has been created yet.
- Mocks are allowed only for `plan` and `validate`; they never stand in for real state during `apply`.
- `terragrunt stack run plan` reports six units: each namespace plans 1 resource to add, and each app plans 3
  (ConfigMap, Deployment, and Service).
- It creates no Kubernetes objects, so no cluster or kubeconfig is needed yet.
- Make changes in `environments.hcl`, the catalog, or `root.hcl`, never in
  `.terragrunt-stack`; regenerate before validating or planning again.

## Run and test the dev and prod stacks separately

- Use a fresh copy of the lab files, `kubectl`, `kind`, Terragrunt 1.2.4, and Terraform.
- Keep the same Bash session open and run from `kubernetes/live` after generating the stacks above.
- Use a local **test** Kind cluster, not a production cluster.
- Your Kubernetes account needs permission to manage namespaces and app resources and to
  query the Service proxy.

```bash
kind get clusters
export LAB_PROJECT="$(cd .. && pwd)"
export LAB_KUBECONFIG="$LAB_PROJECT/.kube/config"
export KIND_CLUSTER=tg-course
export TG_LAB_KUBE_CONTEXT="kind-$KIND_CLUSTER"
export TG_TF_PATH=terraform
```

- If `tg-course` is not listed, create it explicitly (the same command Lab 07
  uses):

```bash
mkdir -p "$LAB_PROJECT/.kube"
kind create cluster --name "$KIND_CLUSTER" --image kindest/node:v1.37.0 \
  --kubeconfig "$LAB_KUBECONFIG" --wait 180s
```

- Save the cluster credentials in the lab's private `.kube/config`, not your default kubeconfig, and
  confirm the nodes are `Ready`.
- Do not commit or share this file, and don't switch clusters while this lab has state:

```bash
prepare_lab_kubeconfig() {
  mkdir -p "$LAB_PROJECT/.kube"
  kind get kubeconfig --name "$KIND_CLUSTER" > "$LAB_KUBECONFIG"
  chmod 600 "$LAB_KUBECONFIG"
  kubectl --kubeconfig "$LAB_KUBECONFIG" --context "$TG_LAB_KUBE_CONTEXT" get nodes
}
prepare_lab_kubeconfig
```

- Define `lab_kubectl` so tests use the same config and context as the
  Terragrunt provider and its readiness hook.

```bash
lab_kubectl() {
  kubectl --kubeconfig "$LAB_KUBECONFIG" --context "$TG_LAB_KUBE_CONTEXT" "$@"
}
```

- The top-level stack generates all three environments, but `--working-dir` selects just one nested
  stack.
- Don't run an unscoped `stack run apply` here.

### 1. Plan and apply dev

```bash
terragrunt --working-dir ./.terragrunt-stack/dev stack run plan
terragrunt --working-dir ./.terragrunt-stack/dev stack run apply
```

- Check the plan before running apply.
- On a fresh cluster, expect the namespace unit to add one resource and the app unit to add
  three: a ConfigMap, Deployment, and Service.
- Stop if the plan lists staging or prod units.
- Confirm the apply only for dev.
- Terragrunt creates `tg-dev` first and passes the real namespace output to the app.
- Define and run this check.
- It waits for the rollout, checks the number of ready replicas, and reads the response
  through the Kubernetes Service.

```bash
verify_environment() (
  set -eu
  ns="tg-$1"
  lab_kubectl -n "$ns" rollout status deployment/web --timeout=120s
  ready=$(lab_kubectl -n "$ns" get deployment web -o jsonpath='{.status.readyReplicas}')
  page=$(lab_kubectl get --raw "/api/v1/namespaces/$ns/services/http:web:http/proxy/")
  if [ "$ready" != "$2" ] || [ "$page" != "Hello from $1" ]; then
    printf '%s: expected %s ready and "Hello from %s"; got %s and "%s"\n' \
      "$ns" "$2" "$1" "$ready" "$page" >&2
    exit 1
  fi
  printf '%s: %s ready, %s\n' "$ns" "$ready" "$page"
)
verify_environment dev 1
lab_kubectl get namespaces tg-staging tg-prod --ignore-not-found -o name
```

- Expect `tg-dev: 1 ready, Hello from dev`.
- The namespace check should print nothing: neither staging nor prod exists.

### 2. Plan and apply prod, then retest dev

```bash
terragrunt --working-dir ./.terragrunt-stack/prod stack run plan
terragrunt --working-dir ./.terragrunt-stack/prod stack run apply
```

- Review and approve only prod's `namespace` and `app` units.
- Neither dev nor staging should appear in the queue.

```bash
verify_environment prod 3
verify_environment dev 1
lab_kubectl get namespace tg-staging --ignore-not-found -o name
```

- Expect `tg-prod: 3 ready, Hello from prod`, then
  `tg-dev: 1 ready, Hello from dev`.
- The final command should print nothing: generating staging's config did
  not deploy it, and the prod apply did not change the dev page or replica count.
- If a rollout times out, inspect the pods in the affected namespace, for
  example `lab_kubectl -n tg-prod get pods`, and describe a pod that isn't ready.

### 3. Clean up dev and prod

- Confirm each scoped destroy and check that the namespace query prints nothing.
- Keep the state and kubeconfig until both destroys finish.
- This removes only the lab resources, not the existing cluster.

```bash
terragrunt --working-dir ./.terragrunt-stack/prod stack run destroy
terragrunt --working-dir ./.terragrunt-stack/dev stack run destroy
lab_kubectl get namespaces tg-dev tg-prod --ignore-not-found -o name
```

```bash
terragrunt stack clean
rm -- "$LAB_KUBECONFIG"
unset TG_LAB_KUBE_CONTEXT
```

- [Lab 07](07-Kubernetes-Mini-Project-Dev-Staging-and-Prod.html) starts from a
  fresh cluster and covers deploying all three environments and updating only
  staging.
