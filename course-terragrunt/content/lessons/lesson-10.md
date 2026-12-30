## Diagnose the symptom before changing anything

| Symptom | Inspect first |
| --- | --- |
| Unit not in the queue | Run `terragrunt find` and check the working directory, filters, and whether the stack has been generated |
| Dependency has no outputs | Run `terragrunt output` in the producer, confirm the backend key and output name, and decide whether the command is allowed to use a mock |
| Terraform cannot find a file | Check `terragrunt info print`; module code may run from `.terragrunt-cache`, not the unit directory |
| Stack uses an old value | Rerun `stack generate` from the parent that supplies the value; inspect the generated values file, not just the template |
| Plan suddenly recreates everything | Stop and inspect backend identity, credentials and the path relative to the include before applying |
| Kubernetes provider cannot connect | Check `kubectl` with the lab's kubeconfig and context; do not point the lab at a different cluster to make an error disappear |
| One environment failed in a batch | List successful and failed units in the run summary, fix the cause, then plan the intended scope again |

## Use the appropriate path and cache options

- `get_terragrunt_dir()` identifies the unit or stack, and returns the
  unit's directory inside an include.
- Use `get_parent_terragrunt_dir()` for the directory containing that
  shared include.
- `get_working_dir()` identifies the engine execution directory.
- `get_repo_root()` requires a Git checkout; the lab ZIP works without
  one.
- `path_relative_to_include()` is useful for state keys.
- `get_env()` supplies explicitly documented overrides.
- Avoid reading mutable external data or secrets in `locals`.
- `--source`, `--source-map`, and `--source-update` help test or refresh
  sources.
- Do not ship a developer's local override to CI.
- Use `download_dir` or `--download-dir` to relocate the working cache if
  needed.
- Before clearing a cache, verify the state and lock files you need are
  elsewhere.
- Do not confuse `.terragrunt-stack`, `.terragrunt-cache`, and `.state`.

## Features to explore next

| Feature | What it does |
| --- | --- |
| [`catalog`](https://docs.terragrunt.com/reference/hcl/blocks/catalog/) and `scaffold` | Discover modules and start unit configurations from approved sources; review generated code before running it |
| [`feature`, `exclude`, `errors`](https://docs.terragrunt.com/features/units/runtime-control/) | Override a rollout option, omit a unit from selected actions, or handle specific errors |
| [`sops_decrypt_file`](https://docs.terragrunt.com/reference/hcl/functions/sops_decrypt_file/) | Read encrypted configuration with authorized keys; decrypted values can still appear in plans or state |
| [`expansion` and `autoinclude`](https://docs.terragrunt.com/reference/hcl/blocks/) | Generate repeated components and declare cross-unit wiring at the stack layer |
| [`values` and `variables` blocks](https://docs.terragrunt.com/reference/experiments/active/) | Declare a typed stack or unit values contract, or choose how engine inputs are written; check their experiment status before enabling |
| [`outputs` and `engine` blocks](https://docs.terragrunt.com/reference/hcl/blocks/) | Declare producer-side mocks or select an IaC engine plugin; these are opt-in experiments on the course version |

- Lab 11 has runnable recipes for catalog scaffolding, order-only
  dependencies, and the values, variables, and outputs experiments.
- Use the mini-project for the stable lifecycle from generation to
  destroy.

- For the complete, version-sensitive option lists, use the [CLI reference](https://docs.terragrunt.com/reference/cli/), the [block](https://docs.terragrunt.com/reference/hcl/blocks/), [attribute](https://docs.terragrunt.com/reference/hcl/attributes/), and [function](https://docs.terragrunt.com/reference/hcl/functions/)
  references, and `terragrunt <command> --help` on your installed version.

## Translate older examples

| Older spelling or pattern | Use in this course |
| --- | --- |
| `terragrunt run-all plan` | `terragrunt run --all plan` |
| `terragrunt hclfmt` | `terragrunt hcl fmt` |
| `terragrunt render-json` | `terragrunt render --format json` |
| `terragrunt graph-dependencies` | `terragrunt dag graph` |
| `--terragrunt-non-interactive` | `--non-interactive` on approved, non-interactive runs |
| Shared `terragrunt.hcl` in the live root | `root.hcl` with a named `include` |

- Review the [CLI migration guide](https://docs.terragrunt.com/migrate/cli-redesign/)
  and run `terragrunt info strict` before upgrading a shared pipeline.
- Test a low-risk unit first and compare its plan and backend address.
