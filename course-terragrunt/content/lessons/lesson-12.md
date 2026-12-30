## What makes environments independent

- An environment (`dev`, `staging`, `prod`) is not just a different value for one string.
- It is an independent copy of your infrastructure stack with its own lifecycle, its own
  state, and its own settings.
- Two environments are isolated only when applying or destroying one can never change or
  corrupt the other.

| Concern | Shared across environments | Specific to each environment |
| --- | --- | --- |
| Module code | Same module logic (`modules/message`) | Optional version pin per environment |
| Backend config | Backend type and generation rules (`root.hcl`) | State file path or backend key (`live/dev/...` vs `live/prod/...`) |
| Inputs | Wiring and defaults (`dependency` wiring) | Values in `env.hcl` (`environment`, sizing, tags, feature flags) |
| Run scope | Run queue and dependency ordering rules | Blast radius: which folders a command discovers |
| Cloud access (real teams) | Provider configuration template | Credentials, IAM role or profile, and sometimes account and region |

- **Never share one state file across environments.** Terraform tracks resources inside a
  single state snapshot.
- If `dev` and `prod` point at the same state path or backend key, planning `dev` compares `dev`
  code against `prod` resources and tries to replace or destroy them.
- **Terraform workspaces are not environment layouts for multi-unit systems.** A workspace
  switches only the state namespace of one Terraform root module.
- A Terragrunt environment is a directory of many units, each with its own module, state,
  and outputs (`service` plus `consumer` here, dozens of units in real platforms).
- **The lab uses a local backend for zero-cost runs.** `basics/root.hcl` uses `backend = "local"`, so each unit writes a
  `terraform.tfstate` file under `basics/.state/` and uses `terraform_data` (no cloud account needed).
- In a real team you swap `local` for `s3` or another remote backend with locking while keeping
  the exact same layout.

## Choose a layout: folders or explicit stacks

- Terragrunt supports two patterns for `dev` / `staging` / `prod`.
- Both appear in your downloaded lab files.

| | Directory per environment (implicit stack) | Environment map in an explicit stack |
| --- | --- | --- |
| Where it lives in the labs | `basics/live/dev`, `basics/live/prod` | `kubernetes/live/environments.hcl` + `terragrunt.stack.hcl` |
| Topology source | Actual `terragrunt.hcl` files in each folder | One `terragrunt.stack.hcl` template expanded with `for_each` |
| Adding an environment | Create a folder with `env.hcl` and units | Add one entry to the `environments` map |
| Per-environment values | `env.hcl` locals read into `inputs` | Map values passed as `values` into catalog units |
| Environments can have different units | Yes - add or omit folders per environment | Only via `enabled` flags or separate stacks |
| Generated `.terragrunt-stack` needed | No - the live folders are already runnable | Yes - `terragrunt stack generate` writes them |
| Best when | Environments can diverge or need independent reviews per folder | Environments must stay structurally identical and differ only in values |

- **Prefer folders when teams review environment paths in pull requests.**
  A change to `live/prod/...` is visibly a prod change in `git diff`.
- **Prefer explicit stack expansion when topology must not drift.** Because
  every environment comes from one catalog stack, nobody accidentally adds a
  unit to `prod` that was never tested in `dev` or `staging`.

## Anatomy of the folder-based layout

- `basics/` is a complete, minimal environment repository:

```text
basics/
  root.hcl                            Shared backend and generated outputs
  modules/
    message/main.tf                   Terraform module (one variable: message)
  live/
    dev/
      env.hcl                         Environment settings for dev
      service/terragrunt.hcl          Producer unit (reads env.hcl)
      consumer/terragrunt.hcl         Consumer unit (depends on ../service)
```

- Three naming and placement rules make this work:

- `root.hcl` is deliberately **not** named `terragrunt.hcl`.
- Terragrunt discovery looks for `terragrunt.hcl` to find deployable units; naming shared config `root.hcl` or
  `env.hcl` keeps it out of `terragrunt find` and `run --all` discovery.
