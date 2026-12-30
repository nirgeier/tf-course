# Wire two units together

## Before you start
Work from `basics/live/dev` with neither unit deployed.

## Exercises
1. Run `run --all plan` and find the mock message.
2. Apply the queue and read `consumer`'s actual output.
3. Locate the two backend state files, then destroy using the queue.

## Suggested solution
The preview is `Received: preview only`; the applied output is
`Received: Hello from dev`. The dependency edge orders the producer first
on apply and the consumer first on destroy.

## Goal
Demonstrate a working output contract across two independently tracked units.
