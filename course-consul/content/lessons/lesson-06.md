## Discovery and mesh are different layers

- Discovery finds addresses.
- A Consul service mesh can route traffic through proxies, use service identities and mutual
  TLS, and apply intentions such as “frontend may connect to payments.”
- An intention is about service-to-service traffic, not the ACL permission to write KV.
- Verify that traffic cannot bypass the path where you expect an intention to apply.

| Layer | What to verify |
| --- | --- |
| Discovery | Registration, readiness, DNS forwarding and client retries |
| API and agent authorization | Least-privilege ACL tokens and default deny |
| Mesh | Proxy readiness, mTLS identity and expected allow/deny decisions |
| Cluster | Raft quorum, encrypted gossip, TLS and monitored backups |

## Plan a staged rollout

- Start with two services in a disposable environment.
- Deploy the [Consul service mesh](https://developer.hashicorp.com/consul/docs/connect) for that environment, test proxy connectivity, then add a narrowly scoped
  allow intention and verify both an allowed and a denied request.
- Observe application errors and proxy health before expanding the rollout.
- The Docker capstone validates discovery, not mesh mTLS.

- Use Terraform to manage nonsecret configuration through a scoped token.
- Don't write tokens or secret values into Terraform-managed KV.
- Back up the Consul state using its snapshot tooling with appropriate access controls, and
  verify restoration in a separate environment.
- Apply rolling server changes without dropping below quorum.
