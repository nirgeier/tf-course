## `templatefile` function

- The `templatefile()` function accepts couple of inputs:
- A template file (\*.tftpl)
- Variable - which could be a list or map.

## File provisioned

- File provisioners provide a way to **copy** the files from the machine where Terraform code executes to the target resource.

- The source attribute specifies the file’s source path on the host machine, and the destination attribute specifies the desired path where the file needs to be copied on target.

### Helpers

- `jsonencode` and `yamlencode` functions

---

## 04. Template directives: loops and conditionals

- `templatefile()` is more than `${...}` interpolation - templates support directives for looping and
  branching:

```
%{ for env, ip in hosts ~}
${env} - ${ip}
%{ endfor ~}

%{ if length(hosts) > 0 }
...non-empty case...
%{ endif }
```

- The `~` strip marker trims the whitespace and newline around the directive, which is how
  you get clean output without blank lines between entries.

## 05. templatefile with variables

- `templatefile(path, vars)` - every `${name}` in the template resolves against the `vars` map:

- `template.tpl`:

```
%{for env, ip in yaml_data~}
${env} - ${ip}
%{endfor~}
```

- `main.tf`:

```hcl
locals {
  yaml_data = yamldecode(file("${path.module}/input.yaml"))
}

output "rendered" {
  value = templatefile("${path.module}/template.tpl",
    { yaml_data = local.yaml_data })
}
```

## 06. yamldecode / jsondecode + templatefile

- `labs/yaml-template` is the full sample: `input.yaml` holds environment addresses, `template.tpl` loops over them, and `main.tf`
  renders it:

- `input.yaml`:

```yaml
dev: "10.10.10.10"
stg: "10.10.10.20"
prod: "10.10.10.30"
```

```hcl
locals {
  yaml_file     = "input.yaml"
  template_file = "template.tpl"
  output_file   = "output.txt"
  yaml_data     = yamldecode(file("./${local.yaml_file}"))
}

resource "local_file" "debugger" {
  content = <<-EOT
    %{for env, ip in local.yaml_data~}
    ${env} - ${ip}
    %{endfor~}
  EOT
  filename = local.output_file
}
```

- The same pattern works for JSON with `jsondecode(file(...))`, and `jsonencode` / `yamlencode` go the other direction (HCL
  value -> JSON/YAML string).
- That is how Terraform feeds structured config into user_data scripts, Kubernetes manifests
  and pipeline files.

## 07. local_file and a variable trap

- `local_file` writes a string to disk - handy for inspecting rendered templates:

```hcl
resource "local_file" "output" {
  content  = templatefile("${path.module}/template.tpl", { yaml_data = local.yaml_data })
  filename = "${path.module}/output.txt"
}
```

- `labs/write-local-file` shows a trap worth remembering:

```hcl
variable "file_name" {
  type    = string
  default = "${path.module}/my_file.txt"   # Does this work?
}
```

- It does not - `terraform plan` fails with:

```
Error: Variables not allowed
  on main.tf line 3, in variable "file_name":
   3:   default = "${path.module}/my_file.txt"
Variables may not be used here.
```

- `path.module` (and `path.root`, `path.cwd`) are only available inside module expressions, not in variable
  defaults.
- Declare the variable without a default and set it at the resource, or use a `locals` block:

```hcl
variable "file_name" {
  type = string
}

resource "local_file" "example" {
  content  = "Hello, World!"
  filename = "${path.module}/my_file.txt"
}
```
