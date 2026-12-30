## Use a separate, default-deny agent

- This optional local exercise requires Docker, `jq` and the downloaded `capstone/kv-writer.hcl`.
- Run it from that directory.
- It uses a different container from the capstone, publishes no ports, and keeps its tokens
  in the shell just for the exercise.

```bash
ACL_CONTAINER=consul-course-acl
docker run -d --name "$ACL_CONTAINER" hashicorp/consul:1.22.3 \
  agent -dev -hcl='acl { enabled = true, default_policy = "deny" }'
docker exec "$ACL_CONTAINER" consul members
```

- The startup probe can return permission denied after the agent starts because no token has
  been supplied.
- If there is a connection error, wait for startup and inspect the container status before
  proceeding.

## Bootstrap and issue a narrow token

```bash
ADMIN=$(docker exec "$ACL_CONTAINER" consul acl bootstrap -format=json | jq -er .SecretID)
admin() { docker exec -i -e CONSUL_HTTP_TOKEN="$ADMIN" "$ACL_CONTAINER" consul "$@"; }
admin acl policy create -name course-kv-writer -rules=- < kv-writer.hcl
WRITER=$(admin acl token create -description course-writer -policy-name course-kv-writer -format=json | jq -er .SecretID)
writer() { docker exec -e CONSUL_HTTP_TOKEN="$WRITER" "$ACL_CONTAINER" consul "$@"; }
writer kv put course/config enabled
writer kv get course/config
writer kv put other/config blocked
```

- Writing and reading `course/config` must work; writing `other/config` must be denied.
- The token only grants permissions on keys starting with `course/`.
- An ACL bootstrap token is an administrator credential; don't distribute it to a workload.
- Production also needs agent and service identities, token rotation, and secure transport.

## Clean up

```bash
docker rm -fv "$ACL_CONTAINER"
unset ADMIN WRITER ACL_CONTAINER
unset -f admin writer
```
