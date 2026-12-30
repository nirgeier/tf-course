# Template copied by `terragrunt stack generate`. The catalog is not the live
# deployment: run the generated unit under basics/explicit/.terragrunt-stack.
include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  # Resolve the module using the named root include. A relative path based on
  # the catalog location would no longer point there after generation.
  source = "${get_parent_terragrunt_dir("root")}/modules/message"
}

# The stack writes the unit's values into terragrunt.values.hcl. This input
# translates values.message into the reusable Terraform module's var.message.
inputs = {
  message = values.message
}
