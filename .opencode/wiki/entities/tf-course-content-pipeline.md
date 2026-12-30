---
title: tf-course content pipeline
tags: [build, generator, platform]
sourceRefs: [build-site.py, chapters.json, setup-gcp-terragrunt.sh]
lastReviewed: 2026-12-30
---

# tf-course content pipeline

`tf-course` packages Nir Geier's TerraformLabs labs plus Terragrunt, Packer,
Vault and Consul courses as a static site at `site/`.

- `build-content.py` was deleted; `content/`, `labs/` and the `course-*/content/`
  directories are hand-edited, git-tracked sources.
- `build-site.py` is a single-file Python static generator with a custom regex
  Markdown renderer. `python3 build-site.py` builds the catalog `site/index.html`
  plus five courses (`terraform-course`, `course-terragrunt`, `course-packer`,
  `course-vault`, `course-consul`); `--course <slug>` builds one standalone
  course. It stages into `.site-build.tmp` and atomically replaces `site/`
  under `.site-build.lock`, so never hand-edit `site/`.
- Lab pages live at `site/<course>/labs/NN-<slug>.html`; tabs use
  `:::tabs LABEL` / `:::tab TITLE`, and admonition bullet lists are supported.
  Standalone architecture images become clickable thumbnails with a shared
  X-to-close lightbox; see [[concepts/big-picture-architecture-images]].
- For `course-terragrunt`, `build-site.py` bundles
  `course-terragrunt/labs/` into `site/course-terragrunt/assets/terragrunt-labs.zip`
  (gitignored, deployed to GitHub Pages by `.github/workflows/pages.yml`).
- `setup-gcp-terragrunt.sh` installs Terraform and Terragrunt on an Ubuntu VM,
  downloads the hosted labs zip, and ensures the local kind cluster is running.
  See [[concepts/kind-only-local-kubernetes]] and
  [[concepts/generated-content-never-edit]].
- The upstream lab content comes from [[entities/terraformlabs-repo]].

Regenerate with `python3 build-site.py`; verify with
`python3 -m unittest discover -s course-terragrunt/tests`.
