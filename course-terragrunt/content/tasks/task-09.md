# Design a reviewed pipeline

## Scope
This is a design exercise, not a cloud deployment.

## Exercises
1. Draw a state-key and role mapping for `dev/app`, `staging/app`, and `prod/app`.
2. Decide what to plan when either `prod/app/terragrunt.hcl` or the root include changes.
3. Explain how you would prevent two jobs writing the same state and stop an unreviewed production apply.

## Goal
Produce a target-selection, locking, approval, and migration plan before choosing CI syntax.
