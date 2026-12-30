# Terraform lab files

These files support the Terraform lessons. Each example has its own working
directory and prerequisites. Do not run `terraform init` or `terraform apply`
from this directory as though it were one project.

| Reference | What it covers |
| --- | --- |
| [CLI and language examples](cli-and-language.md) | Setup, the Terraform CLI, variables, expressions, workspaces, modules, and data and template fixtures. |
| [Infrastructure examples](infrastructure-examples.md) | Kubernetes, Helm, AWS, Azure, Vault, legacy image builds, state, testing, CI/CD, and the capstone. |
| [Lesson skeletons](../labs-src/README.md) | Smaller references paired with specific lessons; some need to be completed before they can run. |

- Read the related lesson and the example notes before running anything.
  Demos can modify state or cloud resources even when the example only
  teaches one command.
- Run in a fresh copy. Keep state until after cleanup and use a disposable
  cluster or cloud account where required.
- Check the provider target, workspace, and plan before making changes.
  Use fake values for all lab credentials and secrets.
