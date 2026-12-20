# Guided Lab: terraform import - CLI, HCL & Hands-On

## Before you start
  - Work through the lesson material - both the CLI flow and the HCL import block.
  - A running target (minikube or a sandbox AWS account) with one manually created resource.

## Scope
  - Import with the terraform import CLI command
  - Import with the declarative import block
  - Bulk imports with for_each and -generate-config-out
  - moved blocks for refactors
  - The full TerraformLabs namespace lab: import, detach, modify, re-import

## Exercises
1. Create a resource by hand outside Terraform (kubectl create ns imported-demo).
2. Write the matching resource block and import it with `terraform import <address> <id>`.
3. Run `terraform plan` and iterate on the configuration until the plan is empty.
4. Detach with `terraform state rm`, then re-import the same resource with an `import` block and apply.
5. Add a second resource to a `for_each` import block and apply.
6. Use `terraform plan -generate-config-out=generated.tf` on one more resource and review the generated block.
7. Work through section 08: create the namespace with kubectl, set the kubeapi port, import it, clean the diff, add a label by hand and re-import to see the drift.

## Goal
Finish able to import existing infrastructure both ways and explain which approach fits which situation.
