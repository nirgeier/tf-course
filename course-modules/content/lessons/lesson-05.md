## Write the test file

Create `module/tests/nginx.tftest.hcl`:

```hcl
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
```

## Run the tests without a cluster

```bash
cd "$MODULES_WORKSPACE/module"
terraform fmt -check -recursive
terraform init -backend=false
terraform validate
terraform test
```

- `fmt` checks formatting. `validate` checks configuration and provider
  schemas. `test` checks whether the module satisfies its contract.
- The test file uses `mock_provider "kubernetes"` and `command = plan`.
  Terraform still downloads the provider for its schema, but the test
  does not need a Kubernetes API or kubeconfig.
- Expect three passing runs:
  - The Namespace, Deployment, and Service align, and the Service targets
    the named HTTP port on the selected Pods.
  - Passing `replicas = 2` sets the desired replica count.
  - Invalid namespace and replica values reach the expected variable errors.

## Practice catching a regression

- Open **Detect a broken Service target** in the [course Tasks tab](../index.html).
  Its solution shows the commands to break and restore the Service in a
  scratch copy, leaving the module you're building intact.
- Tests using mocks do not prove that an image pulls, a Pod becomes ready,
  or an HTTP request succeeds. Lab 06 checks that on a real cluster.
