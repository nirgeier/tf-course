# Guided Lab: terraform state mv, rm & replace

## Before you start
  - Work through the lesson material - a state file (local or remote) is required.

## Scope
  - Rename addresses with state mv and moved blocks
  - Detach resources with state rm
  - Re-point providers with state replace-provider

## Exercises
1. Run `terraform state list` and pick one resource.
2. Rename it with `terraform state mv` (updating the .tf accordingly) and confirm the next plan is clean.
3. Do the same rename declaratively with a `moved` block and compare the two workflows.
4. Detach the resource with `terraform state rm` and verify Terraform stops managing it.
5. Pull a state backup with `terraform state pull` before the next experiment.

## Goal
Finish comfortable moving resources between addresses without destroy/create churn.
