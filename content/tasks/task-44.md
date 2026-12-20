# Guided Lab: terraform apply flags

## Before you start
  - Work through the lesson material - an applied configuration is required.
  - Work only in a sandbox - -target and -replace mutate real infrastructure.

## Scope
  - Apply reviewed plans vs -auto-approve
  - Emergency subsets with -target
  - Surgical recreation with -replace

## Exercises
1. Apply with `-auto-approve` and note the missing confirmation prompt.
2. Run `terraform plan -out=tfplan`, review it, then `terraform apply tfplan`.
3. Change one resource block by hand and repair it with `terraform apply -replace=<address>`.
4. Use `terraform apply -target=<address>` on a two-resource config and observe the partial apply.

## Goal
Finish knowing when each apply flag is appropriate - and when it is a red flag.
