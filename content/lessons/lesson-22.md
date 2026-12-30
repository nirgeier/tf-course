## Terraform CLI docs - `terraform login` / `terraform logout`

- Docs: [https://developer.hashicorp.com/terraform/cli/commands/login](https://developer.hashicorp.com/terraform/cli/commands/login)

#### Notes

- `terraform login` stores an API token for the Terraform registry (and, with `-services`, for other service hosts such as TFC).
- `terraform logout` removes stored credentials.

## 01. Authenticate for private modules

```sh
terraform login                # opens the browser, stores token in credentials file
terraform login -services-only # no browser - print the URL and paste the token
terraform logout               # delete stored credentials
```

- Needed when a configuration pulls modules from a **private** registry or a private module source.
- Credentials are stored per-host in the credentials file - the path is printed when you run `terraform login`.

## 02. Token-based login in CI

- In automation there is no browser: create a token in the UI and pass it through the environment or the credentials file.
- Never commit credentials - `terraform login` writes them outside the repository on purpose.

  | Command                        | Description                                    |
  | ------------------------------ | ---------------------------------------------- |
  | `terraform login`              | interactive browser login                      |
  | `terraform login -services-only` | non-interactive, paste the token             |
  | `terraform logout`             | remove stored credentials                      |

## 03. Hands-On

- Run `terraform login -services-only`, confirm the credentials file location it prints, then `terraform logout` and verify the entry is gone.
