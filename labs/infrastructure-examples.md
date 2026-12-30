# Terraform infrastructure lab files

Use this guide to find the file each exercise starts from and to distinguish
complete local examples from historical samples and scaffolds. The
[source examples](../labs-src/README.md) cover a subset of these labs.

Start with one lab root in a disposable working directory. Terraform loads
sibling `.tf` files together but does not automatically load a nested directory.
Review the configuration, provider versions, and test files before initializing.
`terraform fmt -check` is a local formatting check; `terraform validate` needs
initialized providers and modules, and `terraform plan` can contact the
configured backend or providers. None of the reading checkpoints below require
deploying infrastructure. Keep state, plans, kubeconfigs, and credentials out
of commits. A sandbox reduces the blast radius, not the bill: check account,
region, and costs before applying, and clean up only resources you own.

## Terraformer

[demo.sh](08-Terraformer/demo.sh) is a historical installation and Kubernetes
namespace import example. It downloads Terraformer 0.8.21 for Intel macOS and
uses `sudo` to move it under `/usr/local/bin/terraformer/` without renaming it
to `terraformer` or adding that directory to `PATH`. The provider assignment
is illustrative; the only import command targets Kubernetes namespaces. Read
rather than run the script as-is. For an adapted exercise, use a compatible
Terraformer binary and Terraform provider, a disposable kind cluster, and a
separate output directory. Check the target kubeconfig and context before
querying a cluster.

**Checkpoint:** Identify what would query the cluster and what would write
generated HCL and state locally. Compare generated namespace names and state
addresses with the chosen lab objects before considering adoption. Importing
is not the same as provisioning; never apply or destroy the generated
configuration just to check it.

## Kubernetes

Use [main.tf](09-Getting-Started-Kubernetes/main.tf) or the equivalent split
root: [provider](09-Getting-Started-Kubernetes/tf-files/01-provider.tf) and
[namespace](09-Getting-Started-Kubernetes/tf-files/02-namespace.tf). Both
forms describe the same `codewizard` namespace, label, and annotation. Use one
form to manage the namespace, not two copies with independent state.

**Checkpoint:** Compare the provider's cluster override (`kind-tf-course`) with
the kubeconfig under `~/.kube/config`. The override is not a complete context
selection; check the user and permissions too. In an existing local kind
cluster with compatible provider versions, a plan for a fresh namespace should
show its metadata. A local kind cluster uses machine resources rather than a
managed Kubernetes service.

## Helm

[main.tf](10-Getting-Started-Helm-Chart/main.tf) combines the split
[providers](10-Getting-Started-Helm-Chart/tf-files/01-provider.tf),
[namespace](10-Getting-Started-Helm-Chart/tf-files/02-namesapce.tf), and
[release](10-Getting-Started-Helm-Chart/tf-files/03-helm-chart.tf). The spelling
of the split namespace filename does not affect Terraform. This lab reuses the
Kubernetes lab's namespace name; start from a separate disposable cluster or
make sure only one Terraform state manages that namespace.

**Checkpoint:** Locate where the release derives its namespace from the
namespace resource; that reference establishes the dependency. The chart at
`./codewizard-helm` is not included: supply a chart with `Chart.yaml` under
that path in the chosen root before validating the release. Check the Helm
provider version against the historical `kubernetes {}` syntax, and check
that Helm's current kubeconfig context and the Kubernetes provider override
target the same cluster. Read the chart for resources, image pulls, and possible
external service charges before deploying outside local kind.

## Packer Docker builds

These three Terraform-course demos use Packer, its Docker plugin, and a running
Docker daemon, not Terraform. Building can pull base images and leave local
images and tags that use disk space. The scripts delete and recreate their
named working directories, so read them or use the checked-in templates in a
disposable copy rather than running the scripts in this checkout. Leave the
checked-in template snapshots and the scripts' embedded output intact.

| Demo script | Checked-in template | Reading checkpoint |
| --- | --- | --- |
| [Basic](11-Packer/01-Basic/demo.sh) | [docker-alpine.pkr.hcl](11-Packer/01-Basic/packer_tutorial/docker-alpine.pkr.hcl) | `commit = true` saves the Alpine build as an image; the template matches what the script writes apart from formatting. |
| [Dockerfile changes](11-Packer/02-Dockerfile/demo.sh) | [docker.pkr.hcl](11-Packer/02-Dockerfile/packer_docker_tutorial/docker.pkr.hcl) | `changes` sets the Ubuntu image's user, working directory, and command. `docker-tag` tags locally, not remotely. The script requires plugin `>= 1.0.1`; the snapshot requires `>= 0.0.7`. |
| [Nginx metadata](11-Packer/03-Nginx/demo.sh) | [docker.pkr.hcl](11-Packer/03-Nginx/packer_docker_tutorial/docker.pkr.hcl) | `EXPOSE`, `CMD`, and other changes set image metadata; they don't install Nginx or publish host ports. The snapshot adds `ENTRYPOINT /var/www/start.sh`, which the script omits and neither example supplies. This is not a runnable Nginx image as checked in. |

