## The architecture at a glance

- **Terragrunt** decides which Terraform or OpenTofu configuration to run, with what inputs, and in what order.
- **The engine** plans and changes the resources.
- **A provider**, such as the Kubernetes provider, translates resource operations into API calls.
- **The backend** stores the engine's state.

| Component | Where to find it | What it answers |
| --- | --- | --- |
| Terraform/OpenTofu module | A directory of `.tf` files | What resources, input types, provider requirements, and outputs does this code declare? |
| Terragrunt unit | A directory whose entry point is `terragrunt.hcl` | Where and with which inputs, backend, and dependencies do I run one instance of this code? |
| Terragrunt stack | A directory tree of units, or a blueprint in `terragrunt.stack.hcl` | Which units belong together, and do I discover existing units or generate them from templates? |
| Catalog | Reusable unit and stack templates, such as `basics/catalog/units/message/` | What layout or defaults should multiple deployments reuse? |
| Engine and providers | Terraform or OpenTofu, plus the providers required by the `.tf` code | What needs to change for this unit, and how are the changes performed? |
| Backend and state | Local file in this lab; may be remote in a team project | What objects does this unit already manage, and what outputs does it expose after apply? |

- Both tools use HCL, but blocks in `terragrunt.hcl` configure Terragrunt and blocks in `main.tf` configure the engine.
- A **block** uses braces and can have a label: `include "root" { ... }`.
- An **attribute** assigns a value: `inputs = { ... }` assigns a map, not a block.

```text
Single unit: terragrunt.hcl -> module + generated files -> engine -> backend state
Multi-unit:  stack -> unit discovery/generation -> dependency graph -> run queue
```

- For each queued unit, Terragrunt resolves its configuration and inputs.
- It stages the module from `terraform.source` and writes any generated files.
- It initializes the engine if needed and forwards the command, such as `plan` or `apply`.
- A stack coordinates the runs without combining them into one Terraform run or one state file.

## Module: reusable infrastructure code

- Open `basics/modules/message/main.tf`:

- The module declares a string variable named `message`.
- It passes the input to the built-in `terraform_data.message` resource.
- It exports the applied value as the `message` output.
- `terraform_data` needs no external provider download or cloud credentials.

- **Root module, child module, or unit?**

- The message module does not know about `dev`, Terragrunt, or the units that call it.
- Service and consumer reuse it as their **root module** with different inputs and backend addresses.
- A `module "child" { ... }` block in `.tf` calls a **child module** whose resources stay in the caller's state and resource graph.
- A Terragrunt `unit` block generates a separate entry point that can run and be tracked independently.
- Use child modules to compose code within a deployment; use separate units with distinct backend addresses for independent lifecycle and state.

## Unit: read the service configuration

- `basics/live/dev/service/terragrunt.hcl` is the producer unit.
- Ignoring comments, its four constructs are:

```hcl
include "root" {
  path = find_in_parent_folders("root.hcl")
}

locals {
  environment = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals.environment
}

terraform {
  source = "${get_parent_terragrunt_dir("root")}/modules/message"
}

inputs = {
  message = "Hello from ${local.environment}"
}
```

- **`include "root"`** finds `basics/root.hcl` and inherits its backend and generation rules.
  - The label `root` lets functions refer to this include by name.
  - `root.hcl` is shared configuration, not a runnable unit.
- **`locals`** reads the nearest `env.hcl` as data and binds its `locals.environment` value (`dev`) as `local.environment`.
  - Reading a file this way does not merge it or add it to the run queue.
- **`terraform`** selects `basics/modules/message` as the source, using the named include's directory as the anchor.
  - This Terragrunt block can configure the runner; a `terraform` block in `.tf` configures the engine, for example with `required_providers`.
- **`inputs`** supplies `message = "Hello from dev"` to the module's typed `var.message`.
  - Terragrunt normally passes inputs as `TF_VAR_` environment variables.
  - Other engine input sources can override them, as covered in Lab 03.

