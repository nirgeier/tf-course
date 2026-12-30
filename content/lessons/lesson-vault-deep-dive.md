## HashiCorp Vault docs - policies, tokens & dynamic secrets

- Docs: [https://developer.hashicorp.com/vault/docs](https://developer.hashicorp.com/vault/docs)

#### Notes

- The Vault lab (44) covered getting a secret into Terraform.
- This lab goes deeper: **policies** (who may read what), **token methods** (how machines
  authenticate), and **dynamic secrets** (credentials Vault creates and revokes on demand).

## 01. Policies - the access-control unit

- A policy is an HCL document of Vault paths a token may touch:

```hcl
# app-policy.hcl - read one KV path, nothing else
path "secret/data/app/*" {
  capabilities = ["read"]
}

path "database/creds/app-role" {
  capabilities = ["read"]
}
```

```sh
vault policy write app-policy app-policy.hcl
vault policy list
```

- Mount KV v2 at `secret/`, enable the database secrets engine, then attach the policy to whatever authenticates next.

## 02. Auth methods - how machines log in

  | Method        | Who uses it                     | Setup snippet                     |
  | ------------- | ------------------------------- | --------------------------------- |
  | `approle`     | apps / CI pipelines             | role_id + secret_id               |
  | `kubernetes`  | pods in a cluster               | service account JWT               |
  | `token`       | humans, drills                  | `vault login`                     |
  | `aws` (IAM)   | EC2 / Lambda with an IAM role   | signed IAM metadata               |
  | `github`      | CI workflows                    | OIDC token from Actions           |

```sh
# approle drill
vault auth enable approle
vault write auth/approle/role/ci-role \
  token_policies="app-policy" token_ttl=1h
vault write -f auth/approle/role/ci-role/secret-id
```

- In Terraform, the vault provider authenticates once and every `vault_*` data source reuses that session.

## 03. Reading secrets from Terraform

```hcl
data "vault_kv_secret_v2" "app" {
  mount = "secret"
  name  = "app/db"
}

resource "aws_db_instance" "app" {
  username = data.vault_kv_secret_v2.app.data["username"]
  password = data.vault_kv_secret_v2.app.data["password"]  # never in state plaintext
  # mark outputs sensitive; prefer dynamic secrets for real systems
}
```

- `vault_generic_secret` (v1) and `vault_kv_secret_v2` both work; v2 adds versioning - pin `version` when you need reproducibility.
- Anything that lands in Terraform state is readable by anyone with state access - **dynamic secrets exist precisely to avoid this**.

## 04. Dynamic secrets - credentials that expire

- Instead of storing a long-lived DB password, Vault **creates** short-lived credentials on read:

```sh
vault secrets enable database
vault write database/config/my-db \
  plugin_name=mysql-database-plugin \
  connection_url="{{username}}:{{password}}@tcp(db:3306)/" \
  allowed_roles="app-role"
vault write database/roles/app-role \
  db_name=my-db creation_statements='...' default_ttl="1h" max_ttl="24h"
```

```sh
vault read database/creds/app-role
# Key              Value
# lease_id         database/creds/app-role/...
# username         vault-app-role-abc123     <- brand new, expires in 1h
# password         s.x3K...
```

- Every read mints fresh credentials; when the lease expires Vault revokes them.
- Leaked credentials self-destruct.
- Same pattern exists for AWS (`aws` secrets engine - temporary IAM credentials), SSH, and PKI (short-lived TLS certs).

## 05. Tokens and leases - the lifecycle

```sh
vault token lookup                          # who am I, what are my policies
vault token create -policy=app-policy -ttl=1h
vault lease revoke <lease-id>               # kill one credential now
vault lease renews <lease-id>
```

- Every secret read returns a **lease**; TTL decides when it dies.
- Applications should re-read near expiry instead of caching forever.
- `vault token lookup` is the first command when "permission denied" shows up.

## 06. Vault + Terraform: two integration styles

- 1.
- **Terraform manages Vault** (provider `vault` + `vault_*` resources): policies, roles, mounts as
  code - the Vault config itself is versioned.
- 2.
- **Terraform reads Vault** (data sources, section 03): infrastructure consumes secrets that
  live outside any state file.

- Production pattern: 1 for the Vault *configuration*, 2 for the *consumers* - and dynamic secrets (section 04) for anything with a TTL.

## 07. Hands-On

- 1.
- Start Vault dev-mode, enable KV v2, write a secret, read it back with the CLI.
- 2.
- Write and attach a policy; prove a token with that policy is denied everywhere else.
- 3.
- Set up approle auth for a CI-style login.
- 4.
- Enable the database secrets engine (or AWS) and mint a dynamic credential; watch the lease
  and its TTL.
- 5.
- Read the same secret from Terraform with a data source and reference it in a resource.
