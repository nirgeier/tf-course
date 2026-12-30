# Trace a Terragrunt run

## Before you start
Start in the lab bundle root. Use `basics/live/dev` for the hand-authored units and `basics/explicit` for the generated unit; neither exercise requires an apply.

## Exercises
1. Read `service/terragrunt.hcl`. Trace `dev` from `env.hcl` to the module's `var.message`, and identify what the named root include supplies.
2. Compare `info print` and `render` with the generated `backend.tf` after `plan`. Identify the authored module, execution cache, and backend state path.
3. Run `dag graph`. Explain why the service runs before the consumer on apply, and why a plan-time mock cannot substitute for state during apply.
4. Generate `basics/explicit` and trace the message through the `unit` block, the generated `terragrunt.values.hcl`, and the catalog template. Compare this with the implicit stack, which did not require generation.

## Goal
Explain which component owns reusable code, which one owns deployment configuration and state, and which one composes deployments.
