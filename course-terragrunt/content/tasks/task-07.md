# Promote and clean up an environment

## Before you start
Start at step 1 of the mini-project. Use a fresh lab copy and follow every checkpoint.

## Exercises
1. Bootstrap the dedicated cluster, review and apply all six units, and verify the HTTP page contents.
2. Update the staging message in `environments.hcl`, regenerate, and apply only staging.
3. Confirm the two other HTTP responses did not change.
4. Destroy with the API still live. Confirm all three namespaces are gone before deleting the cluster.

## Goal
Prove both that a targeted change stays in its environment and that the entire lab can be removed.