- `env.hcl` sits at the environment root (`live/dev/env.hcl`), above the
  unit folders, so sibling units in the same environment find the same file.
- Units sit at least one folder below `env.hcl` (`live/dev/service` and
  `live/dev/consumer`), so relative paths like `../service` stay inside
  their own environment.

- `basics/live/dev/env.hcl`:

```hcl
locals {
  environment = "dev"
}
```

- `basics/live/dev/service/terragrunt.hcl`:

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

- Trace how each path function resolves for `basics/live/dev/service`:

| Expression | Resolved value | Why |
| --- | --- | --- |
| `find_in_parent_folders("root.hcl")` | `/abs/.../basics/root.hcl` | Walks up from the unit folder to the nearest ancestor file with that exact name |
| `get_parent_terragrunt_dir("root")` | `/abs/.../basics` | Directory containing the included `root` file, even when Terraform runs inside `.terragrunt-cache` |
| `path_relative_to_include("root")` | `live/dev/service` | Path of the unit relative to `root.hcl`'s directory (the argument `"root"` matches `include "root"`) |

- Now look at `remote_state` inside `basics/root.hcl`:

```hcl
remote_state {
  backend = "local"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = {
    path = "${get_parent_terragrunt_dir()}/.state/${path_relative_to_include("root")}/terraform.tfstate"
  }
}
```

- Combining these expressions gives every environment and unit a distinct state file
  automatically:

| Unit | Relative path from `root.hcl` | Resulting state file under `basics/` |
| --- | --- | --- |
| `live/dev/service` | `live/dev/service` | `.state/live/dev/service/terraform.tfstate` |
| `live/dev/consumer` | `live/dev/consumer` | `.state/live/dev/consumer/terraform.tfstate` |
| `live/prod/service` | `live/prod/service` | `.state/live/prod/service/terraform.tfstate` |
| `live/prod/consumer` | `live/prod/consumer` | `.state/live/prod/consumer/terraform.tfstate` |

> **Note** Because the state path is derived from `path_relative_to_include`,
> renaming or moving an environment folder after applying changes its state
> path. A plain `plan` in the renamed folder will see empty state and propose
> creating everything again. Migrate the state deliberately before moving
> folders.

## Why env.hcl is read with read_terragrunt_config

- A common question is why the unit does not simply write:

```hcl
include "env" {
  path = find_in_parent_folders("env.hcl")
}
```

- It cannot rely on `include` to inherit those values cleanly:

- **`locals` do not merge through `include`.** Lab 03 covered this rule: locals are evaluated per
  file and are not combined by an include merge.
- If you tried `local.environment` expecting `env.hcl`'s locals to merge in, it would fail or be shadowed by the
  child's `locals` block.
- **`read_terragrunt_config` reads a file as plain data.** It evaluates the target HCL file and returns an
  object with `.locals`, `.inputs`, and other top-level attributes, without merging anything into the
  current config.
- That is why `read_terragrunt_config(...).locals.environment` is reliable and explicit.
- **`env.hcl` does not need `include` blocks of its own.** An included file cannot include another
  file, but a file read with `read_terragrunt_config` is never part of an include chain.
- Keeping `env.hcl` as pure data avoids both restrictions.

- You can also call `read_terragrunt_config(find_in_parent_folders("env.hcl"))` **inside `root.hcl`**. `find_in_parent_folders` always searches upward from the **unit's**
  directory (the `terragrunt.hcl` being run), not from the directory of `root.hcl`.
- That lets `root.hcl` build backend buckets, regions, or key prefixes from environment locals in
  one place.

> **Warning** Never call `find_in_parent_folders()` with no arguments here.
> Its default target is `terragrunt.hcl`, so from `live/dev/service` it finds
> a `terragrunt.hcl` in an ancestor folder if one exists and tries to include
> a unit as shared configuration. Always pass explicit non-unit filenames
> such as `"root.hcl"` or `"env.hcl"`.

