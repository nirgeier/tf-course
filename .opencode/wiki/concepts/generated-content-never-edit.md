---
title: Generated content is never edited
tags: [convention, build, gotcha]
sourceRefs: [build-content.py, build-site.py]
lastReviewed: 2026-12-20
---

# Generated content is never edited

`content/`, `labs/`, `assets/`, `chapters.json`, `site.json`, `theme.json`,
`portal.json` and `site/` are build output. `build-content.py` deletes and
regenerates `content/` on every run, so any hand edit there is lost.

To change the course:

1. Edit `build-content.py` (`LESSON_PLAN`, `CHAPTERS`, `EXTRAS`,
   `CHALLENGES`) for structure.
2. Edit or add `sources/*.md` for authored lesson text.
3. Run `python3 build-content.py` - it rebuilds everything and runs
   `check()`, exiting non-zero on any layout or content failure.
4. Run `python3 build-site.py` to regenerate the static site.

`python3 build-content.py --check` verifies the existing output without
rebuilding. See [[entities/tf-course-content-pipeline]].
