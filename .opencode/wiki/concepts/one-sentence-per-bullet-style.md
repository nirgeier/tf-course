---
title: One-sentence-per-bullet lesson style
tags: [lessons, markdown, style, all-courses, build-site]
sourceRefs: [build-site.py, content/lessons/lesson-01.md, course-terragrunt/content/lessons/lesson-01.md, course-packer/content/lessons/lesson-01.md, course-vault/content/lessons/lesson-01.md, course-consul/content/lessons/lesson-01.md]
lastReviewed: 2026-12-30
---

# One-sentence-per-bullet lesson style

All prose in every course's lesson pages is written as `- ` bullets, one
grammatical sentence per bullet. Code fences, tables, headings, standalone
architecture images, admonitions and numbered procedural lists stay as-is.

## Scope

- Every file referenced by `content/lessons/lessons.json` in each of the five
  courses: `content/` (main Terraform course, 58 lessons),
  `course-terragrunt/` (12), `course-packer/` (10), `course-vault/` (7),
  `course-consul/` (7), including mini-project and capstone READMEs used as
  lesson pages.
- `content/tasks/task-*.md` follow the shared task style used by all courses
  and were left unchanged.

## Rendering details

- `build-site.py` `md_to_html()` joins 2-space indented continuation lines
  into their preceding bullet, so wrapped bullets render as one `<li>`.
- Tables and code fences are recognized before prose, so bulletizing must not
  absorb table rows into a list.
- Long prose paragraphs and multi-sentence `- ` bullets are split on sentence
  boundaries (`.`, `?`, `!`, including closing quotes), while protecting inline
  code spans, Markdown links, URLs, ellipses, abbreviations and version
  numbers.
- After editing lesson sources, rebuild all generated sites:
  `python3 build-site.py` (or `--course <slug>` for one course), then check
  `site/<slug>/labs/`.
- Verified result across 94 rendered lab pages: 0 `<p>` tags in
  `course-terragrunt`, `course-packer`, `course-vault` and `course-consul`,
  and 1 pre-existing `<p>` in `terraform-course` (`#### Validation sample:`
  inside a nested bullet in `content/lessons/lesson-35.md`); 2419 `<li>`
  bullets total.

Cross-reference: [[concepts/generated-content-never-edit]] for the site build
contract, [[entities/tf-course-content-pipeline]] for how lesson files map to
pages, and [[concepts/big-picture-architecture-images]] for the standalone
image/lightbox behavior.
