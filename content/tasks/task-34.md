# Guided Lab: terraform fmt

## Before you start
  - Work through the lesson material - every step comes from the TerraformLabs lab.
  - Use the lab directory with any `.tf` files.

## Scope
  - Format files in place
  - Check formatting in CI mode

## Exercises
1. Deliberately mangle indentation and spacing in a `.tf` file.
2. Run `terraform fmt -check -diff` and read the proposed fix.
3. Run `terraform fmt` and confirm the file is canonical.
4. Run `terraform fmt -check -recursive` and note the exit code.

## Goal
Finish with every `.tf` file passing `terraform fmt -check`.
