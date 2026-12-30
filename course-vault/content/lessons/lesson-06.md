## Move beyond dev mode

| Concern | Production choice |
| --- | --- |
| Network and transport | Enable TLS and validate server identity; restrict client and cluster traffic |
| Resilience | Use a properly sized integrated-storage quorum across failure domains and test a node loss |
| Seal and recovery | Use managed auto-unseal or define a key-share ceremony; protect recovery material separately |
| Audit | Enable audit devices, secure their outputs, and monitor write health and disk space |
| Backup | Take Raft snapshots in an approved location and rehearse restore in an isolated environment |
| Access | Bootstrap once, replace root access for routine tasks, and use short-lived workload identities |

- See [Vault production hardening](https://developer.hashicorp.com/vault/docs/concepts/production-hardening).
- Dev mode has none of these assurances and can't validate a production rollout.

## Set the Terraform boundary

- Use Terraform to declare nonsecret policy rules, auth mounts and supported configuration.
- Let the workload obtain its own credentials at runtime.
- Marking Terraform values `sensitive` typically hides output but does not keep a provider's values
  out of state or plans.
- Use ephemeral or write-only facilities only where the provider and resource explicitly
  support them; check the actual plan, state and CI logs.

## Design a drill

- Back up the test cluster, restore it in isolation, and check snapshots, health, and an
  authorized and unauthorized read.
- Document how to revoke a compromised identity and rotate the affected downstream
  credentials.
- Do not test recovery by deleting live production state.
