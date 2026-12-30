- Vault is HashiCorp's secrets manager, and the `hashicorp/vault` provider lets Terraform drive it in
  both directions: managing Vault itself as code (secret engines, auth methods, policies)
  and reading or writing secrets during a Terraform run.
- This lab pairs a local Vault dev server with Terraform and keeps every secret out of the
  state file.

- Three Vault concepts carry the whole lab:

- **Auth methods** - plugins that turn a credential (username/password, Kubernetes service
  account, Azure managed identity, OIDC token from CI) into a Vault token.
- Every later request uses that token.
- **Secret engines** - plugins that store, generate or encrypt data: the
  key-value engine for static secrets, the database engine for dynamic
  database users, the Azure engine for short-lived service principal
  secrets.
- **Policies** - HCL documents that decide what a token may do, path by
  path.

- Terraform's own weakness is that it writes values to its state file.
- Vault plus the write-only arguments and ephemeral resources of Terraform 1.11 keep secret
  values out of state and plan files entirely.

| Problem                          | Vault + Terraform answer                          |
| -------------------------------- | ------------------------------------------------- |
| secrets copied into tfvars / CI  | Terraform reads them from Vault at run time        |
| long-lived credentials           | dynamic engines issue a credential per run        |
| manual Vault clicking            | engines, auth methods and policies as reviewed code |
| no trail                         | Vault audit devices log every read                |

- The lab ships three runnable examples under `labs/vault/`:

- `01-static-secrets` - KV v2 mount, a static secret written with write-only
  arguments and read back with an ephemeral resource.
- `02-auth-and-policy` - a least-privilege policy, a userpass auth method and
  an ephemeral login feeding an aliased provider.
- `03-dynamic-secrets` - the database secret engine generating a short-lived
  Postgres user (needs Docker).

## 01. Install Vault and start a dev server

```sh
brew install hashicorp/tap/vault     # or see https://developer.hashicorp.com/vault/install
vault version
```

- A dev server keeps everything in memory, unsealed, with a known root token - perfect for a
  lab and never for production:

```sh
vault server -dev -dev-root-token-id=root
```

- Leave it running and open a second terminal:

```sh
export VAULT_ADDR=http://127.0.0.1:8200
export VAULT_TOKEN=root
vault status
```

- `VAULT_ADDR` tells both the CLI and the Terraform provider where the server is; `VAULT_TOKEN` is the
  credential the provider uses when the provider block sets no token of its own.

## 02. Configure the Vault provider

```hcl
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
```

- The token comes from `VAULT_TOKEN`.
- You can also set it explicitly with `token = var.vault_token` (mark the variable `sensitive`), but the environment
  variable keeps it out of every file.
- Against a real cluster you also configure TLS settings and, on Vault Enterprise or HCP
  Vault, the namespace.

## 03. Enable a KV v2 secret engine

- Every secret engine and auth method is enabled at a path, called a mount:

```hcl
resource "vault_mount" "static" {
  path        = "spacelift/static/kv"
  type        = "kv"
  options     = { version = "2" }
  description = "key-value secret engine for static secrets"
}
```

- KV v2 adds secret versioning and metadata on top of the original KV v1 engine.
- With the mount at `spacelift/static/kv`, the secret `api_key` lives at `spacelift/static/kv/data/api_key` and its metadata at `spacelift/static/kv/metadata/api_key`.

## 04. Write static secrets without leaking them to state

- The classic trap is `data_json = jsonencode({...})`: the secret is persisted to the state file.
- With Terraform 1.11 and Vault provider 5.x, use write-only arguments instead:

```hcl
variable "app_api_key" {
  type      = string
  sensitive = true
  ephemeral = true
}

resource "vault_kv_secret_v2" "app" {
  mount               = vault_mount.static.path
  name                = "api_key"
  data_json_wo = jsonencode(
    {
      api_key  = var.app_api_key
      hostname = var.app_hostname
    }
  )
  data_json_wo_version = 1
}
```

- `ephemeral = true` on the variable: its value is never saved.
- `data_json_wo`: write-only, never read back from the API, never in state.
- `data_json_wo_version`: bump it (2, 3, ...) whenever the value changes.
- Write-only values cannot be compared, so the version number is what tells Terraform to
  rewrite the secret.

- Pass the value at run time instead of storing it in a tfvars file:

```sh
terraform apply -var="app_api_key=$(openssl rand -hex 16)"
```

## 05. Read secrets: data source vs ephemeral resource

- The plain data source works everywhere but persists what it reads:

```hcl
data "vault_kv_secret_v2" "fetch" {
  mount = "spacelift/static/kv"
  name  = "api_key"
}
```

- The ephemeral resource fetches the value for a single operation and never writes it to
  state or plan:

```hcl
ephemeral "vault_kv_secret_v2" "app" {
  mount    = vault_mount.static.path
  mount_id = vault_mount.static.id
  name     = vault_kv_secret_v2.app.name
}
```

- `mount_id` defers the read until apply, after the mount exists.
- The value can flow into other ephemeral contexts (write-only arguments, other ephemeral
  resources, provider configuration) - not into ordinary resource arguments or outputs.

|                          | data source   | ephemeral resource |
| ------------------------ | ------------- | ------------------ |
| stored in state / plan   | yes           | no                 |
| usable in normal resources | yes         | no                 |
| lease revoked after run  | no            | yes                |
| minimum versions         | any           | Terraform 1.11+, provider 5.x |

