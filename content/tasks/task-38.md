# Guided Lab: terraform providers

## Before you start
  - Work through the lesson material - every step comes from the TerraformLabs lab.
  - An initialized working directory.

## Scope
  - Inspect provider requirements and schemas

## Exercises
1. Run `terraform providers` and note the requirement tree.
2. Add a second provider (for example `random`) and run `terraform providers` again.
3. Run `terraform providers schema -json` and pipe through `jq -r 'keys[]'`.
4. Run `terraform providers lock` and inspect the `.terraform.lock.hcl` entries.

## Goal
Finish able to audit which providers a configuration needs and why.
