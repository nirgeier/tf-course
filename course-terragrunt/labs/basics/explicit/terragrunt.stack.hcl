# An explicit stack declares units to materialize; it does not declare
# Terraform resources. Run `terragrunt stack generate` from this directory
# to create .terragrunt-stack/message, then run `terragrunt stack run plan`.
unit "message" {
  # source points to the Terragrunt unit template, not the Terraform module.
  # path is the generated unit directory, relative to .terragrunt-stack.
  source = "../catalog/units/message"
  path   = "message"
  values = {
    # The generated unit reads this as values.message. Edit the value here
    # and regenerate rather than editing terragrunt.values.hcl by hand.
    message = "Hello from an explicit stack"
  }
}
