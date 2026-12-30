mock_provider "kubernetes" {}

variables {
  namespace = "modules-test"
}

# Plan assertions verify the contract, not live Kubernetes behavior.
run "service_selects_nginx_pods" {
  command = plan

  assert {
    condition     = output.namespace == "modules-test" && output.service_name == "nginx" && output.service_port == 80
    error_message = "The module must expose the namespace and nginx Service on port 80."
  }

  assert {
    condition = (
      kubernetes_deployment_v1.nginx.metadata[0].namespace == output.namespace &&
      kubernetes_service_v1.nginx.metadata[0].namespace == output.namespace &&
      kubernetes_service_v1.nginx.spec[0].selector == kubernetes_deployment_v1.nginx.spec[0].template[0].metadata[0].labels &&
      kubernetes_service_v1.nginx.spec[0].port[0].target_port == kubernetes_deployment_v1.nginx.spec[0].template[0].spec[0].container[0].port[0].name
    )
    error_message = "The Service must target the Deployment's pods and named HTTP port in the same namespace."
  }
}

run "caller_can_scale_nginx" {
  command = plan

  variables {
    replicas = 2
  }

  assert {
    condition     = tonumber(kubernetes_deployment_v1.nginx.spec[0].replicas) == 2
    error_message = "The Deployment must use the caller's replica count."
  }
}

run "reject_invalid_namespace_and_replica_count" {
  command = plan

  variables {
    namespace = "Not_Valid"
    replicas  = 0
  }

  expect_failures = [var.namespace, var.replicas]
}
