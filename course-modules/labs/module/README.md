# Kubernetes nginx Terraform module

Creates a dedicated Kubernetes Namespace, an nginx Deployment, and a
ClusterIP Service. Use a separate namespace for each call. The module
manages the namespace; destroying it also deletes objects other tools put there.

## Usage

The caller configures the Kubernetes provider. From `examples/kind/` the
local source path is `../..`:

    module "web" {
      source    = "../.."
      namespace = "modules-web"
      replicas  = 1
    }

For a published copy, use the exact Registry source and add a module
`version` constraint to the caller. There is no cluster or provider
configuration inside this child module.

## Requirements

| Dependency | Version |
| --- | --- |
| Terraform | 1.7 or newer |
| `hashicorp/kubernetes` | At least 2.38.0, below 3.0.0 |
| Kubernetes | Reachable by the caller, with permission to manage namespaces, Deployments, and Services |

## Inputs

| Input | Type | Default | Notes |
| --- | --- | --- | --- |
| `namespace` | `string` | required | A new namespace using 1-63 lowercase letters, digits, or hyphens; must start and end with a letter or digit. |
| `replicas` | `number` | `1` | A positive whole number of nginx Pods. |
| `image` | `string` | `nginx:alpine` | An nginx-compatible image serving HTTP on port 80. Use a digest to pin the image for reproducible releases. |

## Outputs

| Output | Description |
| --- | --- |
| `namespace` | Namespace owned by the module |
| `service_name` | Name of the Service in that namespace |
| `service_port` | Port on the Service, independent of how you reach it locally |

## File guide and verification

| File | Purpose |
| --- | --- |
| [`versions.tf`](versions.tf) | Terraform and provider compatibility |
| [`variables.tf`](variables.tf) | Caller inputs, defaults, and validation |
| [`main.tf`](main.tf) | Resources and selector, namespace, and port wiring |
| [`outputs.tf`](outputs.tf) | Stable values available to callers |
| [`tests/nginx.tftest.hcl`](tests/nginx.tftest.hcl) | Mocked tests for wiring, scaling, and invalid input |
| [`examples/kind/main.tf`](examples/kind/main.tf) | Runnable root that configures the provider, calls the module, and exposes its outputs |

From this directory, run `terraform init -backend=false` and `terraform test`.
The tests run without a cluster. To verify a real deployment, use
`examples/kind/` with a disposable cluster, wait for the rollout, then
port-forward the Service and confirm it returns `Welcome to nginx!`.
