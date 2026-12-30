## Terraform CLI docs - `terraform console`

- Docs: [https://developer.hashicorp.com/terraform/cli/commands/console](https://developer.hashicorp.com/terraform/cli/commands/console)

#### Notes

- The `terraform console` command provides a no-write REPL (read-eval-print loop) for evaluating expressions.
- Nothing you type can change anything: the console is a **read-only** window into your
  configuration, variables, locals and state.
- That makes it the safest place to test an expression before it goes into a `.tf` file.

## 01. Starting and leaving the console

```sh
terraform console                 # REPL on the current working directory
terraform console -state=remote   # (older syntax) pick state explicitly
```

- Inside the REPL:

  | Key / command     | Action                                        |
  | ----------------- | --------------------------------------------- |
  | `exit` or `Ctrl-D`| leave the console                             |
  | `Ctrl-C`          | cancel the current line (console stays open)  |
  | `Up/Down arrows`  | recall previous expressions                   |
  | any expression    | evaluated and printed                         |

- The console runs in the directory whose configuration you want to inspect - like `init`/`plan`, it does nothing in an empty directory.
- Multi-line expressions: finish the line with an open bracket or comma and the console keeps reading.

## 02. The playground - language basics

```sh
terraform console
> "Hello, ${upper("terraform")}!"     # "Hello, TERRAFORM!"
> true ? "prod" : "dev"               # "prod"
> [for i in [1, 2, 3] : i * 10]       # [10, 20, 30]
> { for k, v in { a = 1, b = 2 } : k => v * 100 }   # { a = 100, b = 200 }
> { env = "dev" }["env"]              # "dev"
> join(", ", ["a", "b", "c"])         # "a, b, c"
> length([1, 2, 3])                   # 3
> merge({ a = 1 }, { b = 2 })        # { a = 1, b = 2 }
> exit
```

- Every HCL construct from the Functions lab can be tried here first - interpolation, conditionals, `for` expressions, splat, `can()`/`try()` - before you commit it to configuration.

## 03. Your variables and locals

```sh
terraform console
> var.instance_count                  # a declared variable
> var.region                          # another one
> local.name_prefix                   # a local value
> var.instance_type                   # whatever the variable resolves to
```

- The console resolves variables exactly as `plan` would: variable defaults, `tfvars` files in the directory, and environment variables of the form `TF_VAR_<name>` all apply.
- Try `TF_VAR_instance_count=5 terraform console` and watch `var.instance_count` change - the fastest way to understand `TF_VAR_*` overrides.

## 04. Inspecting state from the REPL

```sh
terraform console
> aws_instance.web.id                       # one attribute of a managed resource
> kubernetes_namespace.codewizard.metadata  # nested attributes are objects
> terraform_state                           # the whole state object, browsable
> terraform_state.resources                 # list of managed resources
```

- `terraform_state` is the full state as an HCL-shaped value: you can `keys()`, index into `resources`, and find the exact attribute path you need for a reference.
- Useful when writing `depends_on`-free references or debugging "why is this attribute null?".

## 05. Debugging count / for_each keys

- The most common console session: figuring out what keys a loop produces before writing the resource.

```sh
> var.subnets                              # the input map/list
> [for s in var.subnets : s.cidr]           # a projection
> { for s in var.subnets : s.name => s.cidr }   # the map a for_each would build
> toset(["a", "b", "a"])                    # sets deduplicate - [keys matter]
```

- If a `for_each` key expression looks wrong here, it is wrong in the resource too - fix it in the console first, then copy the expression.

## 06. Functions worth rehearsing

  | Expression                                  | Returns            |
  | ------------------------------------------- | ------------------ |
  | `can(jsondecode("{"))`                      | `false` (safe test)|
  | `try(jsondecode(x), {})`                    | fallback value     |
  | `cidrsubnet("10.0.0.0/16", 8, 3)`           | `"10.0.3.0/24"`    |
  | `formatdate("YYYY-MM-DD", "2026-01-02")`    | `"2026-01-02"`     |
  | `templatefile("user_data.tftpl", { n = 1 })`| rendered string    |
  | `file("data.json")`                         | raw file contents  |
  | `jsondecode(file("data.json")).key`         | parsed value       |
  | `provider::aws::arn_parse(...)` (1.9+)      | ARN components     |

- `templatefile` and `file` read from the **current directory** - run the console where the templates live.

## 07. Console vs plan vs show - which tool?

  | Question                                   | Tool                    |
  | ------------------------------------------ | ----------------------- |
  | "What does this expression evaluate to?"   | `terraform console`     |
  | "What would change if I applied?"          | `terraform plan`        |
  | "What does Terraform currently manage?"    | `terraform show` / state|
  | "What will the outputs be?"                | `plan -out` + `show`    |

- Console answers expression questions instantly with no plan cycle - use it constantly while writing code, not just when stuck.

## 08. Limitations to know

- **No plan context**: the console evaluates expressions *as written*, without the unknowns a plan resolves - provider-computed attributes of not-yet-created resources show as unknowns or errors here, which is expected.
- **Read-only by design**: there is no way to write state, variables or files from the console.
- **One directory at a time**: modules need their own console session in the module's directory (or evaluate the wiring from the root with `module.x.output` references after an apply).
- **History is per-session**: previous expressions are not saved between runs - keep a scratch file for expressions you reuse.

## 09. Hands-On

- 1.
- Open the console in the lab directory and evaluate one expression from each section above.
- 2.
- Print `var.*` and `local.*`, then re-run with `TF_VAR_<name>=...` and watch the override.
- 3.
- Rebuild one `for_each` key expression in the console until it produces exactly the keys you
  want, then paste it into the resource.
- 4.
- Compare a console result with what `terraform plan` reports for the same expression - they must agree.
