## Terraform docs - data sources

- Docs: [https://developer.hashicorp.com/terraform/language/data-sources](https://developer.hashicorp.com/terraform/language/data-sources)

#### Notes

- A **data source** lets Terraform fetch information from a provider (or another part of your stack) *without managing it* - the resource stays where it is, Terraform just reads it.
- Data sources answer questions like "which is the latest Ubuntu AMI?", "what is the ID of the VPC that already exists?", "what endpoint did the other stack export?".

## 01. Anatomy of a data block

```hcl
data "aws_ami" "ubuntu" {          # data "<provider>_<type>" "<label>"
  most_recent = true

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
  owners = ["099720109477"]       # Canonical's AWS account
}

resource "aws_instance" "web" {
  ami           = data.aws_ami.ubuntu.id    # reference: data.<type>.<label>.<attr>
  instance_type = "t3.micro"
}
```

- The reference form is always `data.<TYPE>.<LABEL>.<ATTRIBUTE>` - the label is *your* name for the block, not the provider's.
- A data block never creates, changes or destroys anything: `terraform plan` shows it as "read", never as "+ create".

## 02. Meta-arguments: count, for_each, depends_on, provider

- Data sources support the same loop and wiring meta-arguments as resources:

```hcl
data "aws_subnet" "private" {
  for_each = toset(var.azs)          # one read per availability zone
  filter {
    name   = "cidr-block"
    values = [var.private_cidrs[each.key]]
  }
}

data "kubernetes_service" "api" {
  provider = kubernetes.staging      # read through a specific provider config
  metadata { name = "api" }
}

data "aws_ami" "latest" {
  depends_on = [null_resource.wait]  # read only after something else finished
  most_recent = true
}
```

- `count` / `for_each` on data: index with `data.aws_subnet.private["us-east-1a"].id`.
- `provider`: read through a non-default provider instance (regions, aliases, contexts).
- `depends_on`: force the read to happen after another step - useful when the data depends on state that does not exist until a resource or external process finishes.

## 03. The data sources you will use most

  | Data source                  | Typical question                                  |
  | ---------------------------- | ------------------------------------------------- |
  | `aws_ami`                    | which AMI image should I launch?                  |
  | `aws_vpc` / `aws_subnet`     | IDs/CIDRs of an existing network                  |
  | `aws_security_group`        | ID of an existing security group                  |
  | `aws_caller_identity`       | who am I? (account ID for ARNs)                   |
  | `aws_region`                | the provider's current region                     |
  | `kubernetes_namespace` / `kubernetes_service` | look up cluster objects         |
  | `terraform_remote_state`    | outputs exported by another stack                 |
  | `local_file` / `local`      | read a local file / evaluate local values         |
  | `http`                      | fetch JSON or text from a URL                     |
  | `external`                  | ask an external program for data                  |
  | `archive_file`              | zip a directory and use its hash                  |
  | `dns`                       | resolve DNS records                               |
  | `random_pet` / `random_id`  | generate stable names / IDs                       |

## 04. terraform_remote_state - the glue between stacks

- The most important data source in multi-stack setups: read another stack's **outputs** directly from its backend.

```hcl
data "terraform_remote_state" "network" {
  backend = "s3"
  config = {
    bucket = "my-tfstate-bucket"
    key    = "network/terraform.tfstate"
    region = "us-east-1"
  }
}

resource "aws_instance" "app" {
  subnet_id = data.terraform_remote_state.network.outputs.public_subnet_id
}
```

- This is how a "network" stack and an "app" stack share information without hard-coded IDs - see the Remote State lab for the backend side.

## 05. External and HTTP data

```hcl
data "http" "whoami" {
  url = "https://checkip.amazonaws.com"
}

data "external" "git_commit" {        # runs a local program, reads its JSON
  program = ["bash", "-c", "git rev-parse HEAD | jq -R '{sha: .}'"]
}

resource "aws_instance" "web" {
  user_data = templatefile("init.sh.tftpl", {
    public_ip = chomp(data.http.whoami.response_body)
    commit    = data.external.git_commit.result.sha
  })
}
```

- `data.http` fetches URLs (JSON via `response_body`, `jsondecode` as needed); `data.external` bridges to any command that prints JSON.

## 06. When to use data vs variables vs resources

  | Situation                              | Use                          |
  | -------------------------------------- | ---------------------------- |
  | Value already exists in the cloud/cluster | `data` source            |
  | Value chosen by the operator           | `variable`                   |
  | Value Terraform must create or own     | `resource`                   |
  | Value exported by another stack        | `terraform_remote_state` data |
  | Value from a file or URL               | `local_file` / `http` data   |

- Rule: if you would `terraform import` it, it is probably a `data` source instead - import manages the resource, data just reads it.

## 07. Pitfalls

- **Data is read at plan time.** If the underlying thing changes afterwards, the plan keeps the old value until you re-plan (`terraform plan -refresh=true` or a plain re-plan).
- **Reads cost API calls and time** - on big estates prefer filters that narrow results, and avoid re-reading the same data in loops when a `for_each` map would do.
- **Missing resources produce errors, not empty values** - a data block whose filter matches nothing fails the plan with a clear message; that is the safe failure mode.
- **Data never appears in state as managed** - `terraform state list` will not show it; deleting the external thing breaks your next plan, not your apply.
- **Sensitive attributes**: mark outputs that carry secrets with `sensitive = true` as usual - data does not change that.

## 08. Hands-On

- 1.
- In your sandbox, look up an existing resource with a data source (an AMI, an existing VPC,
  or a Kubernetes namespace).
- 2.
- Reference it from a `resource` block and apply - confirm the plan shows "read", not "create",
  for the data block.
- 3.
- Re-run the plan after the external value changes and observe the stale-read behaviour;
  re-plan to see it update.
- 4.
- Read another stack's outputs with `terraform_remote_state` and wire one value through.
- 5.
- Fetch a URL with `data.http` and use the value in a `templatefile`.
