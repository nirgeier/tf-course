# Build isolated dev, staging, and prod

## Before you start
Use a fresh copy of the `terragrunt-labs` download and Terragrunt 1.2.4 with Terraform 1.5+ or OpenTofu 1.6+. Paths are relative to the lab directory. Set `export TG_TF_PATH=terraform` (or `tofu`) first.

## Exercises
1. Apply `dev` from `basics/live/dev` and record the `consumer` output and its state file path.
2. Create `staging` and `prod` under `basics/live` with `service` and `consumer` unit folders and their own `env.hcl` files. Do not copy `.terragrunt-cache`.
3. Give each new `env.hcl` an extra local such as `suffix = "from staging"` (and `"from prod"`), pass it into `service` `inputs.message` as `"Hello from ${local.environment} - ${suffix}"` (loading it via `read_terragrunt_config`), and render `prod/service` to confirm the input before applying.
4. From `basics/live`, run `terragrunt run --all plan` and a scoped `terragrunt run --all plan --filter 'prod/**'`. Explain why unapplied consumers plan with a mock message and which units each run queues.
5. Apply all three environments, confirm all three `consumer` outputs and all six state files, then destroy only `prod` and prove `dev` and `staging` still return their original outputs.
6. Restore your experimental `service/terragrunt.hcl` edits (or discard the lab copy) and destroy `staging` and `dev` cleanly.

## Goal
Prove that folder-per-environment layouts isolate state, inputs, dependencies, and blast radius while sharing `root.hcl` and module code - and that changing `env.hcl` or paths has predictable consequences you can verify before applying.

## Solution
Create environments cleanly from `basics/live`:

```bash
for env in staging prod; do
  mkdir -p "$env/service" "$env/consumer"
  cp dev/service/terragrunt.hcl "$env/service/"
  cp dev/consumer/terragrunt.hcl "$env/consumer/"
done
printf 'locals {\n  environment = "staging"\n  suffix      = "from staging"\n}\n' > staging/env.hcl
printf 'locals {\n  environment = "prod"\n  suffix      = "from prod"\n}\n' > prod/env.hcl
```

In `staging/service/terragrunt.hcl` and `prod/service/terragrunt.hcl`, replace the `locals` and `inputs` blocks with:

```hcl
locals {
  env_cfg     = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
  environment = local.env_cfg.environment
  suffix      = local.env_cfg.suffix
}

inputs = {
  message = "Hello from ${local.environment} - ${local.suffix}"
}
```

Key results to expect:
- Rendered `prod/service` `inputs.message` equals `Hello from prod - from prod`, and `remote_state.config.path` ends in `basics/.state/live/prod/service/terraform.tfstate`.
- Before applying `staging` and `prod`, `run --all plan` from `basics/live` queues 6 units; unapplied `staging/consumer` and `prod/consumer` show `Received: preview only` from `mock_outputs`. The `--filter 'prod/**'` run queues only `prod/service` and `prod/consumer`.
- After applying all three, the `dev` consumer prints `Received: Hello from dev` (its unit file was not changed), `staging` prints `Received: Hello from staging - from staging`, and `prod` prints `Received: Hello from prod - from prod`.
- Six state files live under `basics/.state/live/{dev,staging,prod}/{service,consumer}/terraform.tfstate`. Destroying `prod` removes only prod resources; `dev` and `staging` outputs are unchanged.
