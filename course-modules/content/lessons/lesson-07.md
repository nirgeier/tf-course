## Write the module README

Create `module/README.md` with the following content. The Registry uses
the README from the released repository to document the module.

```markdown
# Kubernetes nginx Terraform module

Creates a dedicated Kubernetes Namespace, an nginx Deployment, and a
ClusterIP Service. Use a separate namespace for each call. The module
manages the namespace; destroying it also deletes objects other tools put there.

## Usage

The caller configures the Kubernetes provider. From `examples/kind/` the
local source path is `../..`:

    module "web" {
      source    = "../.."
      namespace = "modules-web"
      replicas  = 1
    }

For a published copy, use the exact Registry source and add a module
`version` constraint to the caller. There is no cluster or provider
configuration inside this child module.

## Requirements

| Dependency | Version |
| --- | --- |
| Terraform | 1.7 or newer |
| `hashicorp/kubernetes` | At least 2.38.0, below 3.0.0 |
| Kubernetes | Reachable by the caller, with permission to manage namespaces, Deployments, and Services |

## Inputs

| Input | Type | Default | Notes |
| --- | --- | --- | --- |
| `namespace` | `string` | required | A new namespace using 1-63 lowercase letters, digits, or hyphens; must start and end with a letter or digit. |
| `replicas` | `number` | `1` | A positive whole number of nginx Pods. |
| `image` | `string` | `nginx:alpine` | An nginx-compatible image serving HTTP on port 80. Use a digest to pin the image for reproducible releases. |

## Outputs

| Output | Description |
| --- | --- |
| `namespace` | Namespace owned by the module |
| `service_name` | Name of the Service in that namespace |
| `service_port` | Port on the Service, independent of how you reach it locally |

## File guide and verification

| File | Purpose |
| --- | --- |
| [`versions.tf`](versions.tf) | Terraform and provider compatibility |
| [`variables.tf`](variables.tf) | Caller inputs, defaults, and validation |
| [`main.tf`](main.tf) | Resources and selector, namespace, and port wiring |
| [`outputs.tf`](outputs.tf) | Stable values available to callers |
| [`tests/nginx.tftest.hcl`](tests/nginx.tftest.hcl) | Mocked tests for wiring, scaling, and invalid input |
| [`examples/kind/main.tf`](examples/kind/main.tf) | Runnable root that configures the provider, calls the module, and exposes its outputs |

From this directory, run `terraform init -backend=false` and `terraform test`.
The tests run without a cluster. To verify a real deployment, use
`examples/kind/` with a disposable cluster, wait for the rollout, then
port-forward the Service and confirm it returns `Welcome to nginx!`.
```

## Prepare the public module repository

- Completing this lab publishes source code publicly. Use a GitHub account
  and namespace you control. For internal modules, use your organization's
  private registry instead.
- Install [Git](https://git-scm.com/install/) and
  [set up GitHub authentication for Git](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/about-authentication-to-github).
  Open [GitHub's new repository form](https://github.com/new). Create a
  **public** repository named `terraform-kubernetes-nginx`; leave README,
  `.gitignore`, and license initialization off so the repository is empty.
  Use a one-sentence description, for example:
  `Creates an nginx Deployment and ClusterIP Service in a dedicated namespace.`
- The public Registry reads the repository root. Do not publish the entire
  course checkout or put the module's `.tf` files under an extra `module/`
  directory in the new repository.

Copy only the files you created in Labs 01-07 into a new release directory.
Do not copy local state, the `.kube/` directory, or credentials:

```bash
cd "$MODULES_WORKSPACE"
git --version
RELEASE_DIR=$(mktemp -d)
mkdir -p "$RELEASE_DIR/tests" "$RELEASE_DIR/examples/kind"
cp module/main.tf module/variables.tf module/outputs.tf module/versions.tf \
  module/README.md "$RELEASE_DIR/"
cp module/tests/nginx.tftest.hcl "$RELEASE_DIR/tests/"
cp module/examples/kind/main.tf "$RELEASE_DIR/examples/kind/"
cp .gitignore "$RELEASE_DIR/"
cd "$RELEASE_DIR"
terraform fmt -check -recursive
terraform init -backend=false
terraform test
printf 'Release directory: %s\n' "$RELEASE_DIR"
```

## Tag the first release

Replace `YOUR_GITHUB_OWNER` with the owner of the public repository you
created. Review `git status --short` before committing; do not include
state, credentials, kubeconfig, provider caches, or saved plans.

```bash
cd "$RELEASE_DIR"
git init -b main
git add .gitignore README.md main.tf variables.tf outputs.tf versions.tf tests examples
git status --short
git diff --cached --stat
```

The eight staged files should be the four child `.tf` files, `.gitignore`,
`README.md`, the test file, and `examples/kind/main.tf`. Stop and investigate
if anything else is staged. If Git needs your identity, set it for this
release repository only. Replace both example values:

```bash
git config user.name "Your Name"
git config user.email "YOUR_GIT_EMAIL"
```

Commit and publish the reviewed files:

```bash
GITHUB_OWNER="YOUR_GITHUB_OWNER"
git commit -m "Release Kubernetes nginx module"
git remote add origin "https://github.com/$GITHUB_OWNER/terraform-kubernetes-nginx.git"
git tag -a v1.0.0 -m "First tested module release"
git push -u origin main
git push origin v1.0.0
git ls-remote --tags origin refs/tags/v1.0.0
```

- A semantic-version tag tells the Registry which source revision to install.
  A GitHub Releases page is optional; it is not a substitute for the tag.
- Don't move or overwrite an already published tag. Fixes get a new version.

## Publish and verify the Registry page

1. Sign in at the [Terraform Registry](https://registry.terraform.io/) with GitHub.
2. Choose **Upload → Module**, select `terraform-kubernetes-nginx`, and
   choose **Publish Module**.
3. Check that version `1.0.0` is listed, that the three inputs and three outputs
   match the module README, and that the example is visible.
4. Copy the exact Registry source address to use in Lab 08. It normally has
   the form `YOUR_GITHUB_OWNER/nginx/kubernetes`.

- If the repository does not appear, check its visibility, name, access,
  and that the tag is on GitHub, not just in your local Git repo.
- Future semantic-version tags are detected through the Registry's GitHub
  webhook. Use **Manage Module → Resync Module** only if a pushed tag doesn't
  appear after allowing time for ingestion.
- Reference: [HashiCorp's module publishing requirements](https://developer.hashicorp.com/terraform/registry/modules/publish).
