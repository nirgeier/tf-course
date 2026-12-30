# Practice configuration for the Testing lab (lesson 24).
# A tiny local setup so `terraform test` needs no cloud account.
# number_of_files drives count; file_count reports that count as a number.
# Use a writable, isolated directory because apply tests write into path.cwd.

terraform {
  required_version = ">= 1.6.0"
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.4"
    }
  }
}

variable "number_of_files" {
  type    = number
  default = 2

  validation {
    condition     = var.number_of_files >= 1 && var.number_of_files <= 10
    error_message = "number_of_files must be between 1 and 10."
  }
}

resource "local_file" "demo" {
  count    = var.number_of_files
  content  = "file ${count.index} of ${var.number_of_files}"
  filename = "${path.cwd}/test-demo-${count.index}.txt"
}

output "file_count" {
  value = length(local_file.demo)
}