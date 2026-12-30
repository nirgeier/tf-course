## Before you start
Build the v1 image.
## Scope
Local artifact metadata.
## Exercises
1. Find the v1 manifest entry and its run UUID.
2. Resolve the tag to its local image ID.
3. Explain why a registry-backed deployment instead uses a repository digest.
## Goal
Record enough metadata to identify a release exactly.

## Solution

```bash
cd "$PACKER_WORKSPACE/capstone/image"
cat packer-manifest.json
docker image inspect packer-course-web:v1 --format 'id={{.Id}} digests={{json .RepoDigests}}'
```

Find `custom_data.release` equal to `v1` and record that entry's
`packer_run_uuid` and `artifact_id`. If there are multiple v1 builds,
use the entry from the run you approved. A registry digest identifies
the pushed artifact across hosts; the local image ID is for this engine.
