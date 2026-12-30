# Template instantiated under .terragrunt-stack/dev, staging and prod. In
# each copy, `values` refers to the environment passed by the outer stack.
locals {
  # Locate the authored catalog via the lab root, so this still works after
  # generation copies the stack away from its original catalog directory.
  catalog = "${dirname(find_in_parent_folders("root.hcl"))}/catalog"
}

# Both unit paths are relative to this environment's generated stack.
# Only the namespace unit needs the environment name as its own input.
unit "namespace" {
  source = "${local.catalog}/units/namespace"
  path   = "namespace"
  values = {
    environment = values.environment
  }
}

unit "app" {
  source = "${local.catalog}/units/app"
  path   = "app"
  values = {
    # Forward app settings from the outer stack. The actual namespace name
    # is wired separately as a dependency output, not duplicated in values.
    image    = values.image
    message  = values.message
    replicas = values.replicas
  }

  # Terragrunt generates terragrunt.autoinclude.hcl beside the app config.
  # Keeping this wiring in the stack lets the app template remain reusable.
  autoinclude {
    dependency "namespace" {
      # Use the generated sibling's path. The graph orders namespace before
      # app on apply and app before namespace on destroy.
      config_path                             = unit.namespace.path
      mock_outputs_allowed_terraform_commands = ["plan", "validate"]
      mock_outputs = {
        # Match the namespace module's naming rule so a fresh plan can be
        # displayed with no prior state. Apply must read the real output.
        name = "tg-${values.environment}"
      }
    }

    inputs = {
      namespace = dependency.namespace.outputs.name
    }
  }
}
