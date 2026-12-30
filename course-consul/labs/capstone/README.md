# Capstone: Discover Healthy Services and Recover from Failure

- Start two instances of the same web service.
- Register them with Consul, find them using DNS, then stop an instance and watch it leave
  the discoverable pool.
- Bring it back and verify recovery without removing either catalog entry.

- The Compose file starts the agent and the web containers. It doesn't
  register them; the HTTP calls in step 2 do that. The KV writer policy in
  this directory belongs to the separate ACL lab, not this walkthrough.

## 1. Start a local Consul agent and two web instances

- Install Docker with the Compose plugin, Bash, `curl`, `jq`, `dig`, and `unzip`.
- Download **lab files** from the course, extract `consul-labs.zip`, and change to `consul-labs/capstone` (or `course-consul/labs/capstone` in a
  checkout).
- The lab publishes the Consul HTTP and DNS ports only on loopback.
- The web instances are reachable only inside the Compose network.
- Set `CONSUL_LAB_HTTP_PORT` and `CONSUL_LAB_DNS_PORT` if the defaults are in use; use the same values throughout.

```bash
export COMPOSE_PROJECT_NAME="${COMPOSE_PROJECT_NAME:-consul-course-lab}"
export CONSUL_LAB_HTTP_PORT="${CONSUL_LAB_HTTP_PORT:-18500}"
export CONSUL_LAB_DNS_PORT="${CONSUL_LAB_DNS_PORT:-18600}"
export CONSUL_HTTP_ADDR="http://127.0.0.1:$CONSUL_LAB_HTTP_PORT"
docker compose up -d
for attempt in {1..20}; do
  if curl -fsS "$CONSUL_HTTP_ADDR/v1/status/leader" | jq -er 'select(length > 0)'; then
    break
  fi
  sleep 1
done
```

- Continue only after the loop prints a leader address.
- If it does not, inspect `docker compose logs consul`.
- The UI is at `$CONSUL_HTTP_ADDR/ui/`.
- Don't use this unauthenticated, single-node agent for anything beyond these labs.

## 2. Register both instances with HTTP checks

- The instance's IP is looked up inside the Compose network; Consul checks `/` from the
  same network.
- Keep the common service name `course-web` and give each instance its own ID.
- The `Host` header is not needed for the default nginx site.

```bash
register() {
  local id="$1" ip
  ip=$(docker compose exec -T "$id" hostname -i) || return
  jq -n --arg id "$id" --arg ip "$ip" '{
    ID: $id, Name: "course-web", Address: $ip, Port: 80,
    Check: {HTTP: ("http://" + $ip + "/"), Interval: "3s", Timeout: "1s"}
  }' | curl -fsS -X PUT -H 'Content-Type: application/json' --data-binary @- \
    "$CONSUL_HTTP_ADDR/v1/agent/service/register"
}
register web-a
register web-b
```

- This API registers against the local agent.
- An instance returning `critical` may still be registered; the next step checks eligibility
  separately.

## 3. Discover the healthy pool

```bash
healthy() {
  curl -fsS "$CONSUL_HTTP_ADDR/v1/health/service/course-web?passing=true" |
    jq -r '.[].Service.ID' | sort
}
healthy
dig @127.0.0.1 -p "$CONSUL_LAB_DNS_PORT" course-web.service.consul A +short
docker compose exec -T consul wget -qO- http://web-a/ | grep 'Welcome to nginx'
```

- After a few seconds `healthy` should print `web-a` and `web-b`; `dig` should return two IPs, in any
  order.
- Repeat the queries until checks pass.
- IP addresses are internal to Docker, so test the web server from within the network, not
  through the host's browser.

## 4. Stop one instance and observe what changes

```bash
docker compose stop web-b
curl -fsS "$CONSUL_HTTP_ADDR/v1/catalog/service/course-web" | jq -r '.[].ServiceID'
healthy
dig @127.0.0.1 -p "$CONSUL_LAB_DNS_PORT" course-web.service.consul A +short
```

- Repeat the last two commands after a few seconds.
- The catalog should still list both IDs, but the passing health query should list just `web-a`
  and DNS should return just its IP.
- This is discovery filtering, not an automatic retry or load balancer.
- Clients must re-resolve and handle connections that fail.

## 5. Bring the instance back and verify recovery

```bash
docker compose start web-b
register web-b
healthy
dig @127.0.0.1 -p "$CONSUL_LAB_DNS_PORT" course-web.service.consul A +short
```

- Re-register the same ID to refresh its IP if Docker reassigned it.
- When the health check passes again, both IDs and both IPs should return.

## 6. Clean up

```bash
docker compose down --volumes
docker compose ps -a
unset COMPOSE_PROJECT_NAME CONSUL_HTTP_ADDR CONSUL_LAB_HTTP_PORT CONSUL_LAB_DNS_PORT
unset -f register healthy
```

- This removes the disposable project's containers, network, and lab volumes.
- Completion: both instances were discoverable, only one was discoverable during failure,
  and both returned after recovery.
