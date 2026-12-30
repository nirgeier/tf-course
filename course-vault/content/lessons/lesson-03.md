## Treat identity and permission separately

- Humans commonly use OIDC; automation can use AppRole, Kubernetes auth or JWT tied to the
  workload issuer.
- An auth method answers “who is this?”
- A policy answers “what can it do?”
- Policy paths match API routes, not every shortcut offered by the CLI.

## Test an exact policy

- With the lab server running, change to the downloaded `capstone/` directory.
- Use the supplied policy and create a disposable token directly to isolate policy testing
  from AppRole:

```bash
v policy write course-app-read - < app-read.hcl
DEMO_TOKEN=$(v token create -field=token -policy=course-app-read -no-default-policy -ttl=2m)
v token capabilities "$DEMO_TOKEN" secret/data/course/app
v token capabilities "$DEMO_TOKEN" secret/data/course/other
v token revoke "$DEMO_TOKEN"
unset DEMO_TOKEN
```

- Expect `read` and `deny`, respectively.
- A KV v2 list needs a separate capability on its metadata path.
- Avoid broad wildcards unless the role needs every matching path.
- In the capstone you will use the same policy, but get the token through AppRole rather
  than by operator issuance.