## Azure DevOps

This is a historical integration scaffold, not a standalone pipeline installer.
It needs a sandbox Azure subscription and Entra tenant, an existing Azure
DevOps organization/project/repository, a pipeline YAML at the referenced
repository path, an existing service principal, Key Vault, and backend storage.
Match provider schemas to the version constraints before attempting to initialize
a copy. Use least-privilege identities and a separate backend container or key;
check storage, Key Vault, and pipeline usage costs.

| File | What to check |
| --- | --- |
| [terraform.tf](azure-devops/terraform.tf) | Provider constraints and the existing Azure Storage account, container, and key that Terraform would use before planning. |
| [variables.tf](azure-devops/variables.tf) | No `../dev-setup.yml` is shipped. Trace the required settings here and at their consumers: project/repo and branch (`trigger` must be nonempty), pipeline and environment names, vault and service connection names, application and subscription, and backend storage settings. The tenant ID comes from the active Azure client; several values in `pipeline_variables` are secrets, not displayable outputs. |
| [azuread.tf](azure-devops/azuread.tf) | The application lookup feeds the client ID; password creation targets the configured service-principal ID. Confirm the ID type and permissions rather than guessing. |
| [azurestorage.tf](azure-devops/azurestorage.tf) | The storage lookup and blob SAS are separate from initializing the backend. Inspect the SAS's permissions and two-year expiry; use narrower, shorter-lived access for a real deployment. |
| [azurekeyvault.tf](azure-devops/azurekeyvault.tf) | The vault is looked up, not created. Each key in `pipeline_variables` is a proposed secret, and its value can persist in Terraform state. |
| [azuredevops.tf](azure-devops/azuredevops.tf) | Check the organization URL, project, repo, branch, YAML path, allowed access to the variable group, and the scheduled and YAML triggers. The empty PAT is a placeholder; use provider-supported credentials, not a plaintext token in the file. |

## Capstone and environments

