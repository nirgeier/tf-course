## Terragrunt docs - DRY infrastructure at scale

- Docs: [https://grunt.io](https://grunt.io) and [https://terragrunt.gruntwork.io/docs](https://terragrunt.gruntwork.io/docs)

#### Notes

- **Terragrunt** is a thin wrapper around Terraform that solves the "same backend, same provider block, copy-pasted across 20 environments" problem.
- One rule: Terragrunt code lives in `terragrunt.hcl` files *next to* (or instead of) `.tf` files; the Terraform underneath is unchanged.

## 01. The problem Terragrunt solves

- Without it, every environment directory repeats:

```hcl
# copy-pasted in dev/, staging/, prod/ ... - 20 times
terraform {
  backend "s3" {
    bucket = "tf-state"
    key    = "???"        # differs per env
    region = "us-east-1"
  }
}
```

- With Terragrunt, the backend (and everything else common) is written **once** and
  inherited:

```hcl
# terragrunt.hcl - the only file each env needs
include "root" {
  path = find_in_parent_folders()
}

inputs = {
  instance_count = 2
}
```

## 02. The root file: find_in_parent_folders()

```hcl
# root terragrunt.hcl - inherited by every environment
remote_state {
  backend = "s3"
  config = {
    bucket         = "tf-state-bucket"
    key            = "${path_relative_to_include()}/terraform.tfstate"
    region         = "us-east-1"
    use_lockfile   = true
  }
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOF
provider "aws" {
  region = "us-east-1"
}
EOF
}

inputs = {
  env = "default"
}
```

- `path_relative_to_include()` makes each env's state key unique automatically (`dev/terraform.tfstate`, `prod/terraform.tfstate`, ...).
- `generate` writes files (like the provider block) into the working directory on every `terragrunt` run - they are build artifacts, never hand-edited.

## 03. Directory layout

```text
infra/
├── terragrunt.hcl          # root: backend + provider + defaults
├── live/
│   ├── dev/
│   │   ├── network/
│   │   │   └── terragrunt.hcl
│   │   └── app/
│   │       └── terragrunt.hcl
│   └── prod/
│       ├── network/
│       └── app/
└── modules/
    ├── network/
    └── app/
```

- `live/` holds thin environment wrappers; `modules/` holds the real Terraform.
- The two never mix.

## 04. Wiring a module from an environment

```hcl
# live/dev/network/terragrunt.hcl
include "root" {
  path = find_in_parent_folders()
}

terraform {
  source = "../../../modules/network"
}

inputs = {
  vpc_cidr = "10.0.0.0/16"
  azs      = ["us-east-1a", "us-east-1b"]
}
```

- `inputs` maps 1:1 onto the module's `variable` blocks - no `tfvars` files needed.
- Outputs of one unit can feed another with `dependency` blocks (section 06).

## 05. Running it - the commands that matter

```sh
cd live/dev/network
terragrunt init
terragrunt plan
terragrunt apply

# the superpower - every unit under the current directory, in dependency order:
cd live/dev
terragrunt run-all plan
terragrunt run-all apply
```

- `run-all` walks the tree, computes the dependency graph, and runs init/plan/apply per unit - one command for a whole environment.
- Every normal Terraform command has a Terragrunt twin; add flags after `--` to pass them through: `terragrunt plan -- -var x=1`.

## 06. dependency - outputs between units

```hcl
# live/dev/app/terragrunt.hcl
dependency "network" {
  config_path = "../network"
}

inputs = {
  vpc_id     = dependency.network.outputs.vpc_id
  subnet_ids = dependency.network.outputs.private_subnet_ids
}
```

- Terragrunt reads the dependency's state, exposes its outputs, and plans the app **after** the network - ordering and wiring without hard-coded IDs.
- `mock = true` on a dependency lets you plan the app without the dependency existing yet.

## 07. Terragrunt vs plain Terraform workspaces

  | Need                              | Workspaces        | Terragrunt               |
  | --------------------------------- | ----------------- | ------------------------ |
  | Same code, tiny config differences | good fit        | overkill                 |
  | Different code per environment    | awkward           | built for it             |
  | Per-env state isolation           | yes               | yes (better: per-path)   |
  | Many units with dependencies      | no                | `run-all` + `dependency` |
  | Reviewable environment definitions | no              | yes - HCL in the repo    |

- Rule of thumb: workspaces for *one* stack's dev/prod toggle; Terragrunt when you have *many* stacks and environments.

## 08. Hands-On

- 1.
- Create the root `terragrunt.hcl` with a local backend (`remote_state` backend = "local" works for the drill).
- 2.
- Add a `live/dev` unit wrapping a small module from the course (network or S3 lab).
- 3. `terragrunt init && terragrunt apply`, then inspect the generated state key.
- 4.
- Add a second unit with a `dependency` on the first and apply with `terragrunt run-all apply`.
