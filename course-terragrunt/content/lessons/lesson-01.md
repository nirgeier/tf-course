## What Terragrunt does

- Terraform or OpenTofu evaluates `.tf` files and talks to providers.
- Terragrunt decides which root modules to run, what inputs and backend
  configuration to give them, and in what order to run them.
- Terragrunt does not replace the engine or create a second state format.

| Use plain Terraform or OpenTofu when | Add Terragrunt when |
| --- | --- |
| One root module is easy to run and own | Several root modules have distinct owners or lifecycles |
| A handful of input files is enough | You repeat environment layout, provider settings, or backends |
| Module calls inside one state handle all ordering | Independently deployed units need to share outputs |

- Here is the big picture of how those pieces fit together: Terragrunt's architecture, a
  typical repository layout, and how stacks group units and their dependencies.

![Terragrunt big picture - architecture, typical repository structure, stacks of units, and unit dependencies](../assets/terragrunt-big-picture.png)

## Install and check the tools

- Install [Terragrunt 1.2.4](https://github.com/gruntwork-io/terragrunt/releases/tag/v1.2.4)
  for your OS and CPU using the [installation guide](https://docs.terragrunt.com/getting-started/install/).
- You'll also need [Terraform](https://developer.hashicorp.com/terraform/install)
  1.5 or newer, or [OpenTofu](https://opentofu.org/docs/intro/install/) 1.6 or newer.
- Use Bash or a compatible shell.
- Kubernetes tools are only needed starting in Lab 06.

```bash
terragrunt --version
terraform version
export TG_TF_PATH=terraform
```

- For OpenTofu, run `tofu version` and `export TG_TF_PATH=tofu` instead.
- If both engines are installed, select one explicitly and stick with it for
  the same state files.

## Run your first unit

- Download and unzip the lab files, or use `course-terragrunt/labs` in the
  repository.
- Unless otherwise stated, paths in the lessons are relative to that lab
  directory.
- Use a fresh copy for your exercises.

```bash
cd basics/live/dev/service
terragrunt init
terragrunt plan
terragrunt apply
terragrunt output -raw message
```

- The plan should add exactly one `terraform_data` resource.
- Confirm the apply when prompted.
- The output is `Hello from dev`.
- No cloud API is called: `terraform_data` lives only in the unit's local
  state.

## What you just ran

- Open `terragrunt.hcl`: it names a module source and gives it one input.
- The Terraform module at `basics/modules/message/main.tf` declares the
  `message` variable, stores it, and exposes an output with the same name.
- You will use that same module from a second unit later without sharing
  state.

- `plan`, `apply`, and `output` are Terragrunt shortcuts.
- For an explicit invocation, use `terragrunt run -- output -raw message`.
- The `--` separates Terragrunt options from the command and its engine
  arguments.

## Clean up

```bash
terragrunt destroy
terragrunt state list
```

- Confirm the destroy; an empty state list is the goal.
- The local backend can still leave an empty state file and its previous
  backup on disk.
