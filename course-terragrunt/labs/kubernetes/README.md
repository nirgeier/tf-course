# Kubernetes Mini-Project: Dev, Staging and Prod

- Build one local Kubernetes cluster and deploy the same nginx application
  to three environments using Terragrunt.
- At the finish line, dev, staging and prod each serve their own HTTP page
  and have independent state.
- You'll then update staging without changing the other two.
- No cloud account is needed.

- Read the inline comments alongside the steps to follow a setting from source to resource.
  `live/environments.hcl` contains the values you edit. `live/terragrunt.stack.hcl` expands the keys into directories. `catalog/stacks/environment/terragrunt.stack.hcl` creates
  the two units for each environment and wires the namespace output to the app.
- The unit templates under `catalog/units/` select the modules and adapt stack values into inputs.
- The modules under `modules/` declare Kubernetes resources, while `root.hcl` supplies the backend,
  lab-specific provider configuration, and readiness hook.
- For example, `staging.replicas` travels through both stack definitions and the app template before it
  becomes `spec.replicas` in the Deployment.

## 01. Get the files and check your tools

- Use **Download lab files** in the workshop; unzip `terragrunt-labs.zip`
  and open the extracted `terragrunt-labs` directory in a terminal.
- If you cloned the course instead, start with `cd course-terragrunt/labs`
  from the repo root.
- This lab is self-contained: you do not have to complete earlier labs.

- Use a fresh copy and keep one Bash session open throughout.
- Run each block in order.
- Stop if a command fails or a checkpoint doesn't match.

