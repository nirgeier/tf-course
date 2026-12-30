---
title: Packer plugin version pins need published release assets
tags: [packer, plugins, gotcha, capstone]
sourceRefs: [course-packer/labs/capstone/image/web.pkr.hcl, build-site.py]
lastReviewed: 2026-12-30
---

# Packer plugin version pins need published release assets

`packer init` installs plugins declared in `required_plugins` by downloading
the release binary and its `SHA256SUMS` file from GitHub Releases. An exact
pin can therefore fail even when the tag exists upstream.

On 2026-12-30, `course-packer/labs/capstone/image/web.pkr.hcl` pinned
`github.com/hashicorp/docker` to `= 1.1.2` and `packer init .` failed with
`404` on `packer-plugin-docker_v1.1.2_SHA256SUMS` plus
"could not install any compatible version of plugin". Releases `v1.1.2`
through `v1.1.5` of `hashicorp/packer-plugin-docker` have zero published
assets; `v1.1.1` is the latest release with a `SHA256SUMS` file and platform
binaries.

The capstone template now pins `= 1.1.1`. Packer 1.16.3 installs
`packer-plugin-docker_v1.1.1_x5.0_darwin_arm64`, and `packer fmt -check .`
plus `packer validate -var-file=v1.pkrvars.hcl .` pass.

Related conventions:

- Exact pins (`= x.y.z`) are used in Packer templates. Do not widen a pin to
  `>=`, since Packer will try broken newer releases first.
- `course-packer/labs/` is the packaged lab source for
  `packer-labs.zip`, so edit the template there and then run
  `python3 build-site.py` to refresh both `site/course-packer/` and
  `course-packer/site/`. See [[concepts/generated-content-never-edit]] and
  [[entities/tf-course-content-pipeline]]. For why the argument `.` matters in
  `packer init .`, see [[concepts/packer-init-requires-template-arg]].
