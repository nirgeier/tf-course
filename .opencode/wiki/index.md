---
title: Wiki index
tags: [index]
sourceRefs: []
lastReviewed: 2026-12-30
---

# Terraform course wiki

Knowledge about this repository: the Terraform course content pipeline and
the TerraformLabs source repository it is generated from.

## Entities

- [[entities/tf-course-content-pipeline]] - how lessons, tasks and the static site are generated from sources.
- [[entities/terraformlabs-repo]] - the upstream hands-on labs repository (local clone and GitHub).

## Concepts

- [[concepts/generated-content-never-edit]] - only `site/` is generated; `content/` and `labs/` are hand-edited sources.
- [[concepts/kind-only-local-kubernetes]] - kind-only cluster setup, explicit `kind create cluster`, and `setup-gcp-terragrunt.sh`.
- [[concepts/one-sentence-per-bullet-style]] - all courses' lesson prose uses one `- ` bullet per sentence; rebuild all sites after edits.
- [[concepts/big-picture-architecture-images]] - standalone architecture PNGs in `content/assets/` that render as clickable thumbnails with the shared X-to-close lightbox.
- [[concepts/packer-plugin-version-pin]] - exact Packer plugin pins require published GitHub release assets and SHA256SUMS; docker plugin pinned to 1.1.1.
- [[concepts/packer-init-requires-template-arg]] - `packer init`, `validate` and `build` require an explicit template path such as `.`; bare `packer init` prints usage.

## Sources

(none yet)
