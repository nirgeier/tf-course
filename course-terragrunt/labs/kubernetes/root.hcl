# Shared Terragrunt settings for all six generated units. The cluster and
# lab kubeconfig must already exist before planning or applying resources.
terragrunt_version_constraint = ">= 1.2.4, < 2.0.0"

locals {
  # Use the included root's directory, not the generated unit or execution
  # cache. The kubeconfig is separate from the user's default kubectl setup.
  lab_dir     = get_parent_terragrunt_dir()
  kubeconfig  = "${local.lab_dir}/.kube/config"
  kubecontext = get_env("TG_LAB_KUBE_CONTEXT", "kind-tg-course")
}

# Terragrunt writes a backend.tf into each module's execution directory.
# Each generated unit gets its own stable state path under the lab root.
# Keep .state/ and the generated paths in place until after destroy so the
# engine can find the state that owns the Kubernetes resources.
remote_state {
  backend = "local"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = {
    path = "${local.lab_dir}/.state/${path_relative_to_include("root")}/terraform.tfstate"
  }
}

# Generate the provider separately from the modules' version requirements.
# jsonencode supplies quoted and escaped HCL string values. Both the file
# and the context are explicit so this lab cannot pick up a current context
# from the user's default kubeconfig.
generate "kubernetes_provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOF
    provider "kubernetes" {
      config_path    = ${jsonencode(local.kubeconfig)}
      config_context = ${jsonencode(local.kubecontext)}
    }
  EOF
}

terraform {
  # These are Terragrunt runner settings, not content for provider.tf.
  # Let commands that need a lock wait briefly for another operation to
  # finish. This doesn't coordinate concurrent edits to different units.
  extra_arguments "wait_for_state_lock" {
    commands  = get_terraform_commands_that_need_locking()
    arguments = ["-lock-timeout=30s"]
  }

  # Check the same lab API before writes and destroys. A failing kubectl
  # command aborts the unit's engine invocation; recover the correct lab
  # cluster/context instead of pointing this config at another cluster.
  before_hook "check_lab_cluster" {
    commands = ["apply", "destroy"]
    execute = [
      "kubectl", "--kubeconfig", local.kubeconfig, "--context", local.kubecontext,
      "--request-timeout=10s", "get", "--raw=/readyz",
    ]
  }
}
