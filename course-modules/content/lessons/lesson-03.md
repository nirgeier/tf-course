## Add inputs for the image and replica count

Replace `module/variables.tf` with this complete file. It keeps the Namespace
input from Lab 02 and adds the two optional inputs. `replicas` rejects zero
and fractions; `image` defaults to `nginx:alpine`.

```hcl
variable "namespace" {
  description = "Name of the dedicated namespace this module creates and owns."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$", var.namespace))
    error_message = "Use 1 to 63 lowercase letters, digits or hyphens, starting and ending with a letter or digit."
  }
}

variable "replicas" {
  description = "Desired number of nginx pods."
  type        = number
  default     = 1

  validation {
    condition     = var.replicas >= 1 && var.replicas == floor(var.replicas)
    error_message = "Replicas must be a positive whole number."
  }
}

variable "image" {
  description = "nginx-compatible image that serves HTTP on port 80. Use an image digest for reproducible deployments."
  type        = string
  default     = "nginx:alpine"
}
```

## Add the nginx Deployment

Replace `module/main.tf` with the following. This includes the Namespace
from Lab 02, so don't append it to the old file.

```hcl
locals {
  labels = { "app.kubernetes.io/name" = "nginx" }
}

resource "kubernetes_namespace_v1" "app" {
  metadata {
    name = var.namespace
  }
}

resource "kubernetes_deployment_v1" "nginx" {
  metadata {
    name      = "nginx"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
    labels    = local.labels
  }

  spec {
    replicas = var.replicas

    selector {
      match_labels = local.labels
    }

    template {
      metadata {
        labels = local.labels
      }

      spec {
        container {
          name  = "nginx"
          image = var.image

          port {
            name           = "http"
            container_port = 80
          }

          readiness_probe {
            http_get {
              path = "/"
              port = "http"
            }
          }

          resources {
            requests = { cpu = "25m", memory = "32Mi" }
            limits   = { cpu = "100m", memory = "64Mi" }
          }
        }
      }
    }
  }
}
```

- The Deployment selector and the Pod template use the same `local.labels`
  map. Avoid changing an existing Deployment's immutable selector.
- Both the readiness probe and the next lab's Service refer to the named
  container port `http` instead of duplicating port 80.
- The probe checks `GET /`. Pods that are not ready normally do not receive
  Service traffic. One failed response is not proof that the process needs
  restarting; this is a readiness check, not a liveness check.
- Small CPU and memory requests help the Pods fit on a one-node training
  cluster. For production, size requests and limits against measurements.
- A custom image must still serve HTTP on port 80. Use an image digest instead
  of a floating tag when every deployment should run the same artifact.

## Check your work

```bash
cd "$MODULES_WORKSPACE/module"
terraform fmt -check
terraform validate
```

Expect valid configuration. Find the Namespace reference, matching selector
and Pod labels, replica and image inputs, and named HTTP port.
