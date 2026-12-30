## Before you start
Use the original Lab 02 recipe and script. The solution makes a fresh scratch copy.
## Scope
Guest provisioning failure only.
## Exercises
1. Replace the final provisioner command with `false`.
2. Compare the results of `packer validate` and `packer build`.
3. Confirm the failed release tag was not created.
## Goal
Explain what validation cannot prove.

## Solution

```bash
FAIL_DIR=$(mktemp -d)
cp "$PACKER_WORKSPACE/capstone/image/bake.sh" "$FAIL_DIR/"
sed 's/inline = \["nginx -t .*"\]/inline = ["false"]/' \
  "$PACKER_WORKSPACE/capstone/image/web.pkr.hcl" > "$FAIL_DIR/web.pkr.hcl"
cd "$FAIL_DIR"
grep -F 'inline = ["false"]' web.pkr.hcl
packer init .
packer validate -var='release=should-not-publish' .
```

Validation passes. The build fails because the guest runs `false`:

```bash
packer build -var='release=should-not-publish' .
```

Docker should report `No such image` for this tag:

```bash
docker image inspect packer-course-web:should-not-publish
cd "$PACKER_WORKSPACE/capstone/image"
```
