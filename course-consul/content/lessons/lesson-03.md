## Query DNS directly

- After registration and passing health checks:

```bash
dig @127.0.0.1 -p "$CONSUL_LAB_DNS_PORT" course-web.service.consul A +short
dig @127.0.0.1 -p "$CONSUL_LAB_DNS_PORT" course-web.service.consul SRV +short
curl -fsS "$CONSUL_HTTP_ADDR/v1/health/service/course-web?passing=true" |
  jq -r '.[] | [.Service.ID, .Service.Address, .Service.Port] | @tsv'
```

- An A answer provides IPv4 addresses; an SRV answer also conveys a port.
- HTTP provides richer metadata, check status and explicit filters.
- Results may be ordered differently, and the default DNS health filter can include warning
  instances: consult `only_passing` if warning must be excluded.
- The capstone triggers a critical check, which is excluded.

## Connect discovery to a real client

- Route `.consul` queries to a Consul listener through a forwarding resolver or platform
  integration; setting a search suffix alone does not do that.
- Check DNS caches, address reachability and failover behavior.
- Clients with long-lived connections may need an explicit reconnect strategy.
- Docker network addresses are reachable within this exercise's Compose network, not
  generally from the host.