### Merge rules when `root.hcl` also sets inputs

- `inputs` maps merge **by key** even under the default shallow merge strategy, while nested
  maps inside a single input value follow `merge_strategy`:

- Child `inputs` keys override the same keys in `root.hcl`, and parent keys not mentioned by the child
  are kept.
- With `inputs = { keep_me = "r", tag = "r" }` in `root.hcl` and `inputs = { tag = "c" }` in a unit, rendered `inputs` is `{ keep_me = "r", tag = "c" }`.
- For a nested map value such as `inputs.tags`, default `shallow` replaces the whole `tags` map if the child
  sets `tags`.
- Adding `merge_strategy = "deep"` to the `include "root"` block merges `tags` entries key by key instead (Lab 06 uses `deep` for
  this reason).
- Explicit `TF_VAR_*` environment variables, `-var` arguments, or tfvars files can still override
  Terragrunt inputs at the Terraform layer.
- Pick one source of truth per setting so overrides do not surprise you.

## Dependencies stay inside their own environment

- `basics/live/dev/consumer/terragrunt.hcl` contains:

```hcl
dependency "service" {
  config_path                             = "../service"
  mock_outputs_allowed_terraform_commands = ["plan", "validate"]
  mock_outputs = {
    message = "preview only"
  }
}

inputs = {
  message = "Received: ${dependency.service.outputs.message}"
}
```

- `config_path = "../service"` is resolved **relative to the directory
  containing this `terragrunt.hcl`**, not relative to your shell's current
  working directory.
- So `live/prod/consumer` resolves `../service` to `live/prod/service`, and `live/staging/consumer` resolves it to `live/staging/service`.
- You never edit `consumer/terragrunt.hcl` when adding an environment.
- Dependency edges cross environment boundaries **only if you write an explicit path to
  another environment** (for example `../../dev/service`).
- Avoid cross-environment dependencies unless you deliberately want `prod` to consume an
  output from a shared `network` environment.

- Mock outputs explain a behavior that confuses many first-time runs:

- To render `consumer` inputs for `plan` or `validate`, Terragrunt needs `dependency.service.outputs.message`.
- If `service` has never been applied, there is no output in its state yet.
- Because `plan` and `validate` are listed in
  `mock_outputs_allowed_terraform_commands`, Terragrunt substitutes
  `"preview only"` instead of failing.
- `apply` is **not** in that list, so apply never uses fake data.
- During `terragrunt run --all apply`, the dependency graph runs `service` first; once `service` applies, `consumer` reads its real
  output (`Hello from prod`) and converges to `Received: Hello from prod`.

## Inspect resolved configuration before applying

- Never guess what an environment resolved to.
- Terragrunt 1.2.4 can render the final merged config and check input contracts without
  running `terraform plan`.

- Run these from `basics/live`:

```bash
terragrunt find --filter 'type=unit'
terragrunt --working-dir ./dev/service render --format hcl
terragrunt --working-dir ./dev/service render --format json
(cd dev && terragrunt hcl validate --inputs --strict)
```

- `render --format hcl` prints the resolved HCL with includes merged, locals evaluated, and `inputs` computed.
- Look for `inputs.message`, `terraform.source`, and `remote_state.config.path`.
- `render --format json` prints the same structure as JSON, which is handy
  for policy checks or scripts (`jq -r '.inputs.message'`).
- `hcl validate --inputs --strict` downloads the unit's module and fails if
  `inputs` contains keys that are not declared `variable` blocks in `.tf`
  files, or if required module variables are missing.
- Neither `render` nor `hcl validate` applies infrastructure or writes state files.
- Both are safe to run before creating an environment.

## Hands-on: build dev, staging, and prod from basics

- Use a fresh copy of the lab files (the unzipped `terragrunt-labs` directory or `course-terragrunt/labs` in this
  repository).