- A hand-authored `terragrunt.hcl` is already a unit.
- There is no `unit` block inside this file; that block belongs in an explicit stack and tells it what to generate.

## Shared configuration: backend, generation, and runner

- `basics/root.hcl` sets the `terragrunt_version_constraint` attribute, a `remote_state` block, and a standalone `generate` block:

- **`remote_state`** configures the engine backend.
  - Despite the name, this lab uses `backend = "local"`.
  - The nested `generate` map tells Terragrunt to write `backend.tf`.
  - `get_parent_terragrunt_dir()` anchors the path at `basics/`.
  - `path_relative_to_include("root")` appends `live/dev/service` or `live/dev/consumer`.
  - The engine writes resource state on apply, not during stack generation or the first plan.
- **`generate "metadata"`** writes `course_metadata.tf` with a `managed_by` output.
  - It leaves the authored module unchanged.
  - `overwrite_terragrunt` lets Terragrunt refresh its generated file without silently replacing a handwritten one.
- **Provider configuration** and **runner settings** do different jobs in `kubernetes/root.hcl`.
  - The module's `.tf` files declare which provider to install.
  - The generated `provider.tf` sets the lab kubeconfig and context.
  - A separate Terragrunt `terraform` block sets a lock timeout with `extra_arguments` and checks cluster readiness with a `before_hook`.

- Keep these directories separate in your mental model:

| Path | What it holds | What you should do |
| --- | --- | --- |
| `basics/modules/message/` | Authored engine code | Edit the module contract or resource code here. |
| `service/.terragrunt-cache/` | Disposable execution copy and generated `.tf` files | Inspect to troubleshoot; make fixes in the source or Terragrunt config. |
| `basics/.state/live/dev/service/terraform.tfstate` | The backend address for the service | Keep state for future plans and destroy. This path is outside the cache because the lab explicitly configures it that way. |
| `basics/explicit/.terragrunt-stack/` | Generated **Terragrunt** configurations, not the module source | Edit the stack or catalog, then regenerate. Destroy before cleaning generated units you still need for teardown. |

- After the first plan, `.terraform/terraform.tfstate` inside the cache may contain backend initialization metadata.
- It is not the resource state under `.state/` and does not mean anything was applied.

## Dependencies: data flow and run order

- In the consumer unit, `dependency "service"` points to the producer via `config_path = "../service"`.
- The consumer sets its input to `"Received: ${dependency.service.outputs.message}"`.
- `dependency` controls order **and** exposes outputs; `dependencies` controls order only.
- Outputs normally come from applied state, so a producer's plan does not publish a new output.
- Before the producer has state, this example substitutes a mock `message` for `plan` and `validate`, but not for `apply`.

- **Read the run queue:**

- Terragrunt builds a directed acyclic graph (DAG) for the multi-unit run.
- The edge `consumer -> service` means the consumer depends on the service.
- Apply runs the service first; destroy reverses the order.
- Independent units may run in parallel, but a cycle prevents a valid run order.
- Terraform/OpenTofu builds a separate resource graph **inside** each unit; related resources do not automatically create cross-unit edges.

## Stacks: discover units or generate them

- An **implicit stack** discovers existing units.
- Run `terragrunt run --all plan` from `basics/live/dev` to discover service and consumer without generating files.
- An **explicit stack** uses `terragrunt.stack.hcl` to declare what to generate, where to place it, and what values to pass.

- From `basics/explicit/terragrunt.stack.hcl`:

```hcl
unit "message" {
  source = "../catalog/units/message"
  path   = "message"
  values = {
    message = "Hello from an explicit stack"
  }
}
```

