# Lesson 30 - Vault + Terraform: dynamic secrets.
# localhost in the connection URL is from Vault's point of view. Keep both
# services isolated and check role scope and lease TTL without printing secrets.
#
# Instead of a shared static credential, Vault generates a brand new
# credential per request and revokes it when its TTL expires. This example
# uses the database secret engine against a local Postgres.
#
# Prerequisite - a throwaway Postgres in Docker:
#   docker run --rm --name pg-vault \
#     -e POSTGRES_PASSWORD=rootpassword -p 5432:5432 postgres:16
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

variable "postgres_password" {
  type      = string
  sensitive = true
  ephemeral = true
  default   = "rootpassword"
}

# ------------------------------------------------------- database engine
resource "vault_mount" "db" {
  path = "database"
  type = "database"
}

# How Vault connects to Postgres. {{username}}/{{password}} in the URL are
# replaced by Vault when it rotates the root credential.
resource "vault_database_secret_backend_connection" "postgres" {
  backend       = vault_mount.db.path
  name          = "postgres"
  allowed_roles = ["app"]

  postgresql {
    connection_url      = "postgresql://{{username}}:{{password}}@localhost:5432/postgres"
    username            = "postgres"
    password_wo         = var.postgres_password
    password_wo_version = 1
  }
}

# A role is a recipe: what SQL to run when generating a user.
resource "vault_database_secret_backend_role" "app" {
  backend = vault_mount.db.path
  name    = "app"
  db_name = vault_database_secret_backend_connection.postgres.name

  creation_statements = [
    "CREATE ROLE \"{{name}}\" WITH LOGIN PASSWORD '{{password}}' VALID UNTIL '{{expiration}}';",
    "GRANT SELECT ON ALL TABLES IN SCHEMA public TO \"{{name}}\";",
  ]

  # TTLs are numbers of seconds: 10 minutes, extendable to 1 hour.
  default_ttl = 600
  max_ttl     = 3600
}

# One short-lived Postgres user for this run. Vault drops it at TTL expiry.
ephemeral "vault_database_secret" "app" {
  mount    = vault_mount.db.path
  mount_id = vault_mount.db.id
  name     = vault_database_secret_backend_role.app.name
}

output "database_path" {
  value = vault_mount.db.path
}
