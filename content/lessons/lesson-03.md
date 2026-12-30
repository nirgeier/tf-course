## Terraform CLI docs - `terraform fmt`

- Docs: [https://developer.hashicorp.com/terraform/cli/commands/fmt](https://developer.hashicorp.com/terraform/cli/commands/fmt)

#### Notes

- The `terraform fmt` command rewrites configuration files to a canonical format and style.
- Formatting is not cosmetic: aligned arguments make diffs readable and `git blame` points at real changes.

## 01. Format in place

```sh
terraform fmt          # rewrite all .tf files in the directory
terraform fmt -recursive   # include subdirectories (modules)
```

- Run it after every edit - or better, let your editor run it on save.

## 02. Check without writing

```sh
terraform fmt -check            # exit code 1 when any file is unformatted
terraform fmt -check -diff      # show the diff of what would change
terraform fmt -list=true        # print the files that would change
```

- `-check` is the mode for CI: a pipeline step that fails when code is not formatted keeps the style enforced automatically.

## 03. What fmt changes

- two-space indentation, aligned `=` inside blocks
- one blank line between top-level arguments and blocks
- sorted argument order inside `provider` and `terraform` blocks is **not** changed - fmt only fixes layout, never semantics

## 04. Hands-On

- Deliberately mangle a `.tf` file (extra spaces, missing indentation), run `terraform fmt -check -diff`, then `terraform fmt` and confirm the diff disappears.
