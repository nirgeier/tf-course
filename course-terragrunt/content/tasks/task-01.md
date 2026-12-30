# Run your first unit

## Before you start
Install Terragrunt and one engine. Download or copy the lab files.

## Scope
Only `basics/live/dev/service`; no external provider.

## Exercises
1. Select an engine, then run `terragrunt init` and `terragrunt plan`.
2. Identify the one resource in the plan. Apply and print the `message` output.
3. Destroy it and confirm `terragrunt state list` is empty.

## Goal
Explain what Terragrunt supplied and what the engine persisted.
