# Guided Lab: terraform output

## Before you start
  - Work through the lesson material - every step comes from the TerraformLabs lab.
  - A configuration with at least one resource to output.

## Scope
  - Declare and read outputs

## Exercises
1. Add two `output` blocks (one plain, one `sensitive = true`) to the lab configuration.
2. Run `terraform apply`, then `terraform output` and inspect both.
3. Read all outputs with `terraform output -json | jq -r 'keys[]'`.
4. Print a single value with `terraform output -raw`.

## Goal
Finish with working outputs consumable by scripts via `-json` and `-raw`.
