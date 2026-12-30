# Terragrunt Course - Hands-On Labs

A standalone companion to the [Terraform Course](../README.md), using the
same layout, lab navigation, copyable commands, and Tasks tab. You can take it
without working through the Terraform course first, but you should know what
`plan`, `apply`, input variables, and state do.

## Open the course

From the repository root, run `./start.sh --rebuild` and open
<http://localhost:3000/course-terragrunt/>. The default Pages build includes
the same route under the deployed Terraform course.

To build and serve just this course, run its start script from anywhere:

```bash
./course-terragrunt/start.sh             # build if needed, serve on :3001
./course-terragrunt/start.sh --rebuild   # always rebuild first
./course-terragrunt/start.sh --watch     # rebuild on every content change
PORT=8082 ./course-terragrunt/start.sh   # use a different port
```

Open <http://localhost:3001/>. The output directory can also be deployed on
its own or at a URL prefix.

## Start the Kubernetes mini-project

Use **Start Kubernetes mini-project** on the homepage or follow the
[complete guide](labs/kubernetes/README.md) in the download. Each step
gives commands and a checkpoint, from the first tool check to a live HTTP
response in all three environments. You can keep the app running or follow
the cleanup steps. No earlier lab is required.

## What you will build

| Chapter | Labs |
| --- | --- |
| Overview | Install Terragrunt, pick Terraform or OpenTofu, and run your first unit |
| Architecture | Trace configuration, source, cache, state, and the run queue |
| Blocks and attributes | Share configuration with `include`, `locals`, `generate`, and `remote_state` |
| Units and modules | Wire separate states together with dependencies, types, and plan-only mocks |
| Stacks | Generate units and compose reusable stacks with `unit`, `stack`, `values`, and `autoinclude` |
| Local Kubernetes | Bootstrap one kind cluster and deploy, verify, update, and destroy dev, staging, and prod |
| Advanced workflows | Filter the DAG, save and review plans, migrate state, scaffold a catalog module, and try advanced HCL recipes |

## Feature coverage

| Try it in the Kubernetes project | Explore separately |
| --- | --- |
| `include`, `locals`, and HCL functions share configuration; `terraform` selects modules, adds arguments and runs a readiness hook | Labs 1-4 explain module sources, typed inputs, path functions, and order-only versus output dependencies |
| `stack`, `unit`, `expansion` and `values` generate six independent deployments | Lab 5 compares implicit and explicit stacks and shows stack includes and generation options |
| `autoinclude`, `dependency` and command-scoped mocks wire apps to namespaces; `remote_state` and `generate` configure state and the provider | Labs 8-9 cover queue filtering, parallelism, saved plans, remote backends, credentials and CI approvals |
| `feature` and `exclude` give a namespace-only preview | Labs 10-11 show runtime errors and retries, catalogs, scaffolding, and the opt-in `values`, `variables`, `outputs`, and `engine` blocks |

Download the lab files from the site or use the [lab directory](labs/).
The first five labs need only Terragrunt 1.2.4 and Terraform 1.5+ or
OpenTofu 1.6+. The Kubernetes labs add Docker, kind, and kubectl. None of
the supplied labs use a cloud account.

## Browser-based exercises

The [Educates workshop](../educates-workshops/README.md) provides a browser
terminal for the basics labs and a walkthrough of the Kubernetes stack
blueprint. It includes a script for building and deploying to a local
Educates cluster.
