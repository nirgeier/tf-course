# Deploy one nginx workload into a namespace owned by a different unit.
# The module declares the required provider; Terragrunt generates the
# provider configuration that points it at the local kind cluster.
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "= 2.38.0"
    }
  }
}

locals {
  # The Deployment selector, Pod template and Service all use these labels.
  # The namespaces keep identical labels in different environments separate.
  labels = { app = "terragrunt-web" }
}

# The ConfigMap projects index.html into nginx's document root. This data is
# intended to be public within the lab and is also recorded in state.
resource "kubernetes_config_map_v1" "page" {
  metadata {
    name      = "web-page"
    namespace = var.namespace
  }

  data = {
    "index.html" = "${var.message}\n"
  }
}

# One Deployment per namespace; the environment-specific input sets replicas.
resource "kubernetes_deployment_v1" "web" {
  metadata {
    name      = "web"
    namespace = var.namespace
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
        annotations = {
          # A message change also changes the Pod template, triggering a
          # rollout instead of relying on when the mounted file refreshes.
          "checksum/page" = sha256(var.message)
        }
      }

      spec {
        container {
          name  = "web"
          image = var.image

          port {
            name           = "http"
            container_port = 80
          }

          # A Pod must serve a successful HTTP response before it is Ready
          # and eligible to receive traffic from the matching Service.
          readiness_probe {
            http_get {
              path = "/"
              port = "http"
            }
          }

          # Small requests help the single-node lab place all six Pods;
          # limits put a ceiling on their CPU and memory consumption.
          resources {
            requests = { cpu = "25m", memory = "32Mi" }
            limits   = { cpu = "100m", memory = "64Mi" }
          }

          volume_mount {
            name       = "page"
            mount_path = "/usr/share/nginx/html"
            read_only  = true
          }
        }

        # Referencing the ConfigMap attribute gives Terraform a dependency
        # on that resource. The volume mount exposes its keys as files.
        volume {
          name = "page"
          config_map {
            name = kubernetes_config_map_v1.page.metadata[0].name
          }
        }
      }
    }
  }
}

# Expose the Pods within the cluster, not on a public host port. Port 80
# forwards to the named http container port on matching Ready Pods.
resource "kubernetes_service_v1" "web" {
  metadata {
    name      = "web"
    namespace = var.namespace
  }

  spec {
    selector = local.labels
    type     = "ClusterIP"

    port {
      name        = "http"
      port        = 80
      target_port = "http"
    }
  }
}

# In-cluster address for this kind lab (which uses the cluster.local domain).
# Use the API proxy or a local port-forward to test from outside the cluster.
output "service_dns" {
  value = "${kubernetes_service_v1.web.metadata[0].name}.${var.namespace}.svc.cluster.local"
}
