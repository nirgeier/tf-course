---
title: tf-course content pipeline
tags: [build, generator, platform]
sourceRefs: [build-content.py, build-site.py, chapters.json]
lastReviewed: 2026-12-20
---

# tf-course content pipeline

`tf-course` packages Nir Geier's TerraformLabs labs as an OnlineCourses
platform course.

- `build-content.py` - the generator and verifier. `LESSON_PLAN` maps
  `(lesson id, title, source README, authored source, lab dirs to copy)`;
  `CHAPTERS` defines the chapter grouping; `EXTRAS` appends authored markdown
  to a generated lesson. It writes `content/lessons/lesson-NN.md`,
  `content/tasks/task-NN.md`, `lessons.json`, `tasks.json`, `chapters.json`,
  `site.json`, `theme.json`, `portal.json`, copies lab support files into
  `labs/` and assets into `assets/`, then runs `check()` (schema, ids,
  chapter coverage, house sections, no relative links, no source boilerplate).
- `build-site.py` - renders the standalone site with **mkdocs-material**, the
  same theme stack as the TerraformLabs site in the CodeWizard repo
  (`devops-courses.vercel.app/terraform-labs`): Material 9.7.6, slate/indigo
  palette, Mulish + JetBrains Mono fonts, CodeWizard's `codewizard.css`
  override, right-hand table of contents. It writes an mkdocs project to
  `.site-build/` (`docs/` + `mkdocs.yml` with the nav generated from
  `chapters.json`), runs `mkdocs build` into `.site-build.tmp/`, then swaps
  it into `site/` under a `.site-build.lock` single-flight lock. Pages are
  flat HTML files (`01-Terraform-Environment-Setup.html`, ...) because
  `use_directory_urls: false`. A rebuild briefly renames `site/` away during
  the swap, so a request in that window can 404 even though the page exists.
- Authored lesson bodies live in `sources/lesson-*.md` and
  `sources/extra-*.md`; labs with no README upstream are authored there.
  The upstream lab content comes from [[entities/terraformlabs-repo]].

Regenerate with `python3 build-content.py` then `python3 build-site.py`;
verify only with `python3 build-content.py --check`. See
[[concepts/generated-content-never-edit]].
