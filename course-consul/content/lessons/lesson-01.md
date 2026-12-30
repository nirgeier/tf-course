## Trace service discovery

- Applications tell a Consul agent which service instances exist.
- The catalog records them, checks describe their current health, and clients query DNS or
  HTTP for eligible instances.
- Consul discovery answers “where should I connect?”
- It does not forward the connection itself.

- Servers participate in Raft and store catalog and KV state.
- Client agents can register local services and forward queries.
- Gossip membership detects agents, but is not a replacement for application-level checks.
- A production server set usually uses three or five members and needs a majority for
  writes; the local course uses one dev server and has no failure tolerance.

- Here is the big picture of how those pieces fit together: a request through Consul's
  discovery flow, a typical lab layout, key commands and config, and production patterns.

![Consul big picture - service discovery flow, typical lab layout, key commands and config, and production patterns](../assets/consul-big-picture.png)

## Bring up the lab

- Use step 1 of the capstone to run the supplied Compose project.
- Then from the same directory:

```bash
docker compose exec -T consul consul members
docker compose exec -T consul consul operator raft list-peers
curl -fsS "$CONSUL_HTTP_ADDR/v1/catalog/services" | jq 'keys'
```

- Expect one server, one leader and a built-in `consul` service.
- Keep the stack running for Labs 02-04.
- If you stop for the day, run `docker compose down --volumes` from the lab directory; the lab registrations and data
  won't be retained.
