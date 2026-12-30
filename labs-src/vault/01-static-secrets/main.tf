# Lesson 30 - Vault + Terraform: static secrets without leaking them to state.
# Check the exported path and KV version metadata, not the secret value; never
# use the dev token or an actual application key in a shared environment.
#
# Prerequisites:
#   1. A Vault dev server (in-memory, unsealed, root token "root"):
#        vault server -dev -dev-root-token-id=root
#   2. Environment for the CLI and the provider:
#        export VAULT_ADDR=http://127.0.0.1:8200
#        export VAULT_TOKEN=root
#   3. Terraform 1.11 or later (ephemeral resources, write-only arguments)
#
# Run:
#   terraform init
#   terraform apply -var="app_api_key=$(openssl rand -hex 16)"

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
  # The token is taken from VAULT_TOKEN. You could set it explicitly with
  #   token = var.vault_token
  # but an environment variable keeps it out of every file.
}

variable "vault_address" {
  type    = string
  default = "http://127.0.0.1:8200"
}

# ephemeral = true: the value is never persisted to state or plan files.
variable "app_api_key" {
  type      = string
  sensitive = true
  ephemeral = true
}

variable "app_hostname" {
  type    = string
  default = "api.example.com"
}

# ---------------------------------------------------------------- KV v2
# A mount is a secret engine enabled at a path.
resource "vault_mount" "static" {
  path        = "spacelift/static/kv"
  type        = "kv"
  options     = { version = "2" }
  description = "key-value secret engine for static secrets"
}

# kv v2 keeps versions and metadata. Path layout:
#   <mount>/data/<name>      the secret itself
#   <mount>/metadata/<name>  versions and metadata
#
# data_json_wo       - write-only: never read back, never stored in state
# data_json_wo_version - bump it every time the value changes (write-only
#                        values cannot be compared, the version is how
#                        Terraform knows to rewrite the secret)
resource "vault_kv_secret_v2" "app" {
  mount = vault_mount.static.path
  name  = "api_key"
  data_json_wo = jsonencode(
    {
      api_key  = var.app_api_key
      hostname = var.app_hostname
    }
  )
  data_json_wo_version = 1
}

# Read the secret back for this run only: an ephemeral resource is fetched
# per operation and its lease is ended (revoked) when Terraform is done.
# mount_id defers the read until apply, after the mount exists.
ephemeral "vault_kv_secret_v2" "app" {
  mount    = vault_mount.static.path
  mount_id = vault_mount.static.id
  name     = vault_kv_secret_v2.app.name
}

# Ephemeral values cannot be written to outputs, so only the (non-secret)
# path of the secret is exported.
output "secret_path" {
  value = "${vault_mount.static.path}/data/${vault_kv_secret_v2.app.name}"
}
