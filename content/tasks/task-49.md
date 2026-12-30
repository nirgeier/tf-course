# Guided Lab: Vault in Depth - Policies, AppRole & Dynamic Secrets

## Before you start
  - Work through the lesson material - Vault installed and a dev server running (`vault server -dev`).

## Scope
  - KV v2 write/read from the CLI
  - Policies and proving denial
  - AppRole auth for a CI-style login
  - Dynamic database credentials with leases
  - Reading a secret from Terraform

## Exercises
1. Enable KV v2 at `secret/`, write `app/db` with a username/password, read it back.
2. Write `app-policy.hcl` allowing only `secret/data/app/*`; attach it to a token and prove another path is denied.
3. Enable approle, create `ci-role`, fetch a secret-id and log in with role_id + secret_id.
4. Enable the database secrets engine (or the AWS engine if no DB is handy) and mint a dynamic credential; note the lease and TTL.
5. Read the same secret from Terraform with `data "vault_kv_secret_v2"` and reference it in a resource.
6. Revoke the dynamic lease and confirm the credential stops working.

## Suggested solution

```sh
export VAULT_ADDR=http://127.0.0.1:8200
vault secrets enable -path=secret kv-v2
vault kv put secret/app/db username=app password=s3cr3t
vault kv get secret/app/db

# policy
cat > app-policy.hcl <<'EOF'
path "secret/data/app/*" { capabilities = ["read"] }
EOF
vault policy write app-policy app-policy.hcl
# prove denial:
vault kv get secret/other        # permission denied  <- expected

# approle
vault auth enable approle
vault write auth/approle/role/ci-role token_policies="app-policy" token_ttl=1h
vault write -f auth/approle/role/ci-role/secret-id
# then: vault write auth/approle/login role_id=... secret_id=...

# dynamic secrets (database engine)
vault secrets enable database
# ... config + role per lesson section 04 ...
vault read database/creds/app-role     # fresh username/password, TTL 1h
vault lease revoke <lease-id>          # kills it now
```

Terraform side:

```hcl
data "vault_kv_secret_v2" "app" {
  mount = "secret"
  name  = "app/db"
}

resource "local_file" "creds" {
  content  = data.vault_kv_secret_v2.app.data["username"]
  filename = "${path.module}/user.txt"
}
```

Success = denial proven, approle login works, a dynamic credential expires/revokes,
and Terraform reads the secret without it ever appearing in a file you wrote.

## Goal
Finish able to lock Vault down with policies and hand out short-lived credentials instead of static ones.
