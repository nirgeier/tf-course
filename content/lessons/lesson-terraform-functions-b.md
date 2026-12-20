## Terraform docs - conditional expressions, try/can & type conversions

Docs: [https://developer.hashicorp.com/terraform/language/expressions/conditional](https://developer.hashicorp.com/terraform/language/expressions/conditional) and [https://developer.hashicorp.com/terraform/language/functions/try](https://developer.hashicorp.com/terraform/language/functions/try)

#### Notes

- Real configuration is mostly *decisions*: "if prod, then bigger instance", "if the key exists, use it, else fall back", "if the file is there, read it".
- This lab covers the three tools for that: conditional expressions, `try()`/`can()`, and explicit type conversions.

## 01. Conditional expressions

```hcl
> true ? "prod" : "dev"                   # "prod"
> var.env == "prod" ? "m5.2xlarge" : "t3.micro"
> length(var.subnets) > 0 ? var.subnets[0] : null
```

- Form: `condition ? when_true : when_else` - both branches are always *evaluated lazily* (only the chosen one), but both must be *type-valid*.
- Nesting works but gets unreadable fast - prefer `lookup`/`try` or a map for more than two levels.

## 02. try() and can() - safe evaluation

```hcl
> can(jsondecode("{"))                    # false - can() never raises
> try(jsondecode("{"), {})                # {} - fallback on error
> try(file("missing.json"), "")           # "" instead of a failed plan
> try(var.maybe[0], "empty")              # "empty" when the list is empty
> try(jsondecode(file("data.json")).name, "anonymous")
```

- `can(expr)` answers "would this expression work?" as a boolean - the safe way to probe optional data.
- `try(expr, fallback...)` evaluates `expr` and returns the first fallback if anything raises - one expression instead of an if-ladder.
- Classic pattern: `try(file("extra.conf"), "")` lets a config work with or without an optional file.

## 03. Type constraints and conversions

```hcl
> tonumber("42")                          # 42 - string to number
> tonumber("42", 10)                      # explicit base
> tostring(42)                            # "42"
> tobool("true")                          # true - only "true"/"false" strings
> tolist(["a"])                           # list
> toset(["a", "a", "b"])                  # ["a", "b"] - sets deduplicate
> tomap({ a = 1 })                        # map
> toobject({ a = 1 })                     # object type
```

- Variables can declare types - Terraform converts and validates automatically:

```hcl
variable "instance_count" {
  type    = number
  default = 1
}

variable "azs" {
  type    = list(string)
}

variable "labels" {
  type    = map(string)
  default = {}
}
```

- A `list(string)` passed where `set(string)` is needed (for `for_each`) is converted automatically - but `for_each = var.list` on a plain list is an error: wrap with `toset(var.list)`.

## 04. Optional attributes and defaults

```hcl
> lookup({ a = 1 }, "b", 0)               # 0 - default for missing keys
> coalesce("", null, "first-valid")       # "first-valid"
> coalescelist([], ["a"])                 # ["a"]
> one([])                                 # null - exactly-one-or-nothing helper
```

- `coalesce`/`coalescelist` pick the first non-empty value - ideal for "env var, else tfvars, else default" chains.

## 05. Putting it together - a resilient expression

```hcl
# instance type: explicit override, else env-based default, else small
locals {
  instance_type = try(var.instance_type_override,
                     var.env == "prod" ? "m5.2xlarge" : "t3.micro",
                     "t3.micro")
}

# subnets: computed when not provided, validated when provided
locals {
  subnets = length(var.subnets) > 0 ? var.subnets : [
    for i in range(length(var.azs)) : cidrsubnet("10.0.0.0/16", 8, i)
  ]
}
```

- `try` with several arguments returns the first that evaluates - a compact fallback chain.
- Everything above can be rehearsed in `terraform console` (lab 18) before it touches a resource.

## 06. Common mistakes

- **`for_each` with a list** - error; use `toset(var.list)` or build a map with `for`.
- **`tonumber` on non-numeric input** - raises; guard with `can(tonumber(x))` or `try`.
- **Conditional with mismatched types** - `cond ? "yes" : 1` is invalid; both branches must share a type.
- **`file()` without `fileexists`/`try`** - a missing optional file fails the whole plan.
- **Comparing numbers as strings** - `"5" > "10"` is true lexicographically; convert with `tonumber` first.

## 07. Hands-On

1. Evaluate every expression in sections 01-04 in `terraform console`.
2. Write a `locals` block with a `try` fallback chain for an instance type and test it with and without the override variable.
3. Compute subnets with `cidrsubnet` + `range` when none are provided (section 05).
4. Break one expression on purpose (missing file, wrong type) and watch the error message - then repair it with `try`/`can`.
