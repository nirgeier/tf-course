# Diagnose a missing dependency

## Before you start
Use a fresh `basics/live/dev` copy with no applied units.

## Exercises
1. In the lab copy, remove `mock_outputs` from the consumer dependency and plan the queue. Read the unit and output in the failure.
2. Run `terragrunt --working-dir ./service output` to verify your diagnosis.
3. Restore the mock block from the original lab and replan.
4. Explain why broadening mock permission to `apply` is not the fix.

## Goal
Distinguish a missing producer output from path, cache, and backend errors without deleting state.