- Install [Terragrunt 1.2.4](https://github.com/gruntwork-io/terragrunt/releases/tag/v1.2.4)
  and either [Terraform](https://developer.hashicorp.com/terraform/install)
  1.5+ or [OpenTofu](https://opentofu.org/docs/intro/install/) 1.6+.
- Start a local Docker engine.
- Install [kind](https://kind.sigs.k8s.io/docs/user/quick-start/) and
  [kubectl](https://kubernetes.io/docs/tasks/tools/install-kubectl/).
- The project was tested with kind 0.33.0 and Kubernetes 1.37.
- Use kubectl within one minor version of the server.
- The first run needs network access to download cluster, provider, and
  nginx images.

- From the lab directory:

```bash
cd kubernetes
export LAB_PROJECT="$PWD"
export LAB_KUBECONFIG="$LAB_PROJECT/.kube/config"
export TG_LAB_KUBE_CONTEXT=kind-tg-course
export TG_TF_PATH=terraform
terragrunt --version
"$TG_TF_PATH" version
kind version
kubectl version --client
docker info --format '{{.ServerVersion}}'
```

- If using OpenTofu, replace `export TG_TF_PATH=terraform` with
  `export TG_TF_PATH=tofu` before running the block.
- Use the same engine throughout.
- **Checkpoint:** all five version checks report a version.

## 02. Create the local cluster

- Run `kind get clusters` first.
- If `tg-course` already exists, stop; do not reuse or delete a cluster
  that this lab did not create.
- Start a separate kubeconfig so the project does not change your default
  context.

```bash
mkdir -p .kube
kind create cluster --name tg-course --image kindest/node:v1.37.0 \
  --kubeconfig "$LAB_KUBECONFIG" --wait 180s

lab_kubectl() {
  kubectl --kubeconfig "$LAB_KUBECONFIG" --context "$TG_LAB_KUBE_CONTEXT" "$@"
}
lab_kubectl get nodes
```

- **Checkpoint:** `tg-course-control-plane` is `Ready`.
- The cluster is bootstrapped separately because the Kubernetes provider
  needs its API and kubeconfig before Terraform or OpenTofu can manage
  Kubernetes resources.
- The Terragrunt hook checks this same API before apply and destroy.

## 03. Review the settings and generate the stacks

- Open `live/environments.hcl`.
- It sets the image, replica count and page content; it does not contain
  passwords or a kubeconfig.

- Leave its defaults in place for the first run:

| Environment | Namespace | Ready replicas | Expected HTTP response body |
| --- | --- | --- | --- |
| dev | `tg-dev` | 1 | `Hello from dev` |
| staging | `tg-staging` | 2 | `Hello from staging` |
| prod | `tg-prod` | 3 | `Hello from prod` |

```bash
cd "$LAB_PROJECT/live"
terragrunt hcl fmt --check
terragrunt stack generate
terragrunt find --filter 'type=unit'
terragrunt dag graph
```

- **Checkpoint:** `find` lists six units: `namespace` and `app` for each of
  the `dev`, `staging`, and `prod` paths under `.terragrunt-stack/`.
- The graph has three edges, each from an app to its environment's
  namespace.
- No Kubernetes objects are created by these commands.

- Trace one environment: `environments.hcl` -> `stack` and `expansion` ->
  catalog environment stack -> `unit` and `values` -> unit `inputs` ->
  Terraform module `variable` blocks.

- Read the generated staging app `terragrunt.values.hcl` and `terragrunt.autoinclude.hcl`:

```bash
cat .terragrunt-stack/staging/.terragrunt-stack/app/terragrunt.values.hcl
cat .terragrunt-stack/staging/.terragrunt-stack/app/terragrunt.autoinclude.hcl
```

- Look for `replicas = 2`, the staging message, and a dependency on
  `../namespace`.
- Make changes in the original inputs or catalog, never in these
  generated files.

## 04. Validate and plan the deployment

```bash
terragrunt hcl validate --inputs --strict
terragrunt stack run plan
```

- **Checkpoint:** the six units plan successfully.
- Each namespace plan shows **1 to add**; each app plan shows **3 to add**
  (ConfigMap, Deployment, Service).
- Before the first apply there is no namespace state, so the preview uses
  a mock output.
- The mock is allowed only for `plan` and `validate`.
- It does not create a namespace or stand in for real state during apply.

## 05. Deploy all three environments

```bash
terragrunt stack run apply
terragrunt stack output --format raw 'environment["prod"].app.service_dns'
find "$LAB_PROJECT/.state" -name terraform.tfstate
```

- Confirm the displayed queue only if it contains your six lab units.
- Terragrunt applies each namespace before its app and passes the actual
  namespace output into the app module.
- The output must be `web.tg-prod.svc.cluster.local`.
- You should see six backend files under `.state/`, one per running unit.

## 06. Verify the live application

- This check waits for the Deployments and requests the real web page
  through each ClusterIP Service.
- Define it once in the same shell; you'll run it again after editing
  staging.

```bash
STAGING_PAGE='Hello from staging'
verify_project() (
  set -eu
  replicas=1
  for env in dev staging prod; do
    ns="tg-$env"
    expected="Hello from $env"
    if [ "$env" = "staging" ]; then expected="$STAGING_PAGE"; fi
    lab_kubectl -n "$ns" rollout status deployment/web --timeout=120s
    ready=$(lab_kubectl -n "$ns" get deployment web -o jsonpath='{.status.readyReplicas}')
    page=$(lab_kubectl get --raw "/api/v1/namespaces/$ns/services/http:web:http/proxy/")
    if [ "$ready" != "$replicas" ] || [ "$page" != "$expected" ]; then
      printf '%s: expected %s ready replicas and "%s"; got %s and "%s"\n' \
        "$env" "$replicas" "$expected" "$ready" "$page" >&2
      exit 1
    fi
    printf '%s: %s ready, %s\n' "$env" "$ready" "$page"
    replicas=$((replicas + 1))
  done
)
verify_project
```

- **Checkpoint:** the check prints `dev: 1 ready, Hello from dev`,
  `staging: 2 ready, Hello from staging`, and `prod: 3 ready, Hello from prod`.
- You now have a working Terragrunt-managed application.

- To view it in a local browser, run `lab_kubectl -n tg-dev port-forward svc/web 8080:80` in this terminal and open <http://127.0.0.1:8080/>.
- Stop port forwarding with Ctrl-C when done.
- Use an unused local port if 8080 is taken.
- The Service does not expose a public port.

## 07. Preview only the namespace units

- The app template's `feature` and `exclude` blocks allow a namespace-only preview.
- From `live`, run:

```bash
terragrunt stack run --feature namespaces_only_plan=true -- plan
```

- **Checkpoint:** the queue plans the three namespace units, not the apps.
- This is a temporary preview flag, not a permission boundary or a
  replacement for the full reviewed plan.
- It does not delete or modify anything or change the next unflagged
  command.

## 08. Promote a change to staging only

- In `environments.hcl` (in the current `live` directory), replace
  `message = "Hello from staging"` with `message = "Staging release 2"` in
  the `staging` entry.
- Leave `dev` and `prod` unchanged.

```bash
terragrunt stack generate
terragrunt --working-dir ./.terragrunt-stack/staging stack run plan
```

- **Checkpoint:** only staging's namespace and app are in scope.
- The plan changes staging's ConfigMap and Deployment, with no creations
  or deletions.
- The page checksum changes the Deployment's pod template so the new page
  rolls out with new pods.

```bash
terragrunt --working-dir ./.terragrunt-stack/staging stack run apply
STAGING_PAGE='Staging release 2'
verify_project
```

- **Checkpoint:** only staging serves `Staging release 2`.
- Dev and prod continue to serve their original pages with their original
  replica counts.
- If you want to keep working with the project, leave it running here.

## 09. Clean up when you are finished

- Use the same project directory, cluster, and config.
- Do not delete the kind cluster, generated files or backend state before
  destroying.

```bash
cd "$LAB_PROJECT/live"
terragrunt stack run -- plan -destroy
terragrunt stack run destroy
lab_kubectl get namespaces
```

- **Checkpoint:** the destroy succeeds for all six units, and `tg-dev`,
  `tg-staging` and `tg-prod` are absent.
- Only then remove the generated configs and the cluster that you created:

```bash
terragrunt stack clean
kind delete cluster --name tg-course --kubeconfig "$LAB_KUBECONFIG"
```

## If a checkpoint fails

| Failure | What to check |
| --- | --- |
| Cluster isn't reachable | Start Docker and check `lab_kubectl get nodes`; recover the lab kubeconfig rather than switching to a different cluster |
| Fewer than six units | Run from `kubernetes/live`, regenerate, and inspect `environments.hcl` and the stack values |
| Apply cannot read the namespace output | Read the namespace unit's error in the run summary; fix the producer and replan without broadening mock permissions |
| A pod isn't Ready | Run `lab_kubectl -n tg-dev get pods` (or the affected namespace), then inspect the affected pod with `describe pod`; check for image pull errors |
| A plan wants to recreate unrelated objects | Stop and check `.state/`, working directory, and the lab kubeconfig; do not delete state or apply to hide a mismatch |

- The project uses stable features and a local backend.
- Use the separate advanced labs for cloud state and authentication,
  catalog scaffolding, and opt-in experiments; none of those is needed to
  run these three environments.