## 06. Policies: who can read what

```hcl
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
```

- Vault is deny by default: a token can do exactly what the listed paths allow and nothing
  else.
- Attach the policy to whatever token the consumer receives.

## 07. Auth methods: log in to get a token

- The root token is fine on your laptop and never for a team.
- An auth method turns a real credential into a scoped Vault token.
- Locally, `userpass` is the simplest:

```hcl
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

ephemeral "vault_userpass_auth_login" "app" {
  mount    = vault_auth_backend.userpass.path
  mount_id = vault_auth_backend.userpass.id
  username = vault_userpass_auth_backend_user.app.username
  password = var.app_password
}

provider "vault" {
  alias   = "app"
  address = var.vault_address
  token   = ephemeral.vault_userpass_auth_login.app.client_token
}
```

- The password is write-only on the user, the token exists only for the run, and the aliased
  provider now acts as `app` - any resource with `provider = vault.app` is limited by the policy.

- In production, pick the auth method that matches where Terraform runs: managed identity on
  Azure VMs (the Azure auth method), Kubernetes auth on Kubernetes workers, JWT/OIDC for
  Spacelift or GitHub Actions.
- The Azure auth method looks like this (needs Azure):

```hcl
resource "vault_auth_backend" "azure" {
  type = "azure"
}

resource "vault_azure_auth_backend_config" "azure" {
  backend       = vault_auth_backend.azure.path
  tenant_id     = var.tenant_id
  resource      = "https://management.azure.com/"
  client_id     = azuread_application.vault.client_id
  client_secret = azuread_application_password.vault.value
}

resource "vault_azure_auth_backend_role" "workers" {
  backend                     = vault_auth_backend.azure.path
  role                        = "spacelift-workers"
  token_policies              = [vault_policy.terraform.name]
  bound_service_principal_ids = ["<Azure VM identity principal ID>"]
  bound_subscription_ids      = [var.subscription_id]
  bound_resource_groups       = ["rg-spacelift-workers"]
  bound_scale_sets            = ["vmss-spacelift-workers"]
}
```

## 08. Dynamic secrets

- Static secrets are values someone still has to create and rotate.
- Dynamic secret engines create the credential on request and Vault revokes it when the TTL
  expires: no shared secret to leak, and every run gets its own identity. `03-dynamic-secrets` wires the
  database engine to a Postgres in Docker:

```sh
docker run --rm --name pg-vault \
  -e POSTGRES_PASSWORD=rootpassword -p 5432:5432 postgres:16
```

```hcl
resource "vault_mount" "db" {
  path = "database"
  type = "database"
}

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

resource "vault_database_secret_backend_role" "app" {
  backend = vault_mount.db.path
  name    = "app"
  db_name = vault_database_secret_backend_connection.postgres.name

  creation_statements = [
    "CREATE ROLE \"{{name}}\" WITH LOGIN PASSWORD '{{password}}' VALID UNTIL '{{expiration}}';",
    "GRANT SELECT ON ALL TABLES IN SCHEMA public TO \"{{name}}\";",
  ]

  default_ttl = 600
  max_ttl     = 3600
}

ephemeral "vault_database_secret" "app" {
  mount    = vault_mount.db.path
  mount_id = vault_mount.db.id
  name     = vault_database_secret_backend_role.app.name
}
```

- Every apply creates a fresh Postgres user with a 10 minute TTL and Vault drops it
  afterwards.
- Size the TTL to the job: long enough for the deployment, short enough that it is gone
  right after.

- The same pattern with the Azure secret engine (needs Azure) generates Entra ID service
  principal client secrets instead of database users:

```hcl
resource "vault_azure_secret_backend" "azure" {
  path            = "azure"
  subscription_id = data.azurerm_client_config.current.subscription_id
  tenant_id       = data.azurerm_client_config.current.tenant_id
  client_id       = azuread_application.vault.client_id
  client_secret   = azuread_application_password.vault.value
}

resource "vault_azure_secret_backend_role" "app" {
  backend               = vault_azure_secret_backend.azure.path
  role                  = "team-app"
  application_object_id = azuread_application.app.object_id
  ttl                   = "10m"
  max_ttl               = "1h"
}
```

- A consumer then reads `data.vault_azure_access_credentials.app` and feeds `client_id` / `client_secret` straight into the `azurerm` provider.

## 09. Best practices

- 1.
- **Manage Vault with Terraform** - engines, auth methods and policies go through the same
  review and plan/apply workflow as the rest of your infrastructure.
- 2.
- **Keep secrets out of state** - ephemeral resources to read, write-only arguments to
  write, `ephemeral = true` variables to carry values.
- 3.
- **Prefer dynamic secrets** - databases, Azure, AWS, GCP, Kubernetes and HCP Terraform all
  support them; if the platform can issue short-lived credentials, use that instead of a
  static secret.
- 4.
- **Match the auth method to where Terraform runs** - and never hardcode a Vault token in
  production.
- 5.
- **Apply least-privilege policies** - one scoped policy per configuration, not one admin
  token for everything.

## 10. Cleanup

```sh
terraform destroy    # in each example folder
```

- Then stop the Vault dev server with Ctrl-C - everything it held lives only in memory - and
  remove the Postgres container.
