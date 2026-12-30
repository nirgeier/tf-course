# Terragrunt lab files

Use a fresh copy of this directory so the lab state and kubeconfig stay
separate from any other infrastructure. The labs use Terragrunt 1.2.4 and
Terraform 1.5+ or OpenTofu 1.6+. When both engines are installed, set
`TG_TF_PATH=terraform` or `TG_TF_PATH=tofu` to choose one for the entire lab.
See the [installation guide](https://docs.terragrunt.com/getting-started/install/).

## Basics: units and stacks

From this directory, run the examples without cloud credentials or provider
downloads. Review the plan before applying either example.

```bash
(
  cd basics/live/dev
  terragrunt run --all plan
  terragrunt run --all apply
  terragrunt --working-dir ./consumer output -raw message
  terragrunt run --all destroy
)
```

The consumer prints `Received: Hello from dev`. The `service` and `consumer`
units are tracked in separate files under `basics/.state/`.

```bash
(
  cd basics/explicit
  terragrunt stack generate
  terragrunt stack run plan
  terragrunt stack run apply
  terragrunt stack output --format raw message.message
  terragrunt stack run destroy
  terragrunt stack clean
)
```

The stack output is `Hello from an explicit stack`.

## Adding environments (dev, staging and prod)

`basics/live/dev` uses `env.hcl` and a `root.hcl` backend path that includes
`path_relative_to_include("root")`, so copying the `dev` `.hcl` files into
`basics/live/staging` or `basics/live/prod` and editing each `env.hcl` gives
isolated state and outputs per environment. Lab 12 on the workshop site
(`How to Work with Multiple Environments`) walks through this end to end.

## Kubernetes: dev, staging and prod

Follow the [Kubernetes mini-project guide](kubernetes/README.md). It is the
same step-by-step lesson that appears on the workshop site, from checking
your tools to deploying, verifying, updating, and cleaning up the app.

- The mini-project creates its own kind cluster. Lab 06 on the workshop site
  instead shows how to use an existing Kind, Minikube, or local Kubernetes
  cluster.
- For an existing cluster, both the readiness hook and the generated
  provider use `.kube/config` and `TG_LAB_KUBE_CONTEXT`. Keep that file and
  context unchanged until you destroy the lab resources.

## File-by-file reference

Start with the file for the value or behavior you want to change. Each authored
configuration has inline notes explaining its inputs, outputs, and dependencies.

| Basics file | What it owns |
| --- | --- |
| [`basics/root.hcl`](basics/root.hcl) | Shared local state naming and the generated `managed_by` output |
| [`basics/live/dev/env.hcl`](basics/live/dev/env.hcl) | Environment name for the service unit |
| [`basics/live/dev/service/terragrunt.hcl`](basics/live/dev/service/terragrunt.hcl) | Producer that reads the environment and outputs the greeting |
| [`basics/live/dev/consumer/terragrunt.hcl`](basics/live/dev/consumer/terragrunt.hcl) | Downstream unit that reads the producer's output |
| [`basics/explicit/terragrunt.stack.hcl`](basics/explicit/terragrunt.stack.hcl) | Explicit stack entry point and its message value |
| [`basics/catalog/units/message/terragrunt.hcl`](basics/catalog/units/message/terragrunt.hcl) | Unit template instantiated by the explicit stack |
| [`basics/modules/message/main.tf`](basics/modules/message/main.tf) | Provider-free module shared by all three units |

| Kubernetes file | What it owns |
| --- | --- |
| [`kubernetes/README.md`](kubernetes/README.md) | Cluster setup, verification, staged update, and cleanup |
| [`kubernetes/root.hcl`](kubernetes/root.hcl) | Per-unit backends, generated provider, state-lock timeout, and cluster readiness hook |
| [`kubernetes/live/environments.hcl`](kubernetes/live/environments.hcl) | Editable image, message, and replica count for each environment |
| [`kubernetes/live/terragrunt.stack.hcl`](kubernetes/live/terragrunt.stack.hcl) | Entry point that expands one catalog stack per environment |
| [`kubernetes/catalog/stacks/environment/terragrunt.stack.hcl`](kubernetes/catalog/stacks/environment/terragrunt.stack.hcl) | App and namespace units, output wiring, and preview mocks |
| [`kubernetes/catalog/units/namespace/terragrunt.hcl`](kubernetes/catalog/units/namespace/terragrunt.hcl) | Adapts the environment value to the namespace module |
| [`kubernetes/catalog/units/app/terragrunt.hcl`](kubernetes/catalog/units/app/terragrunt.hcl) | Adapts web settings to the app module and defines the preview flag |
| [`kubernetes/modules/namespace/main.tf`](kubernetes/modules/namespace/main.tf) | Namespace validation, resource, and name output |
| [`kubernetes/modules/app/variables.tf`](kubernetes/modules/app/variables.tf) | Required app inputs and replica validation |
| [`kubernetes/modules/app/main.tf`](kubernetes/modules/app/main.tf) | ConfigMap, Deployment, readiness probe, ClusterIP Service, and DNS output |

The lab [`.gitignore`](.gitignore) explains which files are generated locally.
Do not edit `.terragrunt-stack/` or `.terragrunt-cache/` to change the lab.
Those directories contain generated artifacts; `.state/` is live state and
must be kept until the resources have been destroyed.
