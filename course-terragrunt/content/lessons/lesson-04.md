## Design units around independent lifecycles

- In `basics/live/dev`, `service` and `consumer` each use
  `basics/modules/message` with different inputs and independent state.
- An app deployed daily and its network changed monthly are good candidates
  for separate units.
- Resources always changed together usually belong in one root module:
  splitting them adds state, pipelines, and a dependency contract to
  maintain.

## Pick a source and pin it

| Source | Example |
| --- | --- |
| Local path | `${get_parent_terragrunt_dir("root")}/modules/message` |
| Versioned Git repository | `git::https://github.com/example/infra.git//modules/app?ref=v1.2.0` |
| Terraform registry | `tfr://registry.terraform.io/terraform-aws-modules/vpc/aws?version=5.0.0` |
| OCI artifact | `oci://ghcr.io/example/infra/app?tag=1.2.0` |

- The Git and OCI URLs are illustrative.
- `//` selects a directory inside the downloaded package so relative
  references to sibling modules can still work.
- Pin Git revisions, registry versions, or OCI digests in shared
  environments.
- See [`terraform.source`](https://docs.terragrunt.com/reference/hcl/blocks/terraform/#module-sources)
  for private registry authentication, version constraints, and copy controls.

## Pass an output or only declare ordering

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

- Use `dependency` for output access and ordering.
- Use `dependencies { paths = ["../service"] }` when ordering is enough and
  no state read is needed.
- Declare the smallest output contract that a consumer requires.
- Multiple units can consume the same output.
- A unit can also depend on a [stack](https://docs.terragrunt.com/features/stacks/stack-operations/#depending-on-a-stack)
  and read outputs grouped by its generated units.

- Mocks allow a first plan to render before state exists; they are not a
  prediction of the real output.
- Never approve a saved plan that used mock values.
- Apply the prerequisite and replan the consumer.
- By default, real outputs replace mocks when state exists; use the
  documented mock merge strategies only when deliberately evolving the
  output contract.
- `skip_outputs` explicitly prevents reading real outputs and is not needed
  for this lab.

## Run both units and prove isolation

- From `basics/live/dev`, with both units initially destroyed:

```bash
terragrunt run --all plan
terragrunt run --all apply
terragrunt --working-dir ./service output -raw message
terragrunt --working-dir ./consumer output -raw message
```

- The consumer plan shows `Received: preview only`, but after apply its
  output must be `Received: Hello from dev`.
- The multi-unit command asks you to confirm the queue before starting;
  confirm only the displayed lab units.
- Terragrunt passes `-auto-approve` to the underlying multi-unit apply and
  destroy.

```bash
find ../../.state/live/dev -name terraform.tfstate
terragrunt run --all destroy
```

- Look for one state file per unit.
- The consumer must be destroyed before the service, since it still needs
  the service output during its destroy.
