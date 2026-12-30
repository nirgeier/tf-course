# Template for the producer unit in each environment. When generated,
# it creates one namespace and exposes its name to its sibling app unit.
# Deep merge keeps the shared hook and lock settings while setting our
# unit-specific module source.
include "root" {
  path           = find_in_parent_folders("root.hcl")
  merge_strategy = "deep"
}

terraform {
  source = "${get_parent_terragrunt_dir("root")}/modules/namespace"
}

# This value comes from the parent stack's map key, via its forwarded values.
# The Terraform module validates it and adds the tg- prefix.
inputs = {
  environment = values.environment
}
