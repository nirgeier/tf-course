---
title: Log
tags: [log]
sourceRefs: []
lastReviewed: 2026-12-20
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
