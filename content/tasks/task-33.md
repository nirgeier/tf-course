# Guided Lab: terraform version

## Before you start
  - Work through the lesson material - every step comes from the TerraformLabs lab.
  - Use any directory with Terraform installed; no cloud account required.

## Scope
  - Print the version in plain and JSON form
  - Enforce a required_version constraint

## Exercises
1. Run `terraform version` and note the version and platform line.
2. Run `terraform version -json` and extract only the version with `jq -r .terraform_version`.
3. Add `required_version = ">= 99.0"` to a `terraform` block and run `terraform init` - observe the refusal.
4. Lower the constraint to a range that matches your install and confirm `init` succeeds again.

## Goal
Finish able to check the Terraform version in scripts and enforce it with a constraint.
