# Guided Lab: terraform show

## Before you start
  - Work through the lesson material - every step comes from the TerraformLabs lab.
  - A configured backend (local state is fine) is required.

## Scope
  - Inspect state and saved plans

## Exercises
1. Run `terraform show` and identify every managed resource and its attributes.
2. Run `terraform plan -out=tfplan`, then `terraform show tfplan` and compare with the state view.
3. Run `terraform show -json | jq -r '.resources[].type'` and list the resource types.
4. Apply the saved plan with `terraform apply tfplan`.

## Goal
Finish comfortable reading state and plans with show in both human and JSON form.
