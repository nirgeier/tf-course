---
title: Log
tags: [log]
sourceRefs: []
lastReviewed: 2026-12-30
---

# Log

## [2026-12-20] ingest | TerraformLabs repo -> tf-course lessons

- Audited `Labs/` and `Samples/` of <https://github.com/nirgeier/TerraformLabs>
  against `LESSON_PLAN` in `build-content.py`.
- Missing labs found: `Labs/11-Packer`, `Labs/08-Terraformer`; unused
  samples: `yaml_template`, `writeLocalFile`, `Azure-devops-pipeline-setup`.
- Added lessons 28 (Packer) and 29 (Terraformer) with authored sources, and
  chapter 12 "Packer & Terraformer".
- Extended lesson 18 (Templates) and lesson 25 (CI/CD) with `EXTRAS`
  sections and the sample lab files.
- Regenerated `content/` (29 lessons, 31 tasks) and `site/` (29 labs);
  `build-content.py --check` reports ALL CHECKS PASSED.
- Updated `README.md` counts and chapter map; normalized dashes to hyphens.

## [2026-12-20] edit | matrix.css -> codewizard.css

- Renamed `assets/matrix.css` to `assets/codewizard.css`.
- Updated `build-site.py`: `CSS_SRC`, the page `<link>` tag, and the staged copy target.
- Rebuilt the site: all 31 generated pages (index + 30 labs) reference `assets/codewizard.css`; zero remaining `matrix.css` references outside the RAG index cache/logs.

## [2026-12-20] fix | lab pages 404 on CSS and portal links

- Lab pages under `site/labs/` used root-relative `assets/codewizard.css` and `index.html`, which resolve to `/labs/assets/...` and `/labs/index.html` - both 404.
- Fixed `build-site.py`: `page()` now takes a `root` prefix; `build_lab` passes `root="../"`; `TOPBAR` became `topbar(root)`.
- Rebuilt and verified: 0 missing link targets across the site; lab page, lab CSS and index all return 200 from the local server.
- The reported 404 on `/labs/01-Terraform-Environment-Setup.html` itself was transient: the build swap briefly renames `site/` away, so requests in that window 404.

## [2026-12-20] change | standalone site rebuilt with mkdocs-material

- `build-site.py` rewritten: it no longer hand-writes HTML. It generates an mkdocs project in `.site-build/` (one `docs/NN-slug.md` per lesson with the practice tasks appended, a home page with a chapter index, `mkdocs.yml` with the nav from `chapters.json`) and runs `mkdocs build`, then swaps the output into `site/`.
- Theme copied from the CodeWizard TerraformLabs site (`CodeWizard-Academy/vercel/Labs/DevOps/TerraformLabs/mkdocs.yml`): Material for MkDocs 9.7.6, slate scheme + indigo, Mulish / JetBrains Mono, tabs (Home / Labs), sections, right-hand TOC (`toc.integrate` intentionally not set so the TOC stays on the right), code copy/select buttons.
- `assets/codewizard.css` replaced with the CodeWizard Material override (29309 bytes, same file the reference site loads); added `assets/favicon.png` and `assets/terraform-logo.svg`.
- Page URLs changed from `/labs/NN-slug.html` to `/NN-slug.html` (`use_directory_urls: false`); old `/labs/...` URLs now 404.
- `start.sh` header/comment updated from "Matrix-Academy-style" to "mkdocs-material".

## [2026-12-30] ingest | kind-only local Kubernetes setup

- Removed minikube from the entire course (113 mentions across task files,
  provider configs, setup scripts, lessons and templates); kind `tg-course`
  with `kindest/node:v1.37.0` is now the only local cluster.
- `setup-gcp-terragrunt.sh` gained `ensure_kind()`: checks Docker/kind/kubectl,
  exports kubeconfig if `tg-course` exists, otherwise runs the explicit
  `kind create cluster --name tg-course --image kindest/node:v1.37.0 --kubeconfig "$LAB_KUBECONFIG" --wait 180s`.
  Added `--skip-kind`, `KIND_CLUSTER`, `KIND_NODE_IMAGE`, and `.bashrc` lab env exports.
- Simplified `prepare_lab_kubeconfig()` in `course-terragrunt/content/lessons/lesson-06.md` to a kind-specific 5-line function, removed the cluster tabs, and added the explicit `kind create cluster` command.
- Updated `generated-content-never-edit.md` (build-content.py deleted; only site/ is generated) and created `kind-only-local-kubernetes.md`.
- Lint: 0 dead sourceRefs, 0 orphans, 0 dangling links, 0 uncataloged pages, 0 frontmatter issues. Three pages flagged STALE only because their sourceRefs have uncommitted working-tree edits dated 2026-12-30; no content contradictions found.

## [2026-12-30] ingest | Packer course bullet style

- Converted all prose sentences in `course-packer/content/lessons/lesson-01.md`
  through `lesson-09.md` and the lesson 10 file
  `course-packer/labs/capstone/README.md` into one `- ` bullet per sentence,
  matching the newer courses such as `course-terragrunt`.
- Preserved tables, fenced code blocks, headings and the numbered steps in
  `lesson-08.md`; verified exact wording preservation against `HEAD`.
- Rebuilt `course-packer/site` (`python3 build-site.py --course course-packer`)
  and `site` (`python3 build-site.py`); all 10 Packer lab pages render 0 `<p>`
  and 181 `<li>` elements in both locations.
- Created `concepts/packer-lesson-bullet-style.md` and cataloged it in
  `index.md`.

## [2026-12-30] ingest | Packer big-picture architecture image

- Created `course-packer/content/assets/packer-big-picture.png` (1536x1024, dark
  indigo/purple theme) with four panels: Packer build lifecycle snake flow,
  typical repository layout, key HCL blocks, and release and rollback flow.
