## Read a Terragrunt file

- `include "root" { ... }` is a block with a label, and `inputs = { ... }` is
  an attribute that sets a map.
- Both use HCL, but Terragrunt reads these constructs from `terragrunt.hcl`;
  a Terraform `resource` or `module` block belongs in `.tf`.
- Inside a unit, `terraform { source = ... }` is Terragrunt's description of
  what to run, not the engine's `terraform { required_providers { ... } }`.

| Construct | Where it helps |
| --- | --- |
| `include` | Inherit a shared `root.hcl`; use a named include and explicit search target |
| `locals` | Set or calculate values inside one file; reference them as `local.name` |
| `terraform` | Select module source and configure extra CLI arguments or hooks |
| `generate` | Write a `.tf` file into the engine working directory |
| `remote_state` | Configure an engine backend once for multiple units |
| `inputs` | Set values matching `.tf` variables |
| `dependency`, `dependencies` | Use another unit's outputs or just order its run |

## Inheritance and lookup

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

- Using the name `root.hcl` avoids discovering shared configuration as a
  deployable `terragrunt.hcl`.
- `find_in_parent_folders` searches ancestors.
- `read_terragrunt_config` reads a file as data, not as an include to merge.

- With the default `shallow` strategy, a child setting with the same key
  replaces the inherited value rather than recursively merging it.
- `deep` can merge maps and append lists; some blocks, such as
  `remote_state` and same-name `generate`, still replace.
- `no_merge` with `expose = true` lets you read values such as
  `include.root.locals.region` without inheriting settings.
- Locals do not merge, and an included file cannot itself include another
  file.
- Keep dependency paths computable without outputs: discovery happens
  before apply.

## Generate backend and provider settings

- This is the backend configuration shared by the basics units:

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

- `get_parent_terragrunt_dir()` anchors the state directory next to
  `root.hcl`; in an included file, `get_terragrunt_dir()` would point to the
  unit instead.
- `path_relative_to_include("root")` makes the address unique to the unit.
- Despite the block name, the example uses a local backend.
- With `generate` Terragrunt writes the engine backend block; without
  generation the engine module needs a matching backend declaration.
- The same lab's standalone `generate "metadata"` block writes a second
  `.tf` file containing an output.
- `overwrite_terragrunt` replaces only files Terragrunt generated and
  protects hand-authored files.

## Input types and overrides

- By default Terragrunt encodes `inputs` and passes them as `TF_VAR_`
  environment variables.
- Declare `type` in the module so collections and objects are read
  correctly.
- Explicit `TF_VAR_*` already in the environment can override Terragrunt's
  inputs; engine variable files and explicit `-var` arguments can take
  precedence too.
- Avoid setting the same value in several places.

- From `basics/live/dev`, check the rendered config and module contract:

```bash
terragrunt --working-dir ./service render --format json
terragrunt hcl validate --inputs --strict
```

- Before the service exists, validating the consumer can print a warning
  about using mock outputs; that is expected.
- `terragrunt_version_constraint`, `terraform_version_constraint`, and
  `terraform_binary` constrain or select tools.
- `prevent_destroy`, `download_dir`, and the AWS IAM attributes are covered
  in the advanced labs and the [attribute reference](https://docs.terragrunt.com/reference/hcl/attributes/).