- All paths below are relative to that lab directory.
- No cloud account, Docker daemon, or Kubernetes cluster is needed.

### Step 1 - Apply dev as your baseline

```bash
export TG_TF_PATH=terraform
cd basics/live/dev
terragrunt run --all apply
terragrunt --working-dir ./consumer output -raw message
```

- Confirm the prompt, then check the output is `Received: Hello from dev`.
- Use `export TG_TF_PATH=tofu` instead if you use OpenTofu rather than
  Terraform.

### Step 2 - Create staging and prod folders without caches

- Return to `basics/live` and copy **only `.hcl` files**, never the whole applied directory tree:

```bash
cd ..
for env in staging prod; do
  mkdir -p "$env/service" "$env/consumer"
  cp dev/service/terragrunt.hcl "$env/service/terragrunt.hcl"
  cp dev/consumer/terragrunt.hcl "$env/consumer/terragrunt.hcl"
done

cat > staging/env.hcl <<'EOF'
locals {
  environment = "staging"
}
EOF

cat > prod/env.hcl <<'EOF'
locals {
  environment = "prod"
}
EOF
```

- Why not `cp -R dev prod` after applying `dev`?

- Running Terragrunt creates a hidden `.terragrunt-cache/` directory inside
  every unit (`dev/service/.terragrunt-cache`, `dev/consumer/.terragrunt-cache`).
- Recursive `cp -R` copies those hidden caches along with your `.hcl` files.
- Copying only named `.hcl` files guarantees `staging` and `prod` start clean and run `init` fresh
  against their own directories.

### Step 3 - Discover and render all three environments

- From `basics/live`, list every unit and inspect `prod`'s resolved config:

```bash
terragrunt find --filter 'type=unit'
terragrunt --working-dir ./prod/service render --format hcl
```

- `terragrunt find` prints six units and no config-only files:

```text
dev/consumer
dev/service
prod/consumer
prod/service
staging/consumer
staging/service
```

- In the `render --format hcl` output, check both of these:

```hcl
remote_state {
  backend = "local"
  config = {
    path = "/path/to/your/terragrunt-labs/basics/.state/live/prod/service/terraform.tfstate"
  }
}
inputs = {
  message = "Hello from prod"
}
```

- Your absolute path prefix differs, but the suffix must be `basics/.state/live/prod/service/terraform.tfstate`.
- If it says `live/dev/...`, your `prod/env.hcl` is still the copied `dev` file.

### Step 4 - Plan from `basics/live` and read the run queue

- You can run one `plan` across all three environments from their common parent directory:

```bash
terragrunt run --all plan
```

- Terragrunt prints a run queue with **three disconnected trees**:
  `dev/service` -> `dev/consumer`, `staging/service` -> `staging/consumer`,
  and `prod/service` -> `prod/consumer`.
- The run summary reports 6 units with zero cross-environment edges.
- For `dev/consumer` the plan uses `dev`'s real `service` output because `dev` was already applied.
- For `staging/consumer` and `prod/consumer` the plan shows `input = "Received: preview only"` because `staging/service` and `prod/service` have not been applied yet.
- That is the mock output from Step 2 working as designed.

- To plan only one environment's subtree from `basics/live`, use a path filter:

```bash
terragrunt run --all plan --filter 'prod/**'
```

- The queue now contains only `prod/service` and `prod/consumer` (2 units).
- Filters are patterns over unit paths, whereas `cd prod` naturally scopes discovery to that
  directory.
- Both are useful; `cd` into an environment is the clearest mental model for
  single-environment changes.

### Step 5 - Apply staging and prod and verify isolation

```bash
(
  cd staging
  terragrunt run --all apply
)
(
  cd prod
  terragrunt run --all apply
)
```

- Check each environment's output and the six state files from `basics/live`:

