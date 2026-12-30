# Guided Lab: Terragrunt - DRY Environments

## Before you start
  - Work through the lesson material - Terragrunt installed (https://grunt.io) and one small module from the course to wrap.

## Scope
  - Root terragrunt.hcl with remote_state + generate provider
  - Environment units with include + inputs
  - dependency blocks wiring outputs between units
  - run-all across a whole environment

## Exercises
1. Create the directory layout from section 03 (root, live/dev, modules).
2. Write the root `terragrunt.hcl` with a local backend and a `generate` provider block.
3. Add a `live/dev/network` unit wrapping a course module; `terragrunt init && terragrunt apply`.
4. Inspect the state key - it should include the relative path automatically.
5. Add a second unit with a `dependency` on the first and run `terragrunt run-all plan` then `run-all apply`.
6. Prove inheritance: delete the provider block from the unit and confirm it still works.

## Suggested solution

Root file:

```hcl
# terragrunt.hcl
remote_state {
  backend = "local"
  config = {
    path = "${get_terragrunt_dir()}/../${path_relative_to_include()}/terraform.tfstate"
  }
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOF
provider "aws" {
  region = "us-east-1"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  endpoint                    = "http://localhost:4566"
}
EOF
}
```

Unit file:

```hcl
# live/dev/network/terragrunt.hcl
include "root" {
  path = find_in_parent_folders()
}

terraform {
  source = "../../../modules/network"
}

inputs = {
  vpc_cidr = "10.0.0.0/16"
}
```

Second unit with dependency:

```hcl
# live/dev/app/terragrunt.hcl
include "root" { path = find_in_parent_folders() }

dependency "network" {
  config_path = "../network"
}

terraform {
  source = "../../../modules/app"
}

inputs = {
  vpc_id = dependency.network.outputs.vpc_id
}
```

Run: `cd live/dev && terragrunt run-all init && terragrunt run-all apply`.
Success = both units applied, the app unit consumed the network's output, and
removing any hand-written provider block changes nothing (it is generated).

## Goal
Finish with a two-unit environment wired by dependency and managed by one command.
