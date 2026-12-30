# Shared Terragrunt configuration, not a runnable unit. Each leaf includes this
# file as "root"; launching Terragrunt here does not deploy all leaf units.
terragrunt_version_constraint = ">= 1.2.4, < 2.0.0"

# Despite the block name, the local backend uses files, not a cloud service.
# Terragrunt generates backend.tf in the engine's working copy of the module.
remote_state {
  backend = "local"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = {
    # The included root supplies the stable base directory; the relative path
    # adds the calling unit's identity. Thus service and consumer can use the
    # same module while writing to different state files outside the cache.
    path = "${get_parent_terragrunt_dir()}/.state/${path_relative_to_include("root")}/terraform.tfstate"
  }
}

# A second generated file adds a visible output without changing the reusable
# module. overwrite_terragrunt updates a previously generated copy, but refuses
# to overwrite an unrelated, hand-authored file with the same name.
generate "metadata" {
  path      = "course_metadata.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOF
    output "managed_by" {
      value = "terragrunt"
    }
  EOF
}
