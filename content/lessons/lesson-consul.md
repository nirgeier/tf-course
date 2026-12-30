## Consul docs - service registry & KV with Terraform

- Docs: [https://developer.hashicorp.com/consul/docs](https://developer.hashicorp.com/consul/docs) and the Terraform Consul provider: [https://registry.terraform.io/providers/hashicorp/consul/latest](https://registry.terraform.io/providers/hashicorp/consul/latest)

#### Notes

- **Consul** is a service mesh / service registry: services register themselves, others
  discover them by name, and health checks keep the registry honest.
- It also ships a KV store - the same primitive Vault and etcd provide, with a simpler
  access model.
- This lab covers Consul from a Terraform operator's seat: running it, registering services with the provider, and the KV store.

## 01. Run Consul locally (dev mode)

```sh
# one command, in-memory, web UI on :8500
consul dev -dev

# or with Docker
docker run -d --name consul -p 8500:8500 hashicorp/consul:1.19 agent -dev -client=0.0.0.0
```

- Open http://localhost:8500 - the UI shows services, checks and KV as they appear.
- Dev mode is in-memory: everything disappears on restart, which is exactly right for learning and CI.

## 02. The Terraform Consul provider

```hcl
terraform {
  required_providers {
    consul = {
      source  = "hashicorp/consul"
      version = "~> 2.17"
    }
  }
}

provider "consul" {
  address = "http://localhost:8500"   # the agent's HTTP API
}
```

- The provider talks to the agent's HTTP API - every resource below is one API call under the hood.

## 03. Register a service

```hcl
resource "consul_service" "api" {
  name     = "api"
  address  = "10.0.2.15"
  port     = 8080

  check {
    name     = "api-health"
    http     = "http://10.0.2.15:8080/healthz"
    interval = "10s"
    timeout  = "2s"
  }
}
```

```sh
terraform apply
consul services                 # api
curl http://localhost:8500/v1/catalog/service/api   # the raw API
```

- Services register with **health checks**; Consul only serves healthy instances to discoverers.
- For real deployments you register from the app side (agent config or API); Terraform is for infrastructure-owned services and drills.

## 04. Discovery - how clients find services

```sh
# DNS interface (port 8600) - the classic Consul trick
dig @127.0.0.1 -p 8600 api.service.consult

# HTTP API
curl http://localhost:8500/v1/catalog/service/api
curl "http://localhost:8500/v1/health/service/api?passing"
```

- Anything that speaks DNS or HTTP can discover services without knowing IPs - that is the whole point of a registry.
- `?passing` filters to instances whose checks are green - the pattern behind load-balancer-style selection.

## 05. The KV store

```hcl
resource "consul_keys" "app" {
  key {
    path  = "config/api/log_level"
    value = "debug"
  }
  key {
    path  = "config/api/feature_flags"
    value = jsonencode(["new-pricing", "beta-search"])
  }
}
```

```sh
consul kv get config/api/log_level        # debug
consul kv put config/api/log_level info   # write from the CLI
```

- KV is the simplest shared-config store: hierarchical paths, any value, watched by apps.
- Rule of thumb: **config** in KV, **secrets** in Vault (section: Vault deep-dive) - KV has no access control beyond the agent.

## 06. Services + Terraform-managed infrastructure

- The pattern that ties it together: Terraform creates the compute (containers/VMs), registers the services with checks, and other units discover them by name:

```hcl
resource "consul_service" "worker" {
  name    = "worker"
  address = aws_instance.worker.private_ip
  port    = 9000
}
```

- In Kubernetes-land the same job is done by the Consul service-mesh / connect injector - the Terraform provider stays the infrastructure-side entry point.

## 07. Hands-On

- 1.
- Start Consul in dev mode and open the UI.
- 2.
- With the Terraform provider, register two services with health checks; watch them appear
  in the UI.
- 3.
- Discover one via DNS (`dig @127.0.0.1 -p 8600 ...`) and via the HTTP API.
- 4.
- Write and read KV keys with both the provider and the CLI.
- 5.
- Break a service's health endpoint and watch Consul mark it unhealthy.
