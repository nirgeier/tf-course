## Preview the scope before running a command

- Work from `basics/live/dev`.
- List the units and inspect their graph:

```bash
terragrunt find --filter 'type=unit'
terragrunt list
terragrunt dag graph
```

- Filters match unit names or paths.
- A pipe inside one filter expression means intersection; multiple
  `--filter` flags form a union.
- Prefix `!` to exclude a match.
- Quote the whole expression so the shell does not expand globs,
  interpret the pipe, or process the exclamation mark.

```bash
terragrunt find --filter './* | !name=service'
terragrunt find --filter '{./consumer}...'
terragrunt run --all --filter '{./consumer}...' -- plan -no-color
```

- The first query finds `consumer`.
- The second includes `consumer` and follows its declared edge to
  `service`.
- The last command should plan `service` before `consumer`.
- Put `...` before a selector to traverse in the other direction
  (dependents).
- `run --graph` is another way to plan from a unit along its dependency
  graph instead of discovering the whole directory.

## Separate Terragrunt flags from engine flags

```bash
terragrunt run --all --parallelism 2 -- plan -lock-timeout=60s
terragrunt --log-level debug --working-dir ./service info print
terragrunt --working-dir ./service exec --in-download-dir -- cat main.tf
```

- Here `--parallelism 2` caps concurrent **units**; the engine's
  `-parallelism=2` would cap operations **inside a unit**.
- `-lock-timeout` goes to the engine.
- Terragrunt `--log-level debug` shows configuration and orchestration
  details; `TF_LOG` controls the engine.
- `exec` runs a different command with the unit context; this example just
  reads the downloaded module.

- Without a filter, check the working directory and the queue before any
  run that changes resources.
- Graph traversal can reach outside the current directory.
- `--discovery-boundary` bounds traversal when supported by the command;
  it does not prevent a selected unit from reading external state.
- Use `--fail-fast` to stop queuing more work on failure if appropriate.
- Successful units are not rolled back when another unit fails.

## Keep plans, reports, and caches separate

- On established units with real dependency outputs, `run --all --out-dir`
  saves a binary plan per unit.
- Pass the same directory to the matching apply, with the same scope,
  pinned tools, and revision.
- `--json-out-dir` produces JSON plan files for review or policy checks;
  `--report-file` records execution results.
- Treat plan and report artifacts as private.
- Do not reuse a preview artifact generated with mock outputs.

```bash
PLANS="$(mktemp -d)"
terragrunt run --all --out-dir "$PLANS" --json-out-dir "$PLANS/json" \
  --report-file "$PLANS/report.json" --report-format json -- plan
```

- Terragrunt's provider cache server (`--provider-cache`) can save
  repeated downloads across concurrent units.
- With modern OpenTofu, check its automatic provider cache before
  enabling the server.
- Avoid sharing an unmanaged `TF_PLUGIN_CACHE_DIR` across parallel
  Terraform inits.
- The [CAS and provider caching reference](https://docs.terragrunt.com/features/caching/)
  explains the difference between source deduplication and provider caching.