| Stack construct | What it controls |
| --- | --- |
| `unit "message"` | Instantiates a template whose entry point is `terragrunt.hcl`. Its `source` points to the Terragrunt template, **not** to the `.tf` module. The generated unit's `terraform.source` then selects the engine module. |
| `stack "environment"` | Instantiates a nested stack template whose entry point is `terragrunt.stack.hcl`. Use this to repeat a whole topology rather than just one unit. |
| `path` | Names the generated destination inside `.terragrunt-stack` by default. For the example above, the unit lands at `.terragrunt-stack/message`. If the backend address is path-derived, renaming a path can also change where the engine looks for state. |
| `values` | Passes parameters to a generated unit or nested stack via `terragrunt.values.hcl`. These are Terragrunt values, not engine inputs until the unit maps them via `inputs`. The example template reads `values.message` and sets `inputs.message`. |
| `expansion` | Generates multiple instances of the same `unit` or `stack` declaration. The Kubernetes blueprint uses `for_each` over environment names and uses `each.key` for a stable generated path. |
| `autoinclude` | Injects configuration such as dependency wiring into a generated unit. The Kubernetes environment stack adds the namespace dependency to the app this way, so the reusable app template does not have to know the layout of its siblings. |

- `terragrunt stack generate` produces configuration without deploying resources.
- `terragrunt stack run` normally generates the stack before dispatching the command.
- `terragrunt stack clean` removes generated configuration, not managed infrastructure.

## Trace the Kubernetes blueprint

1. `kubernetes/live/environments.hcl` defines the image, page text, and replica count for `dev`, `staging`, and `prod`.
2. `kubernetes/live/terragrunt.stack.hcl` uses a `stack` block to expand one catalog environment stack per key.
    - It passes that key and the matching settings as `values`.
3. The catalog environment stack declares `unit "namespace"` and `unit "app"`.
    - The namespace unit receives the environment name.
    - The app receives settings such as staging's `replicas = 2`.
4. The namespace module creates `tg-staging` and outputs its name.
    - The `autoinclude` wiring sends that name to the app as `inputs.namespace`.
    - The app module declares `var.namespace` and `var.replicas` and creates the ConfigMap, Deployment, and Service there.
5. Each generated unit inherits the backend and provider settings.
    - The result is six separate units across three namespaces in **one** local cluster, with one namespace-to-app prerequisite per environment.

- The Kubernetes README walks through the actual deployment; you do not need a cluster for Lab 02.
- The app template's `feature` and `exclude` blocks allow a namespace-only preview.
    - They change the selected plan queue, not state or access permissions.
    - Lab 07 demonstrates the preview after a full deployment.

## Inspect the architecture without applying

- From the lab bundle root, follow the hand-authored service through Terragrunt into the
  engine:

```bash
(
  cd basics/live/dev
  terragrunt --working-dir ./service info print
  terragrunt --working-dir ./service render --format json
  terragrunt --working-dir ./service plan
  find service/.terragrunt-cache \( -name backend.tf -o -name course_metadata.tf \) -print
  terragrunt find
  terragrunt dag graph
)
```

- **Check:**

- The render shows the greeting input and the service backend address.
- The plan proposes one `terraform_data` resource; no apply is needed.
- The generated files appear under `service/.terragrunt-cache`.
- The graph has an edge from consumer to service.

- Now inspect the generated unit without running the engine:

```bash
(
  cd basics/explicit
  terragrunt stack generate
  ls -a .terragrunt-stack/message
  cat .terragrunt-stack/message/terragrunt.values.hcl
)
```

- **Check:**

- Find `terragrunt.hcl` and `terragrunt.values.hcl` in the generated `message` directory.
- Find `Hello from an explicit stack` in the values file.
- Trace it from `values.message` in the catalog template to `var.message` in the module.

- **Continue learning:**

- Lab 03: shared HCL.
- Lab 04: units and dependency design.
- Lab 05: stack generation.
- Lab 07: Kubernetes mini-project.
- [Run queue documentation](https://docs.terragrunt.com/features/stacks/run-queue/): concurrency and failed prerequisites.
