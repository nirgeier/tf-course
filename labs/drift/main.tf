# Practice configuration for the Drift lab (lesson 22).
# Apply this, then change something "by hand" to create drift,
# then detect and fix it with plan / apply / -refresh-only.

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.4"
    }
  }
}

resource "local_file" "drift_demo" {
  count    = 2
  content  = "managed by terraform - instance ${count.index}"
  filename = "${path.cwd}/drift-demo-${count.index}.txt"
}