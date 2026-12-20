# Guided Lab: terraform plan -destroy & -refresh-only

## Before you start
  - Work through the lesson material - an applied configuration is required.

## Scope
  - Preview a full teardown safely
  - Reconcile state with reality without config changes

## Exercises
1. Run `terraform plan -destroy` and count how many resources it would remove.
2. Delete one resource by hand outside Terraform.
3. Run `terraform plan -refresh-only` and observe the state update with no config diff.
4. Run a normal `terraform plan` and confirm it now proposes recreating the deleted resource.
5. Repair with `terraform apply` (normal flow).

## Goal
Finish able to preview teardowns and detect drift before it surprises you.
