# Guided Lab: terraform taint & untaint

## Before you start
  - Work through the lesson material - every step comes from the TerraformLabs lab.
  - Lab files: <https://github.com/nirgeier/TerraformLabs/blob/main/Labs/01.CLI/01.13-taint>
  - Use an isolated lab environment (minikube or a sandbox account) before touching real systems.

## Scope
  - Mark a resource for replacement (legacy taint)
  - The modern way: apply -replace
  - What happens during a replacement
  - Verify and clean up

## Exercises
1. Work through "Mark a resource for replacement (legacy taint)" from the lesson and run it in your lab environment.
2. Work through "The modern way: apply -replace" from the lesson and run it in your lab environment.
3. Work through "What happens during a replacement" from the lesson and run it in your lab environment.
4. Work through "Verify and clean up" from the lesson and run it in your lab environment.
5. Change one parameter in each step and predict the outcome before running it.
6. Clean up: run `terraform destroy` and remove every generated file and workspace you created.

## Goal
Finish with every documented step of the lab working in your environment.
