# Guided Lab: terraform console

## Before you start
  - Work through the lesson material - the console is read-only, nothing here can break anything.
  - An initialized working directory with at least one variable defined.

## Scope
  - Language basics in the REPL (interpolation, conditionals, for expressions)
  - Variables, locals and TF_VAR overrides
  - State inspection with terraform_state
  - Debugging count / for_each keys
  - Functions rehearsed before they go into code
  - Console vs plan vs show

## Exercises

### 1. Playground
1. Run `terraform console`.
2. Evaluate `"Hello, ${upper("terraform")}!"` and confirm it prints `"Hello, TERRAFORM!"`.
3. Evaluate `true ? "prod" : "dev"` and `[for i in [1, 2, 3] : i * 10]`.
4. Build a map with a `for` expression: `{ for k, v in { a = 1, b = 2 } : k => v * 100 }`.
5. Leave with `exit`.

### 2. Variables and overrides
1. Print every variable you can see: try `var.instance_count`, `var.region`, or the names from your lab configuration.
2. Print a local value with `local.<name>` (skip if your configuration has no locals).
3. Re-run the console as `TF_VAR_<your-var>=<new-value> terraform console` and print the variable again - the override must show.
4. Explain in one sentence why the override worked (environment variables of the form `TF_VAR_<name>`).

### 3. State inspection
1. After at least one apply, open the console and print `terraform_state`.
2. Navigate to one managed resource: `terraform_state.resources` and find your resource's address.
3. Print one attribute of that resource directly (e.g. `<type>.<name>.id` or the kubernetes equivalent).
4. Note which attribute path you would use in a `reference` from another resource.

### 4. Debugging for_each keys
1. Take a `for_each` expression from your configuration (or write one over a list of subnets/zones).
2. Rebuild its key expression in the console until it produces exactly the keys you want.
3. Verify with `toset(...)` / `keys(...)` that duplicates collapse as expected.
4. Paste the proven expression back into the resource and re-plan.

### 5. Functions rehearsal
1. Evaluate `can(jsondecode("{"))` - expect `false` (a safe test pattern).
2. Evaluate `cidrsubnet("10.0.0.0/16", 8, 3)` - expect `"10.0.3.0/24"`.
3. If a `data.json` or template exists in the directory: `file("data.json")`, then `jsondecode(file("data.json"))`.
4. Run `templatefile` on any `.tftpl` in the directory with a test argument map.

### 6. Console vs plan
1. Pick one expression your configuration uses (an output value, a computed attribute).
2. Evaluate it in the console and note the result.
3. Run `terraform plan` and find the same value in the plan - the two must agree.
4. Write down one question the console answered faster than a plan cycle would have.

## Goal
Finish able to test any expression before baking it into configuration - and to know when the console, plan and show each give the answer you need.
