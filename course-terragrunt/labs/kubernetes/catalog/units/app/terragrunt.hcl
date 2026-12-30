# Template for the generated web workload unit, not a standalone deployment.
# The root sets the backend, provider and hook; the environment stack adds
# the namespace dependency and injects its output separately.
# Deep merge preserves the root terraform settings while adding the
# unit-specific module source below.
include "root" {
  path           = find_in_parent_folders("root.hcl")
  merge_strategy = "deep"
}

terraform {
  source = "${get_parent_terragrunt_dir("root")}/modules/app"
}

# Optional preview switch, off unless the caller overrides it. When enabled
# the plan queue skips the app; the rule does not exclude apply or destroy
# and is not a permissions or environment-isolation mechanism.
feature "namespaces_only_plan" {
  default = false
}

exclude {
  if      = feature.namespaces_only_plan.value
  actions = ["plan"]
}

# Image, message and replica settings originate in live/environments.hcl
# and are forwarded by the environment stack. The namespace input comes
# separately from that stack's generated autoinclude.
inputs = {
  image    = values.image
  message  = values.message
  replicas = values.replicas
}
