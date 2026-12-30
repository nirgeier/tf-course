# Vault lab files

Extract the course's **Download lab files** ZIP or open `course-vault/labs`
from the checkout. Start the examples from `capstone/` with a local Docker
engine. The lab server is disposable and keeps its data in memory. Use only
fake values and never reuse the lab's tokens outside the exercise.

## File-by-file reference

| File | What it does |
| --- | --- |
| [`capstone/README.md`](capstone/README.md) | Starts the local server, seeds two fake values, installs an AppRole policy, rotates one value, and tests revocation. |
| [`capstone/app-read.hcl`](capstone/app-read.hcl) | Grants `read` on one exact KV v2 data path. Lab 03 tests the policy directly; Lab 07 attaches it to a workload identity. |
| [`.gitignore`](.gitignore) | Excludes local credentials and runtime output such as environment overrides, logs, snapshots, and state. |

## Read the policy test results

- `vault kv get -mount=secret course/app` uses a CLI shortcut. The policy
  instead matches the API path `secret/data/course/app`.
- A token issued with only this policy can read the app value, but not
  `course/other`. It cannot write values or list KV v2 metadata.
- The [capstone](capstone/README.md) uses separate identities. Check allows
  and denials with the application's token, and use the operator's token
  only to set up, rotate, and revoke access.
