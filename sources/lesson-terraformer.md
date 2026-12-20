Terraformer (`GoogleCloudPlatform/terraformer`) does the reverse of
`terraform apply`: it reads infrastructure that already exists and generates
the matching `.tf` files and `terraform.tfstate` for it. That is how
brownfield resources come under Terraform management without being
recreated by hand.

```
existing cloud / cluster resources
        |
        v
terraformer import <provider> --resources=<type>
        |
        v
generated/  (HCL files + terraform.tfstate)
        |
        v
review -> terraform init -> terraform plan (expect: no changes)
```

## 01. Install

The lab ships `demo.sh` with the install steps:

```sh
# Choose the providers to bundle
export PROVIDER={all,google,aws,kubernetes}

# Download Terraformer
curl -LO https://github.com/GoogleCloudPlatform/terraformer/releases/download/0.8.21/terraformer-all-darwin-amd64

# Make it executable
chmod +x terraformer-all-darwin-amd64

# Put it on the PATH
mkdir -p /usr/local/bin/terraformer
sudo mv terraformer-all-darwin-amd64 /usr/local/bin/terraformer/

terraformer --version
```

Notes:

- Provider-specific builds exist too (`terraformer-aws`,
  `terraformer-kubernetes`, ...) and are smaller than the `all` bundle.
- The release name embeds the OS and architecture (`darwin-amd64` here) -
  pick the one that matches your machine.

## 02. Import Kubernetes namespaces

The demo imports Kubernetes namespaces:

```sh
terraformer import kubernetes --resources=namespaces
```

Terraformer talks to the same cluster `kubectl` already points at (the
current kubeconfig context), and writes its output under `generated/`:

```
generated/
  kubernetes/
    namespaces/
      namespace.tf
      terraform.tfstate
```

`--resources=` selects the resource types to import; run
`terraformer import kubernetes --resources=namespaces,deployments,services`
to pull more of the cluster in one pass.

## 03. What Terraformer generates

- **HCL files** with every attribute of every resource written as a literal
  value (hardcoded names, ids and settings).
- **`terraform.tfstate`** containing the real resource ids, so Terraform
  believes it already manages them.
- Provider/version scaffolding so `terraform init` can run in the output
  folder.

## 04. After the import

```sh
cd generated/kubernetes/namespaces
terraform init
terraform plan        # expect: No changes
```

Then bring the code up to production quality:

1. **Verify** - a non-empty plan means drift between the generated code and
   the real world (attributes Terraformer could not read, provider version
   skew, or resources that changed during the import).
2. **Protect the state** - move it into a remote backend (lesson 17). It
   contains real resource ids and must never be committed.
3. **Refactor** - replace hardcoded values with variables (lesson 13), split
   the code into modules (lesson 16), delete what you did not mean to
   import.

## 05. Caveats

- Generated code is a snapshot, not a design - treat it as a starting point.
- Coverage depends on the provider plugin; some resources are read-only or
  unsupported.
- The generated Terraform version may be older than your CLI - run
  `terraform fmt` and review warnings after `terraform init`.
- Terraformer needs live credentials with read access to the provider - the
  same permissions you would give `terraform refresh`.
