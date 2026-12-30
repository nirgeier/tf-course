## From artifact to release record

- The Docker builder commits the provisioned container to a local image.
- The `post-processors` block is an ordered chain: `docker-tag` makes the image
  discoverable by name, then `manifest` records the result and custom metadata.
- Separate `post-processor` blocks outside a chain can consume the original
  artifact independently.
- A `docker-push` step would publish to a registry; the local workshop
  deliberately does not push.

```bash
cd "$PACKER_WORKSPACE/capstone/image"
cat packer-manifest.json
docker image inspect packer-course-web:v1 --format '{{.Id}}'
docker image inspect packer-course-web:v1 --format '{{json .RepoDigests}}'
```

- The manifest can include earlier builds.
- Group entries by `packer_run_uuid` and match `last_run_uuid` for the latest
  run; save the exact approved entry per release.
- Local-only builds may have no `RepoDigests` until they are distributed through
  a registry.

| Identifier | Where to use it |
| --- | --- |
| `packer-course-web:v1` | A human-readable local label that can be reassigned |
| `sha256:...` from `.Id` | Same-engine Terraform deployment in this course |
| `registry.example/app@sha256:...` | Immutable registry reference on other hosts; may identify an image index |
| `ami-...` with region and account context | EC2 or an AWS launch template |

- Store release, artifact identity, base identity, source commit and test status
  together.
- The lab's `nginx:alpine` is a convenient mutable input; for a reproducible
  pipeline, pass `base_image` with a recorded digest approved for your platform.
