# Reusable Terraform module executed separately for each Terragrunt unit.
# It requires neither cloud credentials nor an external provider.
terraform {
  required_version = ">= 1.5.0"
}

# Terragrunt supplies this required input through the unit's inputs map.
# Neither the module nor this variable knows which unit is calling it.
variable "message" {
  type        = string
  description = "Message to store in this unit."
}

# terraform_data is built into the engine. It records the value in the
# current unit's state without contacting an API or creating infrastructure.
resource "terraform_data" "message" {
  input = var.message
}

# Export the applied value, not a second independent setting. The unit CLI,
# stack output command, and consumer dependency can each read this output.
output "message" {
  value = terraform_data.message.output
}
