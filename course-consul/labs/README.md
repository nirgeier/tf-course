# Consul lab files

Extract the course's **Download lab files** ZIP or open `course-consul/labs`
from the checkout. Start the examples from `capstone/`. Use a local Docker
engine and fake data only; the dev agents are not production servers.

## File-by-file reference

| File | What it does |
| --- | --- |
| [`capstone/README.md`](capstone/README.md) | Runs the capstone from startup to cleanup; compares registration, passing health checks, and DNS through failure and recovery. |
| [`capstone/compose.yaml`](capstone/compose.yaml) | Runs the Consul dev agent and `web-a`/`web-b`. Only the agent's HTTP and DNS ports are published, on loopback. The web instances are reached inside the Compose network. |
| [`capstone/kv-writer.hcl`](capstone/kv-writer.hcl) | Allows reads and writes under `course/` for Lab 05's separate default-deny agent. It grants no permissions to `other/` or to service registration. |
| [`.gitignore`](.gitignore) | Keeps local environment overrides, logs, snapshots, and Terraform state out of commits. They may contain credentials or lab data. |

## Pick the right agent

- **Discovery capstone:** run `docker compose config --quiet` from
  `capstone/` to check the configuration without starting anything. Follow
  the [walkthrough](capstone/README.md). Expect both web instances in the
  healthy pool at first, one during the failure, and both after recovery.
- **Lab 05: ACL Policies and Scoped Tokens:** use the separate CLI-created
  agent in that lesson, not the capstone's Compose agent. Confirm the
  scoped token can write and read `course/config` and cannot write
  `other/config`. Do not share its token or the bootstrap credential.
