## Choose implicit or explicit

- An **implicit stack** is a directory tree of existing `terragrunt.hcl`
  units.
- `basics/live/dev` is one: start `terragrunt run --all plan` there and
  nothing needs to be generated first.

- An **explicit stack** has `terragrunt.stack.hcl` and declares what to
  fetch and generate.
- Choose this when several environments share a topology rather than
  only sharing a module.
- A directory is not both a unit and an explicit stack.

## Generate your first unit

- `basics/explicit/terragrunt.stack.hcl` contains:

```hcl
unit "message" {
  source = "../catalog/units/message"
  path   = "message"
  values = {
    message = "Hello from an explicit stack"
  }
}
```

- `unit` points at a catalog directory containing `terragrunt.hcl`; `stack`
  points at a directory containing `terragrunt.stack.hcl`.
- The destination `path` is relative to `.terragrunt-stack` by default.
- Terragrunt writes the values to `terragrunt.values.hcl` next to the
  generated config, where the catalog template reads `values.message` and
  assigns it to `inputs.message`.
- That input then reaches the module's `var.message`.

- From the lab directory:

```bash
cd basics/explicit
terragrunt stack generate
ls -a .terragrunt-stack/message
terragrunt stack run plan
terragrunt stack run apply
terragrunt stack output --format raw message.message
```

- Check for `Hello from an explicit stack`.
- `stack run` generates the stack before running unless you use
  `--no-stack-generate`.
- `stack output` combines the unit outputs by their stack labels.

## Compose stacks

- The Kubernetes example instantiates the same environment blueprint three
  times with `stack` blocks.
- Each nested stack contains two `unit` blocks.
- The app unit's `autoinclude` adds a namespace dependency using
  `unit.namespace.path`; this lets the stack define the wiring without
  baking the topology into the catalog's app template.
- The generated `terragrunt.autoinclude.hcl` is merged into the app unit
  when parsed.

- [`expansion`](https://docs.terragrunt.com/reference/hcl/blocks/expansion/) uses `for_each` for stable instance keys or `count` for interchangeable instances.
- After destroying and cleaning the single-unit stack, try replacing its block in your lab
  copy with this declaration:

```hcl
unit "message" {
  expansion {
    for_each = toset(["blue", "green"])
  }

  source = "../catalog/units/message"
  path   = "message/${each.key}"
  values = {
    message = "Hello from ${each.key}"
  }
}
```

- Run the same generate, plan, and apply steps.
- The expansion creates two distinct paths;
  `terragrunt stack output --format raw 'message["blue"].message'` selects
  one instance.
- Destroy and clean the expanded stack before restoring the original
  declaration.

- `enabled` skips a component at generation; it does not decommission
  resources.
- Stack-level `include` composes `unit` and `stack` declarations from
  another file, unlike unit includes that merge settings.

> **Warning** Follow these rules when working with generated configurations:
> - Do not hand-edit generated configurations.
> - Removing a block, renaming its path, or using `no_dot_terragrunt_stack` can
>   change where Terragrunt looks for that unit and its state.
> - Destroy or migrate deliberately first.
> - Relative sources in copied catalog stacks resolve from their new location;
>   locate a stable root or use a pinned remote source.

## Destroy before cleaning generated files

```bash
terragrunt stack run destroy
terragrunt stack clean
```

- Confirm the displayed queue.
- `stack clean` removes generated configuration, not infrastructure.
- The lab's separate backend files are outside the generated directories.
- The [stack reference](https://docs.terragrunt.com/reference/hcl/stacks/)
  covers component paths, values, and advanced generation options.