- Added the intro sentence and standalone image reference to
  `course-packer/content/lessons/lesson-01.md`, matching Terragrunt lesson 01
  so `build-site.py` renders the same 360px thumbnail and click-to-enlarge
  lightbox with an X close button, backdrop close, and Escape close.
- Verified both course lab 01 HTML pages have identical lightbox markup/JS/CSS,
  built PNG assets return HTTP 200 on localhost:3000, 6/6 unit tests pass, and
  created `concepts/big-picture-architecture-images.md`.

## [2026-12-30] ingest | Big-picture architecture images for all courses
- Added matching 1536x1024 dark CodeWizard diagrams for the remaining three
  courses: `content/assets/terraform-big-picture.png`,
  `course-vault/content/assets/vault-big-picture.png`, and
  `course-consul/content/assets/consul-big-picture.png`.
- Added the same intro sentence plus standalone image line to each course's
  `lesson-01.md`, so all five courses now share the click-to-enlarge lightbox
  with X close, backdrop close and Escape close.
- Verified all five lab 01 pages have identical lightbox markup/JS/CSS, built
  PNGs return HTTP 200 on localhost:3000, 6/6 unit tests pass, and zero em/en
  dashes in edited lessons; updated `concepts/big-picture-architecture-images.md`.

## [2026-12-30] ingest | One sentence per bullet across all courses
- User: "same on all courses, split long sentences to bullets so each sentence willbe a bullet".
- Applied the Packer one-bullet-per-sentence style to every lesson source
  referenced by `lessons.json` in all five courses: 82 files, 489 prose blocks
  converted, leaving 0 prose paragraphs outside code/tables/admonitions.
- Multi-sentence bullets were split too; code fences, tables, headings,
  standalone architecture images, admonitions and numbered steps preserved.
- Fixed two nested-mask placeholder artifacts (`lesson-29.md`,
  `lesson-05.md`) and replaced a pre-existing en dash in `lesson-32.md`.
- Rebuilt all sites, 6/6 unit tests pass, 0 `<p>` in course-terragrunt,
  course-packer, course-vault and course-consul lab pages (1 pre-existing in
  terraform-course lesson 35), 2419 `<li>` total, live HTTP 200 on all five
  lab 01 pages.
- Renamed `concepts/packer-lesson-bullet-style.md` to
  `concepts/one-sentence-per-bullet-style.md` and updated links.

## [2026-12-30] ingest | Packer and Terragrunt install in GCP setup script

- `setup-gcp-terragrunt.sh` now installs Terraform 1.13.5, Terragrunt 1.2.4
  and Packer 1.16.3 into `INSTALL_DIR` (default `~/.local/bin`) with pinned
  SHA256 checksums for linux amd64 and arm64.
- `PACKER_VERSION` overrides the Packer version (disables pinned checksums for
  all three tools, matching existing version override behavior).
- `--skip-install` requires terraform, terragrunt and packer on PATH;
  `smoke_test()` prints `terraform version`, `terragrunt --version` and
  `packer version` before the Terragrunt render check.
- Verified `install_tools()` end-to-end with real downloads: all three
  checksums passed and ELF linux_amd64 binaries installed; `bash -n` clean,
  `--help` and `--skip-install` failure message checked.
- Updated `concepts/kind-only-local-kubernetes.md`.

## [2026-12-30] fix | Packer capstone docker plugin pin 1.1.1

- `packer init .` in `course-packer/labs/capstone/image` failed for
  `github.com/hashicorp/docker` `= 1.1.2`: release `v1.1.2` has zero assets
  on GitHub, so `packer-plugin-docker_v1.1.2_SHA256SUMS` returns 404.
  Releases `v1.1.2` through `v1.1.5` are all asset-less; `v1.1.1` is the
  latest with binaries and SHA256SUMS.
- Pinned `= 1.1.1` in `course-packer/labs/capstone/image/web.pkr.hcl`,
  rebuilt both `site` and `course-packer/site`, and refreshed
  `packer-labs.zip` in both locations.
- Verified `packer init .`, `packer fmt -check .`, and
  `packer validate -var-file=v1.pkrvars.hcl .` pass; 6/6 unit tests pass.
- Created `concepts/packer-plugin-version-pin.md` and cataloged it in
  `index.md`.

## [2026-12-30] ingest | Packer init requires an explicit template argument

- Bare `packer init` in `course-packer/labs/capstone/image` printed
  `Usage: packer init [options] TEMPLATE` on Packer v1.16.3; `packer init .`
  succeeds. `packer validate` and `packer build` also require the argument.
- Fixed prose references missing `.` in `web.pkr.hcl`, capstone `README.md`,
  `course-packer/content/lessons/lesson-02.md`, `lesson-06.md`,
  `content/lessons/lesson-42.md` and `sources/lesson-packer.md`.
- Rebuilt both sites, verified rendered HTML and 6/6 unit tests.
- Created `concepts/packer-init-requires-template-arg.md`, cataloged in
  `index.md` and cross-linked from `concepts/packer-plugin-version-pin.md`.

## [2026-12-30] ingest | Remove Packer AWS EBS AMI lab

- Deleted Packer Lab 07 "Build an AWS AMI with Amazon EBS": its lesson,
  task, and optional `course-packer/labs/aws-ami/web.pkr.hcl` recipe.
- `build-site.py` indexes lessons and tasks positionally by ID, so Labs
  08-10 were renumbered to 07-09 in `lessons.json`, `tasks.json`,
  `chapters.json`, matching lesson/task files, and `PACKER.mini_project`.
- Updated `build-site.py` hands-on chip, Packer READMEs, lab README lab
  ranges, `test_site.py` expected `packer-labs.zip` manifest, and
  `concepts/packer-plugin-version-pin.md`.
