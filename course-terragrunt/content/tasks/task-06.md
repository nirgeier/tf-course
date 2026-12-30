# Inspect the environment blueprint

## Before you start
Work in `kubernetes/live`. You do not need a running cluster for this inspection.

## Exercises
1. Read `environments.hcl` and predict the three replica counts.
2. Run `terragrunt hcl fmt --check`, generate the stacks, and find the namespace dependency for each app in `terragrunt dag graph`.
3. Run `terragrunt hcl validate --inputs --strict` and `terragrunt stack run plan` on the generated configuration. Explain why validation must happen after generation and what the mock-output warnings mean before the first apply.
4. Inspect the generated staging `terragrunt.values.hcl` and `terragrunt.autoinclude.hcl` and trace `replicas` to the Deployment's Terraform variable.

## Goal
Observe three stacks and six units, validate their inputs, and plan all resources without deploying any workload or needing a cluster.

## Solution
From `kubernetes/live`:

```bash
terragrunt hcl fmt --check
terragrunt stack generate
terragrunt find --filter 'type=unit'
terragrunt dag graph
cat .terragrunt-stack/staging/.terragrunt-stack/app/terragrunt.values.hcl
cat .terragrunt-stack/staging/.terragrunt-stack/app/terragrunt.autoinclude.hcl
terragrunt hcl validate --inputs --strict
terragrunt stack run plan
```

Expected results:
- `find` lists six units: `namespace` and `app` under `dev`, `staging`, and `prod`; `dag graph` has three edges, each from an app to its own namespace.
- Staging's generated `terragrunt.values.hcl` has `replicas = 2` and `Hello from staging`; `terragrunt.autoinclude.hcl` declares a dependency on `../namespace`.
- `hcl validate --inputs --strict` reports all variables passed in by Terragrunt are in use and all required inputs are passed in. Mock-output warnings are expected before the first apply because no namespace state exists yet; mocks are allowed only for `plan` and `validate`, never `apply`.
- `stack run plan` reports six units: 1 resource to add per namespace and 3 per app (ConfigMap, Deployment, Service), with no Kubernetes objects created.
