# Guided Lab: Consul - Services, Discovery & KV

## Before you start
  - Work through the lesson material - Consul installed (or the Docker one-liner from section 01).

## Scope
  - Dev-mode agent and the web UI
  - Registering services with health checks via the Terraform provider
  - DNS and HTTP discovery
  - The KV store from provider and CLI
  - Unhealthy-service behaviour

## Exercises
1. Start Consul dev mode and open http://localhost:8500.
2. With the Terraform consul provider, register two services (`api`, `worker`) each with an HTTP check.
3. Discover `api` three ways: the UI, `dig @127.0.0.1 -p 8600 api.service.consul`, and the HTTP catalog API.
4. Write two KV keys with the provider and read them back with `consul kv get`.
5. Point one service's check at a dead endpoint and watch the UI mark it unhealthy; confirm `?passing` filters it out.
6. `terraform destroy` and confirm the registry empties.

## Suggested solution

```hcl
provider "consul" {
  address = "http://localhost:8500"
}

resource "consul_service" "api" {
  name    = "api"
  address = "127.0.0.1"
  port    = 8080
  check {
    name     = "api-health"
    http     = "http://127.0.0.1:8080/healthz"
    interval = "5s"
  }
}

resource "consul_keys" "app" {
  key {
    path  = "config/api/log_level"
    value = "debug"
  }
}
```

```sh
terraform apply
consul services                      # api, worker
dig @127.0.0.1 -p 8600 api.service.consul
curl "http://localhost:8500/v1/health/service/api?passing"
consul kv get config/api/log_level   # debug
```

For the unhealthy drill: change the check URL to a dead port, wait one interval,
and the UI shows the service critical; the `?passing` query no longer returns it.
Success = both services registered, all three discovery methods work, KV round-trips,
and destroy empties the catalog.

## Goal
Finish comfortable registering, discovering and configuring services through Consul - and through Terraform.