The [capstone module calls](capstone/main.tf) and
[bootstrap template](capstone/user_data.tftpl) are byte-for-byte matches of the
[environments module calls](environments/main.tf) and
[environments bootstrap template](environments/user_data.tftpl) and the
[capstone source examples](../labs-src/README.md#capstone). The environment copy
does not switch accounts, select dev/prod, or define separate backends.

**Checkpoint:** Sketch networking → security → database → app, then trace
each commented input to the preceding module's output. The `./modules/*`
directories are absent, so implement their contracts in a separate root before
initializing. The shell template is literal input to Terraform's
`templatefile()`: supply `db_endpoint`, never credentials. It sketches
installing MySQL and Node.js tooling, cloning an app, and starting `app`, but it
assumes a compatible `yum`-based machine, network access, Git, an app layout, and
an existing systemd unit. The repository does not provide the unit. A completed
exercise needs to verify app startup and private database connectivity, not
just template rendering. A deployed app/database and networking can incur
ongoing charges; use a sandbox and distinct state and inputs for each
environment.

## GitHub Actions pipeline

[terraform.yml](cicd/terraform.yml) is a standalone workflow example, not an
active workflow at this path. It matches the
[source copy](../labs-src/cicd/terraform.yml). The pull request job checks
formatting, initializes and validates the root, then posts rendered plan text.
The push-to-`main` job initializes and applies with `-auto-approve`; it doesn't
apply the saved PR plan.

**Checkpoint:** Follow the two trigger branches, permissions, and working
directory from checkout through plan/apply. Before adopting a copy, configure
the Terraform working directory, inputs, remote state, and an appropriate
OIDC trust and credential step for any AWS access; `id-token: write` alone is
not an AWS login. Keep sensitive plan text out of PR comments and restrict
fork/untrusted changes, use an isolated account, and put an approval gate
in front of any real apply. A pushed workflow could start provisioning and
incur charges.

## Drift and testing

- [Drift main.tf](drift/main.tf) uses Terraform 1.5+ and the `local` provider to
  manage `drift-demo-0.txt` and `drift-demo-1.txt` under the working directory,
  with no cloud account. In a disposable copy, compare a normal plan after
  changing one file with a refresh-only plan: a normal plan proposes
  reconciling infrastructure with configuration; refresh-only reconciles the
  state snapshot, not the file on disk.
- [Drift deploy.tftest.hcl](drift/deploy.tftest.hcl) is a test scaffold, not a
  passing test for that root. It targets `local_file.demo`, `number_of_files`,
  and `file_count`, and compares the last to the string `"3"`. None of those
  addresses are defined by the drift root. Keep it out of an isolated
  drift-only copy and use the testing lab for the complete exercise.
- [Testing main.tf](testing/main.tf) defines a bounded `number_of_files`
  variable, local test files, and the numeric `file_count`.
  [Testing deploy.tftest.hcl](testing/deploy.tftest.hcl) uses Terraform 1.6+
  to check the default count of two and the rejected zero count in plan runs.
  Its apply run checks the explicit count of three and writes `test-demo-*.txt`
  under the working directory. Use a disposable directory without files at
  those paths, initialize the local provider, and check that test cleanup
  removed the files. No cloud service is needed.

## Remote state and S3 bootstrap

Treat these as separate legacy examples. The bootstrap root should have its
own state; a workload root cannot initialize against an S3 bucket or lock
table that does not exist. Use a sandbox AWS account, globally unique bucket
names, a separate state key for each workload, and non-hardcoded credentials.
Budget for storage and retained versions, requests, DynamoDB, and any KMS
usage. Do not point these files at shared state.

| File | What to check |
| --- | --- |
| [Remote state backend](remote-state/backend.tf) | This is an active historical S3 backend configuration, not a bucket/table creator. Check the `bucket`, `key`, `region`, and legacy DynamoDB lock table against the intended sandbox. |
| [Remote state provider](remote-state/provider.tf) and [variables](remote-state/variables.tf) | The old AWS provider pin and string-style map type may need updating in a copy for modern Terraform. Only the region is used by the shown provider; do not put credentials in the unused key variables or assume the sample AMI values are valid. |
| [Workload S3 bucket](remote-state/aws-remote-state-example.tf) | This creates a different bucket, not the backend bucket. It has no `terraform_remote_state` data source despite the filename. Check name uniqueness and the legacy ACL syntax. |
| [S3 bootstrap resources](s3-backend/backend.tf) | The backend stanza is commented out. Trace the bucket's versioning, KMS encryption, public-access block, cross-account policy placeholder, and DynamoDB `LockID` table. The commented table name doesn't match the table resource; `force_destroy` can erase all object versions, including state. Don't enable the stanza or use its embedded credential placeholders as-is. |
| [S3 bootstrap module call](s3-backend/main.tf) and [globals example](s3-backend/backend-s3/modules/globals/vars.tf) | The module actually lives under `backend-s3/modules/globals/`, not `./modules/globals`. Its file declares outputs, not inputs. Sample keys, AMI, instance type, and key pair are not a real configuration. |
| [S3 bootstrap provider](s3-backend/provider.tf) | The AWS provider is pinned to 4.27.0 and wired to the unresolved module's outputs. Review compatibility for the bucket settings and credential chain in a sandbox copy. |
| [S3 bootstrap locals](s3-backend/locals.tf) and [outputs](s3-backend/outputs.tf) | The locals illustrate name composition but are unused. The example outputs are disabled and their addresses don't match the active labels; verify addresses before enabling adapted outputs. |

## Vault

Each exercise is a separate Terraform 1.11+ root using Vault provider 5.x.
Use an isolated local Vault dev server with disposable data and only dummy
credentials. Match `vault_address` and the CLI's `VAULT_ADDR`, and pass the
dev token through `VAULT_TOKEN`. A localhost dev server is not a production
setup. Keep plans, state, logs, and terminal history private; `sensitive`
alone doesn't keep a value out of state. The examples use ephemeral values
and write-only arguments for secret payloads.

| Root | Reading checkpoint |
| --- | --- |
| [Static secrets](vault/01-static-secrets/main.tf) | Trace the ephemeral `app_api_key` to the KV v2 write-only field and the read to the same mount. Verify `secret_path` and version metadata rather than the secret; increase `data_json_wo_version` when rotating a value in an adapted copy. |
| [Auth and policy](vault/02-auth-and-policy/main.tf) | Trace userpass login to the aliased Vault provider and its KV read/list policy. Compare allowed data/metadata paths with a path outside the mount and with a write operation. The example uses dummy passwords and creates the user and its auth mount in the same root; check provider initialization order in a fresh sandbox. |
| [Dynamic secrets](vault/03-dynamic-secrets/main.tf) | An isolated PostgreSQL instance reachable from Vault is also required. `localhost:5432` is relative to the Vault server, and any local Docker port mapping should be restricted to loopback. Read the `app` role's grant and 600-second default/3,600-second max lease. Check lease creation and revocation without saving the generated credentials. Vault substitutes the connection and SQL placeholders; leave the literal templates intact. |
