## Store configuration, not secrets

- Consul KV is a small key-value store scoped to a datacenter; think feature flags or
  nonsecret settings.
- Use Vault or your approved secrets system for credentials.
- Listing a prefix doesn't imply universal write permission once ACLs are enabled.

- With the capstone Compose agent running:

```bash
c() { docker compose exec -T consul consul "$@"; }
c kv put course/feature enabled
c kv get -detailed course/feature
INDEX=$(curl -fsS "$CONSUL_HTTP_ADDR/v1/kv/course/feature" | jq -er '.[0].ModifyIndex')
c kv put -cas -modify-index="$INDEX" course/feature disabled
c kv put -cas -modify-index="$INDEX" course/feature stale
c kv get course/feature
```

- The first conditional write succeeds.
- The second should fail because its index is stale; the final value stays `disabled`.
- An application can read again and decide whether to retry or surface the conflict.

## React to changes

- An HTTP blocking query can use the response's `X-Consul-Index` as its next request's `index` plus a
  finite `wait`.
- Update the index after each answer, tolerate a response without a logical change, and add
  backoff on errors.
- The CLI also supports watch handlers, but make handlers idempotent and avoid interpolation
  of untrusted values into commands.

- Remove the demo setting with `c kv delete course/feature` when finished.
