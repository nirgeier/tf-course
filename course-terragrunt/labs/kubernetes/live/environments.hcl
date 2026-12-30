# Authored settings for all three deployments. This is a data file, not a
# runnable Terragrunt unit. The adjacent stack expands environments by key.
locals {
  # One shared nginx image by default. Changing this affects all entries
  # that reference it. The tag is human-readable, not a pinned digest.
  image = "nginx:1.27-alpine"

  # Keys become generated paths and are passed into the namespace module.
  # These three names are also the only ones that module accepts; adding or
  # renaming a key requires reviewing validation, state and existing objects.
  # Messages are public demo content stored in ConfigMaps, never secrets.
  # For the staged update, change only staging.message; regenerate, then plan
  # and apply from the generated staging stack, not the full live stack.
  environments = {
    dev = {
      image    = local.image
      message  = "Hello from dev"
      replicas = 1
    }
    staging = {
      image    = local.image
      message  = "Hello from staging"
      replicas = 2
    }
    prod = {
      image    = local.image
      message  = "Hello from prod"
      replicas = 3
    }
  }
}
