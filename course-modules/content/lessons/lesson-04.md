## Route to the Pods with a ClusterIP Service

Replace `module/main.tf` with this complete file. The new Service lives in
the same namespace and routes to Pods with matching labels, not to the
Deployment by name.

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

resource "kubernetes_service_v1" "nginx" {
  metadata {
    name      = "nginx"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  spec {
    type     = "ClusterIP"
    selector = local.labels

    port {
      name        = "http"
      port        = 80
      target_port = "http"
    }
  }
}
```

- **ClusterIP** exposes the Service within Kubernetes, not on a public IP.
  Lab 06 shows how to reach it with a local port-forward.
- `port = 80` is the Service port. `target_port = "http"` resolves to the
  named container port in the matching Pods.

## Export the connection details

Create `module/outputs.tf`:

```hcl
output "namespace" {
  description = "Namespace managed by the module."
  value       = kubernetes_namespace_v1.app.metadata[0].name
}

output "service_name" {
  description = "ClusterIP Service name for discovery or port-forwarding."
  value       = kubernetes_service_v1.nginx.metadata[0].name
}

output "service_port" {
  description = "HTTP port exposed by the Service."
  value       = kubernetes_service_v1.nginx.spec[0].port[0].port
}
```

## Check your work

```bash
cd "$MODULES_WORKSPACE/module"
terraform fmt -check
terraform validate
```

Expect valid configuration. Predict what breaks if you rename the container
port without changing the Service's `target_port`. Lab 05 tests that wiring;
Lab 06 writes a caller that reads all three outputs.
