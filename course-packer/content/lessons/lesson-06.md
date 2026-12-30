## Test what you actually ship

- Build-time checks catch missing files and invalid configuration before commit.
- A second test should boot a fresh container from the artifact, verify its
  default command and check the same HTTP interface a client uses.
- Reading a file from the image is useful, but does not establish that the
  service starts.

- From any directory, after building v1 (use an unused host port and container
  name):

```bash
docker run -d --name packer-course-smoke -p 127.0.0.1:18082:80 packer-course-web:v1
curl -fsS --retry 10 --retry-connrefused http://127.0.0.1:18082/ | grep -F 'Packer workshop release v1'
docker logs packer-course-smoke
docker rm -f packer-course-smoke
```

- If the check fails, inspect the container before removing it:

```bash
docker ps -a --filter name=packer-course-smoke
docker logs packer-course-smoke
```
- On a repeat run, clean up your previous test container first.

## Diagnose the failing stage

| Symptom | Inspect first |
| --- | --- |
| Unknown builder or plugin load failure | `packer init .`, resolved version, platform and network |
| Template validation fails | Variable names, types, constraints and directory argument |
| Docker cannot connect | `docker context show`, `docker info`, daemon/socket access |
| VM waits for SSH or WinRM | Route, security rules, address, guest username and boot readiness |
| Guest command fails | Script exit code, user, permissions and paths |
| Image boots but HTTP fails | Container state/logs, entrypoint, port binding and response content |

- For a local diagnostic run, from `capstone/image`:

```bash
cd "$PACKER_WORKSPACE/capstone/image"
PACKER_LOG=1 PACKER_LOG_PATH=packer.log packer build -var='release=debug-local' .
```

- Logs may contain environment details and should not be published without
  review.
- After a successful debug build, delete its tag and log:

```bash
docker image rm packer-course-web:debug-local
rm -f packer.log
```
- On builders that support it, `-debug` lets you step through the build;
  `-on-error=ask` lets you choose what to do after a provisioning error.
- Interactive flags do not belong in unattended CI.
- Leaving failed cloud build resources can incur charges.
