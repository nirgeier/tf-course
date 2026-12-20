### Preface

- In this tutorial we will be learning how to use terraform variables.
- We will define K8S namespace which will be passed as parameter at runtime

### 01. Getting started

### 01.01. Create the main file

- As before lets define our `main.tf` with the Terraform provider

```hcl
# Add the kubernetes provider
provider "kubernetes" {
  # Set the minikbue context
  # Tell Terraform that we are running our cluster under Minikube.
  config_context_cluster = "minikube"

  # Set the path to the kubeconfig
  config_path = "~/.kube/config"

  # We need to set this port or the import might fail
  # This is the same port as we defined for the proxy
  host = "http://localhost:34567"
}

resource "kubernetes_namespace" "codewizard_namespace" {

}
```

### 01.02. Set the `kubeapi` port

- In order to be able to work with localhost we need to set the `kubeapi` port so terraform will be able to use it.
  ```sh
  # Set the desired port for kubeapi.
  # This port will be set under the kubernetes provider
  kubectl proxy --port=34567 --address='0.0.0.0' --accept-hosts='^.*' &
  ```

### 02. Define variable

- In terraform we have several types of variables

### 02.01. Input variables

- Input variables are usually defined by stating a name, type and a default value
- `type` & `default` are optional
- Lets set the namespace as parameter

```hcl
variable "namespace" {

  # The type is string
  type = string

  # Default value
  default = codewizard
}
```
