# Consumer unit. It shares the producer's backend rules and module source,
# not its state. The .state path for this unit ends in dev/consumer.
include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "${get_parent_terragrunt_dir("root")}/modules/message"
}

# Resolve the producer relative to this unit. The graph runs service before
# consumer on apply, then reverses that order on a multi-unit destroy.
dependency "service" {
  config_path                             = "../service"
  mock_outputs_allowed_terraform_commands = ["plan", "validate"]
  mock_outputs = {
    # A first plan can run before the producer has applied. This placeholder
    # only makes preview/validation possible; apply needs the real output.
    message = "preview only"
  }
}

# Terragrunt reads the producer's applied message from its state, then passes
# a new value to this unit's module. Planning the producer alone does not
# update the output that the consumer reads.
inputs = {
  message = "Received: ${dependency.service.outputs.message}"
}
