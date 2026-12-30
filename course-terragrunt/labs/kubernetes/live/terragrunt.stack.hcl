# Entry point for the Kubernetes lab. `terragrunt stack generate`, run from
# this directory, expands the catalog into concrete units; it does not contact
# Kubernetes or create resources. Plan and apply are separate commands.
locals {
  # Resolve the settings file relative to this stack, not the shell's cwd.
  # read_terragrunt_config returns the parsed configuration; .locals picks
  # its locals block and .environments selects the environment map.
  environments = read_terragrunt_config("${get_terragrunt_dir()}/environments.hcl").locals.environments
}

stack "environment" {
  expansion {
    # Instantiate the same catalog stack once for each map entry. each.key
    # is dev/staging/prod; each.value holds the image, message and replicas.
    for_each = local.environments
  }

  # The source is itself a stack template, not a Terraform module. path
  # chooses the generated directory, e.g. .terragrunt-stack/staging.
  source = "../catalog/stacks/environment"
  path   = each.key
  # Add the map key as an explicit value so the nested stack can pass it to
  # its namespace unit. The nested stack then splits the other values out
  # to the app unit. Edit environments.hcl and regenerate; do not edit the
  # generated stack. Renaming a key affects paths, state and naming.
  values = merge(each.value, { environment = each.key })
}
