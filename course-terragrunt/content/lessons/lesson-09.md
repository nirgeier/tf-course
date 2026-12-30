## Migrate from a local lab to shared state

- These labs use local files so no credentials or cloud accounts are
  needed.
- For a team, choose a backend with access control, versioning/backups,
  and locking.
- Keep state separate by environment and by unit, and keep an explicit
  mapping from the old state addresses to the new ones.

- For example, with an existing, private S3 bucket and engine versions that support `use_lockfile`:

```hcl
remote_state {
  backend = "s3"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = {
    bucket       = "example-team-tf-state"
    region       = "us-east-1"
    key          = "${path_relative_to_include("root")}/terraform.tfstate"
    encrypt      = true
    use_lockfile = true
  }
}
```

- This is an illustration, not part of the local exercises.
- Bootstrap supported backend storage as a separate privileged operation
  with `terragrunt backend bootstrap` or manage it in a dedicated
  infrastructure project.
- Grant minimal read and write access to the correct state keys and lock
  objects; do not store AWS credentials in HCL.
- `iam_role`, `iam_assume_role_duration`, `iam_assume_role_session_name`,
  and `iam_web_identity_token` control AWS role assumption.
- Prefer short-lived OIDC credentials from your CI platform.

- Before a migration, freeze applies and back up state.
- For one unit at a time, rehearse state migration with
  `terragrunt init -migrate-state` from an initialized working directory
  that knows the old backend.
- Verify the new state and a zero-change plan.
- `-reconfigure` alone is not a state copy.
- Renaming a unit or changing a stack path can also change the generated
  state key.
- Do not accept a plan that proposes recreating everything just because
  the key changed.

## Add guardrails in the right layer

- `prevent_destroy = true` is a useful Terragrunt guard for critical
  units, not an IAM policy or a substitute for reviewing every resource
  deletion.
- Use a `feature` default for an opt-in rollout.
- Use `exclude` for deliberate run-queue exclusions, with the commands and
  the effects on dependencies made explicit.
- These controls change scheduling, not existing resources.

- Try a feature override in a disposable copy of the `service` unit.
- Add the `feature` block and replace its existing `inputs` attribute:

```hcl
feature "message" {
  default = "Hello from dev"
}

inputs = {
  message = feature.message.value
}
```

- From the service directory, run `terragrunt run --feature 'message=Hello from canary' -- plan`.
- The override changes one invocation, not the default or the deployed
  state.

- `terraform` can add arguments and hooks.
- Use narrow, deterministic hooks that fail on errors and do not mutate infrastructure
  behind the plan:

```hcl
terraform {
  extra_arguments "wait_for_lock" {
    commands  = get_terraform_commands_that_need_locking()
    arguments = ["-lock-timeout=5m"]
  }
}
```

- `before_hook`, `after_hook`, and `error_hook` take a command argument
  list.
- Check what directory a hook runs in.
- Use an [`errors` block](https://docs.terragrunt.com/reference/hcl/blocks/errors/)
  to retry a known transient failure with bounded attempts; do not
  suppress provider errors, failed applies, or unknown outputs.
- See the [runtime control guide](https://docs.terragrunt.com/features/units/runtime-control/)
  for `--feature`, exclusion actions, and retry/ignore syntax.

## Design a reviewed pipeline

- 1.
- Pin Terragrunt, the engine, providers and catalog sources.
- Store provider checksum locks in the real project.
- 2.
- Run `terragrunt hcl fmt --check`, `terragrunt hcl validate --inputs --strict` in live directories, and engine tests for the modules.
- Validate generated configurations after generation, not raw catalog templates that need
  values.
- 3.
- Preview the intended target set with `terragrunt find`.
- Use a Git filter such as `'[main...HEAD]'` on a checkout with both refs; include affected dependents
  and units that read shared files.
- Changes to modules, catalog templates and live root files are not just changes to a single
  environment directory.
- 4.
- Plan on a minimally privileged runner.
- Gate prod applies on review of a private, immutable artifact, and serialize writes per
  environment or state.
- 5.
- Apply the exact reviewed scope with the same revision, flags and inputs.
- If prerequisite state changed, replan.
- Re-run a plan after applying to confirm there is no residual change.

- For the shared-file case, run `terragrunt find --filter 'reading=**/root.hcl'`
  from `basics/live/dev` and check that both units appear.
- For file reads Terragrunt cannot infer, register the dependency with
  [`mark_as_read`](https://docs.terragrunt.com/reference/hcl/functions/mark_as_read/).
- Do not use `--non-interactive` as a substitute for CI approval.
- It answers Terragrunt prompts automatically; use it only after your own
  scope and approval gates.
