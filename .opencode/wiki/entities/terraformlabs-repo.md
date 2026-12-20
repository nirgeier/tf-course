---
title: TerraformLabs repository
tags: [source, upstream, labs]
sourceRefs:
  - ~/repositories/TerraformLabs
  - https://github.com/nirgeier/TerraformLabs
lastReviewed: 2026-12-20
---

# TerraformLabs repository

Upstream hands-on labs for Terraform by Nir Geier. The local clone at
`~/repositories/TerraformLabs` is the source `build-content.py` reads;
GitHub: <https://github.com/nirgeier/TerraformLabs>.

## Layout

- `Labs/00-Setup` - environment setup.
- `Labs/01.CLI` - one folder per CLI command (`init`, `get`, `validate`,
  `plan`, `apply`, `destroy`, `refresh`, `import`, `state`, `graph`,
  `taint`, `untaint`).
- `Labs/02-Variables`, `03-Functions`, `13-FunctionsB` - variables,
  `count`/`for_each`/dynamic blocks, `zipmap`, `file` + `jsondecode` /
  `yamldecode`.
- `Labs/04-workspace`, `07-Modules`, `12-Templates`, `14-debugging`.
- `Labs/08-Terraformer` - Terraformer install + Kubernetes import demo.
- `Labs/09-Getting-Started-Kubernetes`, `10-Getting-Started-Helm-Chart`.
- `Labs/11-Packer` - three Docker-image builds (basic alpine, custom
  Dockerfile-style changes, nginx metadata).
- `Samples/` - `AWS-S3-Backend`, `AWS-samples`, `Azure-devops-pipeline-setup`,
  `Lesson-03-Labs`, `writeLocalFile`, `yaml_template`.
- `Task.md`, `AWS-task.md` - the two challenge tasks.

## Course mapping (tf-course)

Lessons 1-27 already covered `Labs/` and most `Samples/`. This ingest added:

- Lesson 28 **Packer** - from `Labs/11-Packer` (no README upstream, authored
  as `sources/lesson-packer.md`).
- Lesson 29 **Terraformer** - from `Labs/08-Terraformer` (authored as
  `sources/lesson-terraformer.md`).
- Lesson 18 **Templates** - extended with `Samples/yaml_template` and
  `Samples/writeLocalFile` (`sources/extra-templates.md`).
- Lesson 25 **CI/CD** - extended with `Samples/Azure-devops-pipeline-setup`
  (`sources/extra-cicd.md`).

Chapters 12 ("Packer & Terraformer") now groups lessons 28-29.
