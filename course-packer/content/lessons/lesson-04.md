## Where commands run

- A builder manages temporary build resources.
- A communicator is how Packer reaches that build environment: Docker executes
  commands in its container; VM builders commonly use SSH for Linux or WinRM for
  Windows.
- A wrong SSH user or unreachable network is a connection problem, not a failed
  installation script.

| Provisioner | Execution location | Typical use |
| --- | --- | --- |
| `shell` | Guest via the communicator | Linux packages, permissions and config |
| `powershell` | Windows guest | Windows feature and service configuration |
| `file` | Transfers between the runner and guest | Configuration prepared on the runner |
| `shell-local` | Packer runner | Local metadata or orchestrator steps |
| Ansible | Depends on `ansible` vs `ansible-local` | Reuse configuration roles with a pinned toolchain |

- In the local template, `bake.sh` receives `RELEASE` through
  `environment_vars`.
- A separate provisioner runs `nginx -t` and verifies the HTML file is nonempty.
- Keep scripts idempotent, quote substituted inputs, and make intentional errors
  fail the build.

## Practice a failing build

Copy the app script you wrote in Lab 02 and change only the build check
in a scratch recipe:

```bash
FAIL_DIR=$(mktemp -d)
cp "$PACKER_WORKSPACE/capstone/image/bake.sh" "$FAIL_DIR/"
sed 's/inline = \["nginx -t .*"\]/inline = ["false"]/' \
  "$PACKER_WORKSPACE/capstone/image/web.pkr.hcl" > "$FAIL_DIR/web.pkr.hcl"
cd "$FAIL_DIR"
grep -F 'inline = ["false"]' web.pkr.hcl
packer init .
packer validate -var='release=should-not-publish' .
packer build -var='release=should-not-publish' .
```

- Validation succeeds because the template is legal.
- The actual build fails and does not tag
  `packer-course-web:should-not-publish`.
- Confirm Docker does not find the tag, then return to the original recipe:

```bash
docker image inspect packer-course-web:should-not-publish
cd "$PACKER_WORKSPACE/capstone/image"
```

The inspect command should report `No such image`.
- For machine images, handle a planned reboot explicitly and avoid writing build
  credentials, private keys, or temporary package secrets into the captured
  filesystem.
