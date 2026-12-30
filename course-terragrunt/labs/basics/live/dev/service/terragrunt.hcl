# Producer unit. The named include supplies the backend and generated metadata
# output from basics/root.hcl; the unit owns its own state and module inputs.
include "root" {
  path = find_in_parent_folders("root.hcl")
}

# The lookup starts at this unit and walks upward to dev/env.hcl. Reading it as
# data exposes its locals without treating env.hcl as another runnable unit.
locals {
  environment = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals.environment
}

terraform {
  # Resolve the module from the root include rather than from the execution
  # cache. The same module is also used by the consumer and the catalog unit.
  source = "${get_parent_terragrunt_dir("root")}/modules/message"
}

# Terraform receives this string as var.message. After apply the module's
# message output becomes available to the consumer through its dependency.
inputs = {
  message = "Hello from ${local.environment}"
}
