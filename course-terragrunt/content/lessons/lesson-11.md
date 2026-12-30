## Set up a disposable workspace

- Start at the root of a freshly extracted lab download.
- You only need Terragrunt 1.2.4 and your engine.
- The recipes are independent of the Kubernetes mini-project and do not
  require an apply or cloud credentials.

```bash
export TG_TF_PATH=terraform
LAB_FILES="$PWD"
RECIPES="$(mktemp -d)"
cp -R "$LAB_FILES/basics" "$RECIPES/order-only"
cp -R "$LAB_FILES/basics" "$RECIPES/contracts"
mkdir "$RECIPES/scaffold"
```

- Set `TG_TF_PATH=tofu` instead if using OpenTofu.
- Work only in the scratch paths shown below.
- Enable experiments one command at a time; do not enable every
  experiment to make a config pass.

## Scaffold a unit from the module catalog

- An organization can publish a catalog of reviewed modules.
- In a `root.hcl`, the configuration might look like this:

```hcl
catalog {
  urls     = ["github.com/example/infrastructure-modules"]
  no_shell = true
  no_hooks = true
}
```

- The repository above is illustrative.
- `terragrunt catalog --root-file-name root.hcl` discovers the configured
  catalog from a unit directory; `--format=jsonl` lists entries for
  automation.
- `default_template` selects a fallback Boilerplate template.

- To scaffold a real unit without a remote catalog, use the included local module:

```bash
cd "$RECIPES/scaffold"
terragrunt scaffold "$LAB_FILES/basics/modules/message" \
  --no-include-root --no-shell --no-hooks
```

- Inspect the generated `terragrunt.hcl`.
- Local paths can produce a URL metadata warning; continue only if the
  file was created and `source` points to your supplied module.
- Set `message = "Hello from scaffold"` in its `inputs`, then run
  `terragrunt plan`.
- Expect one `terraform_data` resource with this message as its input.
- The catalog generates a starting file; it does not apply anything or
  make an untrusted template safe.

## Compare order-only dependencies and error controls

- In `$RECIPES/order-only/live/dev/consumer/terragrunt.hcl`, replace the `dependency "service"` block and `inputs` attribute with:

```hcl
dependencies {
  paths = ["../service"]
}

inputs = {
  message = "I need the service first, not its outputs"
}
```

- From `$RECIPES/order-only/live/dev`, run `terragrunt dag graph`, then
  `terragrunt run --all plan`.
- The graph still contains `consumer -> service`, but the consumer no
  longer reads or mocks its state.
- Use this when there is an ordering constraint but no data contract.

- Here is a bounded retry recipe for an actual transient network condition:

```hcl
errors {
  retry "registry_network" {
    retryable_errors   = ["connection reset by peer", "TLS handshake timeout"]
    max_attempts       = 3
    sleep_interval_sec = 5
  }
}
```

- Add this block to the scratch consumer file, then re-run the plan to
  validate the configuration; the provider-free lab should not trigger a
  network error.
- `--no-auto-retry` disables retries for a diagnostic run.
- The separate `ignore` mechanism marks matched failures as handled and
  can emit `error-signals.json`.
- Use it only for a reviewed, narrowly scoped condition that is genuinely
  safe to ignore, never failed deploys or drift.

## Validate stack values before the engine runs

- In `$RECIPES/contracts/catalog/units/message/terragrunt.hcl`, add:

```hcl
values {
  value "message" {
    type = string
  }
}
```

- Then generate the stack:

```bash
cd "$RECIPES/contracts/explicit"
terragrunt --experiment values-block stack generate
```

- This generates `message/terragrunt.values.hcl` under
  `.terragrunt-stack`.
- Now deliberately mistype `message` as `msg` in the stack's `values`
  attribute and re-run the command.
- It must reject the undeclared key before Terraform runs.
- Restore the original spelling, regenerate successfully, then run
  `terragrunt stack clean`.
- The `values` attribute used by the Kubernetes project does not require
  this experimental block.

## Write variables to a file instead of the environment

- In `$RECIPES/scaffold/terragrunt.hcl`, replace `inputs` with:

```hcl
variables {
  kind = "json"
  inputs = {
    message = "Hello from JSON inputs"
  }
}
```

```bash
cd "$RECIPES/scaffold"
terragrunt --experiment variables-block plan
find .terragrunt-cache -name terragrunt.auto.tfvars.json
```

- Expect the new input in the plan and a JSON file inside the cache.
- `env` uses `TF_VAR_`; `tfvar` writes HCL instead of JSON.
- File-based inputs can help with large values, but they persist on disk
  in plain text.
- Do not store secrets in this exercise.

## Declare preview outputs in the producer

- In `$RECIPES/contracts/live/dev/service/terragrunt.hcl`, add:

```hcl
outputs {
  mock_strategy {
    allowed_commands = ["plan", "validate"]
  }

  output "message" {
    mock_value = "producer preview"
  }
}
```

- In the consumer in that same `live/dev` tree, keep `config_path` in `dependency "service"` and remove `mock_outputs` and `mock_outputs_allowed_terraform_commands`.
- Run:

```bash
cd "$RECIPES/contracts/live/dev"
terragrunt --experiment outputs-block run --all plan
```

- The consumer plans `Received: producer preview`.
- Mock values still do not replace state for apply.
- If you later apply this experiment in a separate exercise, real outputs
  take precedence and Terragrunt checks that the producer actually
  exposes the declared output.

## Know when you need a different environment

- The [`engine` block](https://docs.terragrunt.com/reference/hcl/blocks/engine/)
  is different from `terraform_binary`: it points at an IaC engine plugin
  and requires the `iac-engine` experiment.
- Review the plugin source and pin a release before trying it in an
  isolated workspace.
- The project uses no plugin.
- Likewise, tests of AWS roles, S3 locking, or
  [`sops_decrypt_file`](https://docs.terragrunt.com/reference/hcl/functions/sops_decrypt_file/)
  need an account, configured backend, or authorized decryption key.
- The course covers those options without making them prerequisites for
  the local project.
- When you finish these plan-only exercises, you can remove the scratch
  directory that you created; there are no deployed resources.
