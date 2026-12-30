## Trace a request

- An **auth method** verifies identity and issues a token.
- **Policies** authorize API operations, and a **secrets engine** stores values, produces
  credentials, or performs cryptographic operations.
- The storage backend persists encrypted records; Vault controls the keys that let it read
  them.
- A sealed Vault cannot serve ordinary secret requests.

- Here is the big picture of how those pieces fit together: a request through Vault, a
  typical lab layout, key commands and policy, and the lifecycle and Terraform boundary.

![Vault big picture - request flow, typical lab layout, key commands and policy, and lifecycle boundaries](../assets/vault-big-picture.png)

## Start and inspect the lab

- Use step 1 of the capstone to start a dev server and define the `v` command.
- Download the lab files from the workshop if you do not have a checkout.
- Keep the shell open for the subsequent labs.

```bash
v status
v auth list
v secrets list -detailed
```

- Find `secret/` (KV v2) and the token auth method. `v` is a lab-only root wrapper.
- For real workloads use a scoped identity.
- The dev server is initialized and unsealed for convenience, uses in-memory storage, and is
  not a production deployment.

## When you stop

- Run `docker rm -fv "$LAB_CONTAINER"` if you are done for the day.
- Subsequent lessons will need a new server and any earlier configuration they reference.
- Remove the root token variable with `unset LAB_ROOT_TOKEN`.
