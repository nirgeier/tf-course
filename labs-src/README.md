# Terraform lab source examples

This tree contains source examples for selected Terraform lessons. The
file pairs below are exact matches of their `labs/` counterparts. Use one
copy per exercise; don't combine the two directories into a single Terraform
configuration or manage the same remote objects from two states. The
[infrastructure lab guide](../labs/infrastructure-examples.md) covers the
additional labs, prerequisites, and safety checks. Inspect these files before
running anything; some are teaching scaffolds, not standalone deployments.

## Capstone

- [main.tf](capstone/main.tf) matches
  [labs/capstone/main.tf](../labs/capstone/main.tf) and
  [labs/environments/main.tf](../labs/environments/main.tf). Trace the child
  module contracts in the order networking → security → database → app. The
  modules are missing; the commented references are checkpoints, not wired
  inputs. Complete them in an isolated copy before initializing.
- [user_data.tftpl](capstone/user_data.tftpl) matches the
  [capstone](../labs/capstone/user_data.tftpl) and
  [environments](../labs/environments/user_data.tftpl) templates. It is shell
  text rendered by `templatefile()` with `db_endpoint`, not a standalone setup
  script. Inspect the package install, clone, database substitution, and
  missing service definition. Use a dummy endpoint if inspecting a render.
  Any completed cloud deployment needs separate state and a cost/cleanup plan.

## CI/CD

[terraform.yml](cicd/terraform.yml) matches the
[workflow reference](../labs/cicd/terraform.yml). Compare the PR plan and
comment job with the separate auto-approved main-branch apply job. It isn't
active at this path and doesn't configure OIDC credentials just by requesting
token permissions. In an adapted copy, configure the working directory,
backend and permissions, keep sensitive plan text out of comments, and
require review before letting a pipeline provision resources.

## Drift

[main.tf](drift/main.tf) matches the [drift root](../labs/drift/main.tf).
Terraform 1.5+ and the `local` provider manage two files in the
working directory. In a disposable directory, compare what a normal plan and
a refresh-only plan would do after a manual file change. The
[drift test scaffold](../labs/drift/deploy.tftest.hcl) is **not** a counterpart
and references declarations from the testing lab instead.

## Testing

[main.tf](testing/main.tf) and [deploy.tftest.hcl](testing/deploy.tftest.hcl)
match the [testing module](../labs/testing/main.tf) and
[test runs](../labs/testing/deploy.tftest.hcl). On Terraform 1.6+ with the
initialized `local` provider, the plan runs check the default count and
validation, and the apply run checks the numeric output. The apply test
writes files to the working directory; use an empty, disposable copy and
verify cleanup. No cloud account is needed.

## Vault

Use one Terraform 1.11+ root at a time with Vault provider 5.x, an isolated
Vault dev server, and dummy credentials only. Check addresses, policies,
and lease metadata without displaying values in logs or saving them to files.

| Source | Matching file | Checkpoint |
| --- | --- | --- |
| [Static secrets](vault/01-static-secrets/main.tf) | [Lab copy](../labs/vault/01-static-secrets/main.tf) | Follow the ephemeral variable and write-only KV v2 fields; the output is only the path. |
| [Auth and policy](vault/02-auth-and-policy/main.tf) | [Lab copy](../labs/vault/02-auth-and-policy/main.tf) | Compare the scoped userpass token's KV data/metadata permissions with an out-of-scope path. |
| [Dynamic secrets](vault/03-dynamic-secrets/main.tf) | [Lab copy](../labs/vault/03-dynamic-secrets/main.tf) | Vault must be able to connect to a disposable PostgreSQL instance. Read the SQL grant and the default/max lease durations, and check what revocation should remove. |
