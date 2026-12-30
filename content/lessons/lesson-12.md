## Terraform CLI docs - `terraform output`

- Docs: [https://developer.hashicorp.com/terraform/cli/commands/output](https://developer.hashicorp.com/terraform/cli/commands/output)

#### Notes

- The `terraform output` command is a convenient way to inspect [outputs](https://developer.hashicorp.com/terraform/language/values/outputs) from your configuration or state file.

## 01. List and read outputs

```sh
terraform output               # all outputs of the current state
terraform output <NAME>        # a single output, raw string if possible
terraform output -json         # all outputs as JSON
terraform output -json <NAME>  # one output as JSON
```

- Outputs are the contract between configurations: other stacks and scripts consume them instead of scraping state.

## 02. Outputs from a saved plan

```sh
terraform plan -out=tfplan
terraform show tfplan          # shows outputs that WILL exist
terraform apply tfplan
terraform output               # shows outputs that DO exist
```

- Before the first apply there is no state, so review planned outputs through the plan file.

## 03. Declaring outputs

```hcl
output "cluster_endpoint" {
  description = "Endpoint for the cluster"
  value       = aws_eks_cluster.main.endpoint
  sensitive   = true   # hides the value from plain output
}
```

  | Command                    | Description                                  |
  | -------------------------- | -------------------------------------------- |
  | `terraform output`         | human-readable listing                       |
  | `terraform output -json`   | JSON listing - ideal for `jq`                |
  | `terraform output -raw`    | just the value, no formatting (script use)   |

## 04. Hands-On

- Add two outputs to the lab configuration, apply, then read them with `terraform output`, `terraform output -json | jq -r 'keys[]'` and `terraform output -raw`.
