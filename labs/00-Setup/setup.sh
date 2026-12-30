#!/bin/bash

# Linux amd64 bootstrap for the Kubernetes labs; requires Docker and sudo access.
# Install Terraform separately before working through the labs.

# Interactive Terraform
# https://developer.hashicorp.com/terraform/tutorials/aws-get-started/install-cli


# Echo commands for debbuging mode
set -x

# Install kind and kubectl
curl -fsSL -o kind \
  https://kind.sigs.k8s.io/dl/v0.33.0/kind-linux-amd64 \
  && chmod +x kind \
  && sudo install -m 0755 kind /usr/local/bin/kind

curl -fsSL -o kubectl \
  https://dl.k8s.io/release/v1.37.0/bin/linux/amd64/kubectl \
  && chmod +x kubectl \
  && sudo install -m 0755 kubectl /usr/local/bin/kubectl

# Create the local cluster used by the Kubernetes labs
kind create cluster --name tf-course --image kindest/node:v1.37.0

# Install helm
curl -fsSL -o get_helm.sh \
  https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 \
  && chmod 700 get_helm.sh \
  && ./get_helm.sh
