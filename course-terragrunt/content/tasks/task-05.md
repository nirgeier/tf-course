# Generate and run a stack

## Before you start
Work from `basics/explicit`.

## Exercises
1. Generate the stack and locate `terragrunt.values.hcl`.
2. Change the message in the stack declaration, regenerate, then plan and apply.
3. Read `message.message` with `stack output --format raw`.
4. Destroy the unit, run `stack clean`, then restore the example declaration.

## Goal
Explain the path from stack values to `inputs`, then to the module variable.
