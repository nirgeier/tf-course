# Guided Lab: terraform force-unlock

## Before you start
  - Work through the lesson material - every step comes from the TerraformLabs lab.
  - A remote backend with locking (S3 + DynamoDB or equivalent).

## Scope
  - Recover from a stale state lock

## Exercises
1. Start `terraform apply` with the remote backend and interrupt it mid-run (Ctrl-C).
2. Reproduce the "Error acquiring the state lock" message with a second `terraform plan`.
3. Copy the lock ID from the error and run `terraform force-unlock <ID>`.
4. Run `terraform plan` again and confirm the state is healthy.

## Goal
Finish able to recover a locked state safely.
