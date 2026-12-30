# Lesson 30 - Vault + Terraform: policies and auth methods.
# Trace the scoped app token to the read/list policy, and compare permitted KV
# paths with out-of-scope paths. The example passwords are dummy values.
#
# The root token is for your laptop only. A real consumer logs in with an
# auth method, gets a scoped token, and can only do what its policy allows.
# This example uses the userpass auth method - the simplest one that runs
# locally - the same pattern works with Kubernetes, Azure, AWS or OIDC.
#
# Prerequisites: Vault dev server + VAULT_ADDR/VAULT_TOKEN exported,
# Terraform 1.11+.

terraform {
  required_version = ">= 1.11.0"
  required_providers {
    vault = {
      source  = "hashicorp/vault"
      version = "~> 5.0"
    }
  }
}

provider "vault" {
  address = var.vault_address
}

variable "vault_address" {
  type    = string
  default = "http://127.0.0.1:8200"
}

# ephemeral = true: the password never lands in state or plan files.
variable "app_password" {
  type      = string
  sensitive = true
  ephemeral = true
  default   = "change-me-in-real-life"
}

# ---------------------------------------------------------------- data
resource "vault_mount" "static" {
  path        = "course/static/kv"
  type        = "kv"
  options     = { version = "2" }
  description = "key-value secret engine for the auth example"
}

resource "vault_kv_secret_v2" "db" {
  mount                = vault_mount.static.path
  name                 = "db"
  data_json_wo         = jsonencode({ username = "app", password = "s3cr3t" })
  data_json_wo_version = 1
}

# ---------------------------------------------------------------- policy
# Deny by default: a token can do exactly what these paths allow.
resource "vault_policy" "reader" {
  name = "course-static-kv-reader"

  policy = <<-EOT
    path "${vault_mount.static.path}/data/*" {
      capabilities = ["read"]
    }

    path "${vault_mount.static.path}/metadata/*" {
      capabilities = ["read", "list"]
    }

    path "${vault_mount.static.path}/metadata" {
      capabilities = ["list"]
    }
  EOT
}

# ---------------------------------------------------------------- auth
resource "vault_auth_backend" "userpass" {
  type = "userpass"
  path = "userpass"
}

resource "vault_userpass_auth_backend_user" "app" {
  mount          = vault_auth_backend.userpass.path
  username       = "app"
  password_wo    = var.app_password
  token_policies = [vault_policy.reader.name]
}

# Log in for this run only and keep the resulting token in memory.
ephemeral "vault_userpass_auth_login" "app" {
  mount    = vault_auth_backend.userpass.path
  mount_id = vault_auth_backend.userpass.id
  username = vault_userpass_auth_backend_user.app.username
  password = var.app_password
}

# An aliased provider that acts as the "app" user instead of the root token.
provider "vault" {
  alias   = "app"
  address = var.vault_address
  token   = ephemeral.vault_userpass_auth_login.app.client_token
}

# Read the secret through the app provider: this only works because the
# policy attached to the user allows it.
ephemeral "vault_kv_secret_v2" "db_as_app" {
  provider = vault.app
  mount    = vault_mount.static.path
  mount_id = vault_mount.static.id
  name     = vault_kv_secret_v2.db.name
}

output "policy_name" {
  value = vault_policy.reader.name
}
