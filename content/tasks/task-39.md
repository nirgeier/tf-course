# Guided Lab: terraform login and logout

## Before you start
  - Work through the lesson material - every step comes from the TerraformLabs lab.
  - A registry (or services) account with a token available.

## Scope
  - Store and remove registry credentials

## Exercises
1. Run `terraform login -services-only` and note the credentials file path it prints.
2. Paste a token and confirm the login succeeds.
3. Inspect (without printing secrets) that the credentials file exists.
4. Run `terraform logout` and verify the stored credentials are gone.

## Goal
Finish able to authenticate for private modules and clean up credentials afterwards.
