## Give each instance an identity

- A service name groups replicas; the service ID identifies one registration on its agent.
- In the capstone, `web-a` and `web-b` both provide `course-web`.
- Address and port must be reachable by consumers.
- A node can be healthy while a service check on that node is critical.

- Follow step 2 of the capstone, then compare:

```bash
curl -fsS "$CONSUL_HTTP_ADDR/v1/catalog/service/course-web" | jq -r '.[].ServiceID'
curl -fsS "$CONSUL_HTTP_ADDR/v1/health/service/course-web" |
  jq -r '.[] | [.Service.ID, ([.Checks[].Status] | join(","))] | @tsv'
```

- The catalog can include unhealthy services.
- The health API combines node and service checks; `?passing=true` is useful when consumers require
  every check to be passing.
- Choose check intervals and timeouts based on realistic failure detection and startup
  latency.
- Use a readiness endpoint to avoid sending traffic to an unready application.

- Services can also be declared in agent configuration.
- Deregister explicitly on retirement or set a deliberate critical timeout to remove
  permanently failed services; the capstone intentionally keeps them registered so you can
  compare health to the catalog.
