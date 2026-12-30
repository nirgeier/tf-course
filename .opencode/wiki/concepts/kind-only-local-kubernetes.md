---
title: Kind-only local Kubernetes setup
tags: [kubernetes, kind, setup, convention]
sourceRefs: [setup-gcp-terragrunt.sh, course-terragrunt/labs/kubernetes/README.md, course-terragrunt/content/lessons/lesson-06.md]
lastReviewed: 2026-12-30
---

# Kind-only local Kubernetes setup

Minikube was removed from the course. All Kubernetes labs now target a local
`kind` cluster named `tg-course` with node image `kindest/node:v1.37.0`,
context `kind-tg-course`, and a lab-private kubeconfig at
`$LAB_PROJECT/.kube/config`.

Explicit cluster creation command (used in `setup-gcp-terragrunt.sh`, Lab 06
and `course-terragrunt/labs/kubernetes/README.md`):

```bash
kind create cluster --name tg-course --image kindest/node:v1.37.0 \
  --kubeconfig "$LAB_KUBECONFIG" --wait 180s
```

`setup-gcp-terragrunt.sh` installs Terraform 1.13.5, Terragrunt 1.2.4 and
Packer 1.16.3 into `~/.local/bin` (each with pinned SHA256 verification for
linux `amd64`/`arm64`; override with `TERRAFORM_VERSION`,
`TERRAGRUNT_VERSION`, `PACKER_VERSION`), prints all three versions in the
smoke test, extracts the hosted `terragrunt-labs.zip`, persists `LAB_PROJECT`,
`LAB_KUBECONFIG`, `KIND_CLUSTER` and `TG_LAB_KUBE_CONTEXT` in `~/.bashrc`,
then ensures the kind cluster is running: if `tg-course` is listed it exports
the kubeconfig and runs `kubectl get nodes`, otherwise it creates the cluster
with the exact command above. Use `--skip-install` to keep existing
terraform/terragrunt/packer binaries (all three must be on PATH) and
`--skip-kind` to skip the cluster check. Kind requires Docker and at least
2 GB RAM (GCP e2-small or larger, not e2-micro).

Lab 06 uses a simplified `prepare_lab_kubeconfig()` specific to kind (no
subshell, temp file, or multi-cluster tabs):

```bash
prepare_lab_kubeconfig() {
  mkdir -p "$LAB_PROJECT/.kube"
  kind get kubeconfig --name "$KIND_CLUSTER" > "$LAB_KUBECONFIG"
  chmod 600 "$LAB_KUBECONFIG"
  kubectl --kubeconfig "$LAB_KUBECONFIG" --context "$TG_LAB_KUBE_CONTEXT" get nodes
}
```

Lab 06 validation (`terragrunt hcl fmt --check`, `terragrunt stack generate`,
`terragrunt hcl validate --inputs --strict`, `terragrunt stack run plan`) needs
no cluster; only apply, destroy and Service proxy checks do. See
[[concepts/generated-content-never-edit]].
