- This lab sets up everything you need for the rest of the course: Terraform itself, plus a
  local Kubernetes toolchain (kind, kubectl, Helm) that the later labs use as a provider
  target - no cloud account required.

---

## What is Terraform?

- IaC - **I**nfrastructure **A**s **C**ode.
- Open source tool by HashiCorp.
- Declarative language - you define **what** you want and Terraform figures out **how** to get there.
- Terraform is mainly for infrastructure (IaC) and is based upon modules.

### Key Features

- **Infrastructure as Code** - infrastructure is described using a high-level configuration
  syntax with HCL files.
- Since HCL files are text, they can be stored in SCM (Git), shared, reused and versioned.
- **Execution Plans** - `terraform plan` generates an execution plan (JSON).
- It calculates the difference between the current state and the desired state and describes
  exactly what Terraform will change, and in what order.
- **Resource Graph** - Terraform builds a graph of all your resources and
  executes changes to non-dependent resources in parallel.
  `terraform graph` outputs a DOT file you can render:

  ```sh
  # macOS
  brew install graphviz
  # Linux
  sudo apt-get install graphviz

  terraform graph | dot -Tsvg > graph.svg
  ```

- **Automation** - many changes can be made to definitions without writing
  additional code; common actions can be scripted.

- Here is the big picture of how those pieces fit together: Terraform's CLI workflow, a
  typical repository layout, core HCL blocks, and how the course builds up.

![Terraform big picture - core workflow, typical repository layout, key HCL blocks, and course progression](../assets/terraform-big-picture.png)

---

## 01. Install

### 01.01. Install kind and kubectl

```sh
curl -fsSL -o kind \
  https://kind.sigs.k8s.io/dl/v0.33.0/kind-linux-amd64 \
  && chmod +x kind \
  && sudo install -m 0755 kind /usr/local/bin/kind

curl -fsSL -o kubectl \
  https://dl.k8s.io/release/v1.37.0/bin/linux/amd64/kubectl \
  && chmod +x kubectl \
  && sudo install -m 0755 kubectl /usr/local/bin/kubectl
```

### 01.02. Install helm

```sh
# Install helm
curl -fsSL -o get_helm.sh \
  https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 \
  && chmod 700 get_helm.sh \
  && ./get_helm.sh
```

### 01.03. Install Terraform

- Install Terraform for your OS as described in the official docs:
  <https://developer.hashicorp.com/terraform/tutorials/aws-get-started/install-cli>.

- On macOS the fastest route is a package manager:

```sh
brew tap hashicorp/tap
brew install hashicorp/tap/terraform
```

### 01.04. The automated installer

- The full interactive installation (kind + kubectl + helm + Terraform) is scripted:

```sh
./labs/00-Setup/setup.sh
```

---

## 02. Verify installation

```sh
# check kind
kind version
kind get clusters

# check kubectl
kubectl version --client

# Check helm
helm version

# Check kubectl
kubectl

# Check terraform
terraform version
```

- Start the local cluster used by the Kubernetes labs later in the course:

```sh
kind create cluster --name tf-course --image kindest/node:v1.37.0
```

> **Tip**
> If you are working in a Google Cloud Shell session, all of the tools are
> **pre-installed** - skip the installation steps and jump straight to
> verification.