```bash
for env in dev staging prod; do
  printf '%s: ' "$env"
  terragrunt --working-dir "./$env/consumer" output -raw message
  printf '\n'
done
find ../.state -name terraform.tfstate | sort
```

- Expected output:

```text
dev: Received: Hello from dev
staging: Received: Hello from staging
prod: Received: Hello from prod
../.state/live/dev/consumer/terraform.tfstate
../.state/live/dev/service/terraform.tfstate
../.state/live/prod/consumer/terraform.tfstate
../.state/live/prod/service/terraform.tfstate
../.state/live/staging/consumer/terraform.tfstate
../.state/live/staging/service/terraform.tfstate
```

### Step 6 - Destroy only prod and prove dev is untouched

```bash
(cd prod && terragrunt run --all destroy)
terragrunt --working-dir ./dev/consumer output -raw message
terragrunt --working-dir ./staging/consumer output -raw message
```

- Confirm `prod`'s destroy prompt.
- The run queue destroys `prod/consumer` **before** `prod/service` (reverse dependency order), so no unit
  destroys something another unit still references.
- `dev` and `staging` still print `Received: Hello from dev` and
  `Received: Hello from staging`.
- When you are done experimenting, clean up the remaining environments with
  `(cd staging && terragrunt run --all destroy)` and
  `(cd dev && terragrunt run --all destroy)`.

## Pass richer values and promote versions

- Real modules have many environment-specific inputs: instance sizes, replica counts, CIDR
  ranges, log retention, or container tags.
- Put them all in `env.hcl` as typed locals:

```hcl
locals {
  environment   = "prod"
  instance_type = "m7i.large"
  replicas      = 3
  image_tag     = "1.4.0"
  tags = {
    owner = "payments"
  }
}
```

- Then read the map once in the unit and pass each value to `inputs`:

```hcl
locals {
  env_cfg = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

inputs = {
  instance_type = local.env_cfg.instance_type
  replicas      = local.env_cfg.replicas
  image_tag     = local.env_cfg.image_tag
  tags          = local.env_cfg.tags
}
```

- Only pass keys that match `variable` names in the target module's `.tf` files.
- Run `terragrunt hcl validate --inputs --strict` in the environment folder after editing `env.hcl` or `inputs` to catch typos immediately.
- You do not have to copy values one by one into `inputs` when every key in `env.hcl` is already a
  module input - `inputs = local.env_cfg` also works, as long as `env.hcl` contains **only** module inputs (otherwise
  strict validation flags extra keys such as `module_version`).
- Keeping explicit `inputs = { ... }` makes the unit's contract obvious.

### Keep secrets and credentials out of env.hcl

- `env.hcl` is committed to Git and reviewed in pull requests.
- Never put passwords, tokens, or private keys in it.
- Read secrets from the shell environment with `get_env("...")` instead:

```hcl
inputs = {
  database_password = get_env("DB_PASSWORD")
}
```

- Inject `DB_PASSWORD` in CI from your secret manager at runtime rather
  than writing it into a `.tfvars` file on disk.

### Promote module versions one environment at a time

- Environments do not have to run the exact same module version on the same day - controlled
  promotion is one of the main reasons to use separate folders:

- Put `module_ref = "v1.2.0"` (or a Git tag) in each `env.hcl` and build
  `source` from it, for example a Git source ending in `?ref=${local.env_cfg.module_ref}`.
- In `dev`, change `module_ref` to `v1.3.0-rc1` and apply.
- Once verified, promote the same ref through `staging` and `prod` in separate pull requests,
  leaving the others untouched until reviewed.
- Local module paths like `${get_parent_terragrunt_dir("root")}/modules/...` always read the current checkout.
- Use versioned remote sources when you want real version pinning between environments.

## The explicit-stack pattern for identical environments

