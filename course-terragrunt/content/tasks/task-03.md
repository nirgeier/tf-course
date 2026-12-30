# Inherit and inspect configuration

## Before you start
Use a fresh copy of the `basics` lab.

## Exercises
1. Change `environment` in `live/dev/env.hcl` temporarily to `sandbox`.
2. Render the service unit. Observe both its `inputs.message` and its backend path.
3. Temporarily rename `message` in the unit's inputs and run `hcl validate --inputs --strict` from `live/dev`. Explain the result.
4. Revert both experimental edits to the lab copy before continuing.

## Goal
Show that the value changed through configuration without moving the service's state or editing its module.
