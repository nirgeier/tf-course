## Distinguish tokens from leases

- Tokens authorize Vault requests and can have a TTL, renewal rules and a maximum lifetime.
- A dynamic secrets engine can also issue a leased credential, such as a temporary database
  login or cloud credential.
- Configure time limits per use case; applications should renew where supported and
  reauthenticate or obtain a replacement as needed.

- KV versions are stored values, not per-client issued credentials.
- Revoking a token denies later requests but cannot remove values already retrieved.
- For a dynamic engine, also verify the external account or credential is actually
  invalidated; backend reachability and engine behavior affect revocation.

## Observe expiration locally

```bash
v kv put -mount=secret course/app message=temporary
EXPIRING_TOKEN=$(v token create -field=token -policy=course-app-read -no-default-policy -ttl=15s -renewable=false)
docker exec -e VAULT_TOKEN="$EXPIRING_TOKEN" "$LAB_CONTAINER" vault kv get -mount=secret -field=message course/app
sleep 17
docker exec -e VAULT_TOKEN="$EXPIRING_TOKEN" "$LAB_CONTAINER" vault kv get -mount=secret -field=message course/app
unset EXPIRING_TOKEN
```

- Run this after installing `course-app-read` in Lab 03, on the disposable server only.
- The first read should succeed and the second should be denied.
- See [lease concepts](https://developer.hashicorp.com/vault/docs/concepts/lease) for renewal and revocation.

## Issue a short-lived certificate

- Vault's PKI engine can generate a new credential on demand.
- Use the disposable server to create a lab-only CA and issue a leaf certificate for a test
  domain:

```bash
v secrets enable pki
v write -field=certificate pki/root/generate/internal common_name=lab.test ttl=24h > /dev/null
v write pki/roles/course allowed_domains=lab.test allow_subdomains=true max_ttl=10m
CERT=$(v write -field=certificate pki/issue/course common_name=app.lab.test ttl=5m)
printf '%s\n' "$CERT" | openssl x509 -noout -subject -issuer -dates
```

- Expect the subject `app.lab.test`, issuer `lab.test`, and an expiry roughly five minutes after issuance.
- The command selects only the public certificate, so it is not a deployment workflow and
  does not save the returned private key.
- Never trust this lab CA outside the exercise.
- In production a relying client checks certificate validity and applies its configured
  revocation policy; token revocation alone is not a substitute for that validation.
