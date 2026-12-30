# Verify a Registry version pin

## Before you start
Write the full Registry caller in Lab 08 and replace its placeholder source
with a real published release. Use the same Bash terminal and Lab 06
cluster settings. Do not apply anything for this task.

## Exercises
1. Record the `source` address and `version` from the caller.
2. Confirm `terraform init` installs that Registry version.
3. For a newer release, run `terraform init -upgrade` after changing the pin.
4. Review a fresh plan before approving any upgrade.

## Goal
Explain where module and provider versions are selected and how to upgrade without changing a previously published tag.

## Solution

### Install the exact pin in a fresh caller

```bash
PIN_ROOT=$(mktemp -d)
cp "$MODULES_WORKSPACE/registry-caller/main.tf" "$PIN_ROOT/main.tf"
cd "$PIN_ROOT"
sed -n '/^module "web" {$/,/^}$/p' main.tf
terraform init
terraform validate
```

Record the source and `version` printed by `sed`. `terraform init` should
report downloading that exact module version. The separately pinned
Kubernetes provider is selected under `required_providers`.

```bash
lab_kubectl get namespace modules-registry-task-web --ignore-not-found -o name
```

Stop if that namespace already exists. Preview the module without
touching any deployment:

```bash
terraform plan -var='namespace=modules-registry-task-web' -out=pinned.tfplan
terraform show -no-color pinned.tfplan
```

### Compare an upgrade if a second release exists

For example, if the Registry already lists `1.0.1`, replace just the
`version` line in `module "web"` in this scratch caller with:

```hcl
  version   = "1.0.1"
```

```bash
terraform init -upgrade
terraform plan -var='namespace=modules-registry-task-web' -out=upgraded.tfplan
terraform show -no-color upgraded.tfplan
```

Verify that `init` downloads the new pin and compare the two plans. If
there is no second release, skip this comparison. No resources or state
need destroying because you did not apply either plan.

```bash
cd "$MODULES_WORKSPACE"
```