- The Kubernetes labs use the second pattern from the comparison table.
- You can generate and inspect it right now without starting a cluster (running `plan` or `apply`
  on it requires Lab 07's kind cluster).

- `kubernetes/live/environments.hcl` declares all environments in one map:

```hcl
locals {
  image = "nginx:1.27-alpine"

  environments = {
    dev = {
      image    = local.image
      message  = "Hello from dev"
      replicas = 1
    }
    staging = {
      image    = local.image
      message  = "Hello from staging"
      replicas = 2
    }
    prod = {
      image    = local.image
      message  = "Hello from prod"
      replicas = 3
    }
  }
}
```

- `kubernetes/live/terragrunt.stack.hcl` expands that map into stack instances:

```hcl
locals {
  environments = read_terragrunt_config("${get_terragrunt_dir()}/environments.hcl").locals.environments
}

stack "environment" {
  expansion {
    for_each = local.environments
  }

  source = "../catalog/stacks/environment"
  path   = each.key
  values = merge(each.value, { environment = each.key })
}
```

- Trace how one value (staging's `replicas = 2`) travels from the map to a Kubernetes Deployment:

- 1. `for_each = local.environments` iterates the map with `each.key` set to `staging` and `each.value` set to staging's object.
- 2. `path = each.key` gives this environment instance the stable name `staging`. `values = merge(each.value, { environment = each.key })` adds the environment
  name to its values.
- 3.
- The nested catalog stack (`catalog/stacks/environment/terragrunt.stack.hcl`) passes `values` to its units: `namespace` receives `values = { environment = values.environment }`, and `app`
  receives `image`, `message`, and `replicas`.
- 4.
- Inside a catalog unit (Lab 05's `values` mechanism), `values.replicas` arrives from `terragrunt.values.hcl`, and the unit's
  `inputs` block passes `replicas = values.replicas` to the `.tf` module.
- 5.
- Unlike relative paths in copied folders, nested stacks wire units with `autoinclude`.
- The `app` unit's `autoinclude` block declares `dependency "namespace" { config_path = unit.namespace.path ... }`, so each environment's app automatically depends
  on its own sibling namespace. `values` is the explicit-stack way to feed `inputs` without
  hardcoding values in catalog units.

### Try adding a fourth environment without a cluster

- From `kubernetes/live`, temporarily add a `sandbox` entry to `environments.hcl` just before the closing brace of `environments`:

```hcl
    sandbox = {
      image    = local.image
      message  = "Hello from sandbox"
      replicas = 1
    }
```

- Then generate and inspect:

```bash
terragrunt stack generate
terragrunt find --filter 'type=unit'
cat .terragrunt-stack/sandbox/terragrunt.values.hcl
cat .terragrunt-stack/sandbox/.terragrunt-stack/app/terragrunt.values.hcl
```

- `terragrunt find` now lists **8 generated units** (2 units per environment
  under `.terragrunt-stack/<env>/.terragrunt-stack/`). `stack generate` does
  not need a running cluster.
- `.terragrunt-stack/sandbox/terragrunt.values.hcl` contains
  `replicas = 1` and `environment = "sandbox"`.
- If Lab 07's cluster is running, you scope an explicit stack run to one
  environment using `--working-dir` on that environment's generated folder:

```bash
terragrunt --working-dir ./.terragrunt-stack/staging stack run plan
terragrunt --working-dir ./.terragrunt-stack/staging stack run apply
```

> **Warning** Removing an entry from `environments.hcl` and running
> `stack clean` or `stack generate` **never destroys infrastructure**. State
> files live in `kubernetes/.state/` outside the generated `.terragrunt-stack`
> tree. If you delete the map key first, `stack run` regenerates config from
> the current map and no longer queues the removed environment - leaving its
> real resources orphaned with state files nobody runs against.

- To retire an environment from an explicit stack safely, follow this exact order **while
  the environment still exists in `environments.hcl`**:

- 1.
- Run `terragrunt stack generate` so generated config matches state.
- 2.
- Run a scoped destroy for only that environment, for example `terragrunt --working-dir ./.terragrunt-stack/sandbox stack run destroy` (confirm the displayed
  queue names only that environment).
- 3.
- Only after destroy succeeds, remove its entry from `environments.hcl`.
- 4.
- Run `terragrunt stack clean` and `terragrunt stack generate` to remove stale generated directories.

- For restoring the lab to its original three environments without adding anything to your
  real cluster, simply revert `environments.hcl` (back to `dev`, `staging`, `prod`) and run `terragrunt stack clean && terragrunt stack generate`, since `sandbox` was
  only generated and never applied.

## Production guardrails and common mistakes

- Use this checklist when reviewing a multi-environment repository or a pull request that
  touches shared configuration:

| Mistake | What goes wrong | Prevention |
| --- | --- | --- |
| Hardcoding one bucket key or local state filename in `root.hcl` | Every environment writes the same state and overwrites or imports each other's resources | Derive `key` or `path` from `path_relative_to_include("root")` or `env` locals |
| Running from a directory that contains multiple environments with `run --all apply` by accident | One command applies `dev`, `staging`, and `prod` together | Run inside the target environment folder, or pass a reviewed `--filter` and inspect the printed run queue before confirming |
| Copying applied folders with `cp -R` | `.terragrunt-cache` (and old state if local state lived in the unit) is copied into the new environment | Copy only `.hcl` sources into fresh folders; keep state outside unit folders under `.state/` |
| Renaming `live/prod` to `live/production` after apply | `path_relative_to_include` changes the state key, so Terraform plans a full rebuild | Stop applies; migrate state keys or move local state directories first; verify `plan` shows no changes before destroying anything |
| Putting `terragrunt.hcl` in a parent folder of units as shared config | Units inherit a runnable module or discovery treats the parent as a unit | Use `root.hcl` and `env.hcl` with explicit `find_in_parent_folders("root.hcl")` |
| Sharing one cloud credential across all environments | A mistargeted command modifies the production AWS/Azure/GCP account | Per-environment credentials, IAM roles (`iam_role` or `AWS_PROFILE` via `get_env`), or separate cloud accounts per environment |
| Committing secrets to `env.hcl` | Secrets leak into Git history | Use `get_env(...)` and CI secret injection |
| Editing `.terragrunt-stack` or `.terragrunt-cache` by hand | Changes vanish on the next generate or run, and state paths may diverge | Edit catalog templates, `environments.hcl`, or `live` unit files only |
| Destroying `dev` to clean up while `mock_outputs` or cross-env dependencies exist | A consumer in another environment fails on next plan because its upstream is gone | Keep dependency paths inside one environment (or an explicit shared environment with deliberate lifecycle ordering) |

### A production-shaped root.hcl for multiple environments

- In real AWS teams, `root.hcl` still looks almost identical to the lab's version - only the
  backend changes.
- Reading `env.hcl` inside `root.hcl` lets each environment write to its own bucket, prefix, and
  region:

```hcl
locals {
  env_cfg = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

remote_state {
  backend = "s3"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = {
    bucket       = "my-org-tf-state-${local.env_cfg.environment}"
    key          = "${path_relative_to_include("root")}/terraform.tfstate"
    region       = local.env_cfg.region
    encrypt      = true
    use_lockfile = true
  }
}
```

- `use_lockfile = true` enables S3 native state locking on Terraform 1.10+ (and compatible engines); on older
  setups use `dynamodb_table` instead.
- Never disable locking to make concurrent applies faster.
- Separate buckets or accounts per environment (or at minimum per-tenant
  prefixes with IAM policies that only allow `dev` CI roles to touch `dev`
  state) add a hard permission boundary on top of directory layout.
- Terragrunt directory layout is a **convenience boundary, not a security boundary**.
- A user with prod cloud credentials can still run commands from a `dev` folder.
- Enforce real separation with cloud IAM roles and CI approval gates (Lab 09 covers gated
  pipelines).
