# Capstone: Rotate and Revoke Application Secrets

- Act as both operator and application.
- You'll configure a read-only workload identity, verify that it can't read a neighboring
  secret, rotate the allowed value, and revoke the application's token.

- `app-read.hcl` grants permission only. The exercise creates the AppRole
  and issues the token separately, then uses that token for every app check.

## 1. Start an isolated local server

- Install Docker, a Bash-compatible shell, `openssl`, `unzip`, and internet access for the image.
- Download **lab files** from the course, extract `vault-labs.zip`, and change to `vault-labs/capstone` (or `course-vault/labs/capstone` in a
  checkout).
- Use the same terminal throughout.
- If `vault-course-lab` already exists, choose a different unused name before starting.
- This server has no published port, uses HTTP internally, and keeps its data only for this
  lab.

```bash
LAB_CONTAINER=vault-course-lab
LAB_ROOT_TOKEN=$(openssl rand -hex 24)
docker run -d --name "$LAB_CONTAINER" \
  -e VAULT_DEV_ROOT_TOKEN_ID="$LAB_ROOT_TOKEN" \
  -e VAULT_ADDR=http://127.0.0.1:8200 \
  hashicorp/vault:1.21.4 server -dev -dev-listen-address=127.0.0.1:8200

v() { docker exec -i -e VAULT_TOKEN="$LAB_ROOT_TOKEN" "$LAB_CONTAINER" vault "$@"; }
v status
```

- If the first status check reports a connection failure, retry after startup; inspect `docker ps -a`
  and the container logs locally if it persists.
- Expect `Initialized: true`, `Sealed: false` and `Storage Type: inmem`.
- Dev mode grants a root token and stores data in memory.
- Do not expose this server or use real secrets; local Docker users can inspect the
  container environment.

## 2. Seed two fake secrets and install a policy

```bash
v kv put -mount=secret course/app message=hello-v1
v kv put -mount=secret course/other message=private-demo
v policy write course-app-read - < app-read.hcl
v policy read course-app-read
```

- The policy grants `read` on `secret/data/course/app`, the KV v2 API path.
- The CLI `kv` subcommand inserts `/data/` for you.
- It does not grant `list`, metadata access, or access to a sibling secret.

## 3. Create an AppRole and authenticate

```bash
v auth enable approle
v write auth/approle/role/course-app \
  token_policies=course-app-read token_no_default_policy=true \
  token_type=service token_ttl=5m token_max_ttl=10m \
  secret_id_ttl=5m secret_id_num_uses=1
ROLE_ID=$(v read -field=role_id auth/approle/role/course-app/role-id)
SECRET_ID=$(v write -f -field=secret_id auth/approle/role/course-app/secret-id)
APP_TOKEN=$(docker exec "$LAB_CONTAINER" vault write -field=token auth/approle/login \
  role_id="$ROLE_ID" secret_id="$SECRET_ID")
unset SECRET_ID
app() { docker exec -i -e VAULT_TOKEN="$APP_TOKEN" "$LAB_CONTAINER" vault "$@"; }
```

- This lab chooses a **service** token so the operator can revoke that specific token later.
- The SecretID is single-use; generate a new one for a new login.
- In production deliver credentials through a trusted workload identity or a separately
  delivered, response-wrapped SecretID; never bake them into an image or print them in logs.

## 4. Verify allowed and denied reads

```bash
app kv get -mount=secret -field=message course/app
app kv get -mount=secret -field=message course/other
```

- The first command prints `hello-v1`.
- The second must fail with `403` or `permission denied`.
- Don't continue if it succeeds.
- All `app` calls use the workload token, not the operator's root token.

## 5. Rotate the value and compare versions

```bash
v kv put -mount=secret course/app message=hello-v2
app kv get -mount=secret -field=message course/app
app kv get -mount=secret -version=1 -field=message course/app
v kv metadata get -mount=secret course/app
```

- Expect `hello-v2` for the latest value and `hello-v1` for version 1.
- Rotating a KV value **does not** revoke the previous version or invalidate a credential at
  its destination.
- For a real password, coordinate upstream rotation and application reload, then retire
  obsolete versions as required.

## 6. Revoke the application token and verify cleanup

```bash
v token revoke "$APP_TOKEN"
app kv get -mount=secret -field=message course/app
```

- The application read must now fail with `403` or `permission denied`.
- If the token expired while you worked, issue a new SecretID, repeat the login and allowed
  read, then immediately test revocation.

```bash
docker rm -fv "$LAB_CONTAINER"
unset LAB_ROOT_TOKEN APP_TOKEN ROLE_ID LAB_CONTAINER
unset -f v app
```

- Completion: record the allowed read, denied sibling read, rotated value and denied read
  after revocation.
- Never record the tokens.
