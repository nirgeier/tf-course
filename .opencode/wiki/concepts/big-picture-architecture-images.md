---
title: Big-picture architecture images and lightbox
tags: [images, lightbox, course-content, build-site]
sourceRefs: [build-site.py, content/lessons/lesson-01.md, content/assets/terraform-big-picture.png, course-terragrunt/content/lessons/lesson-01.md, course-terragrunt/content/assets/terragrunt-big-picture.png, course-packer/content/lessons/lesson-01.md, course-packer/content/assets/packer-big-picture.png, course-vault/content/lessons/lesson-01.md, course-vault/content/assets/vault-big-picture.png, course-consul/content/lessons/lesson-01.md, course-consul/content/assets/consul-big-picture.png]
lastReviewed: 2026-12-30
---

# Big-picture architecture images and lightbox

Every course has one architecture overview PNG in `content/assets/` and
references it in lesson 01 as a standalone Markdown line:

- `content/assets/terraform-big-picture.png` (1536x1024) -> `content/lessons/lesson-01.md`
- `course-terragrunt/content/assets/terragrunt-big-picture.png` (1536x1024)
- `course-packer/content/assets/packer-big-picture.png` (1536x1024)
- `course-vault/content/assets/vault-big-picture.png` (1536x1024) -> `course-vault/content/lessons/lesson-01.md`
- `course-consul/content/assets/consul-big-picture.png` (1536x1024) -> `course-consul/content/lessons/lesson-01.md`

The main Terraform course uses `TERRAFORM.directory = HERE`, so its pages live
in `site/terraform-course/` and `site/labs/*.html` are legacy redirect stubs.

```markdown
![Packer big picture - build lifecycle, typical repository layout, key HCL blocks, and release workflow](../assets/packer-big-picture.png)
```

`build_course()` in [[entities/tf-course-content-pipeline]] copies
`content/assets/` to `<out>/assets/`, so `../assets/...` resolves from
`<out>/labs/*.html` in both the standalone and portal builds.

A standalone `![alt](src)` line is rendered by `md_to_html()` into a 360px
thumbnail button (`figure.img-preview > button.img-preview-btn >
img.img-preview-thumb`) with `data-full-src` and `data-caption`. The shared
`page()` JavaScript creates `.img-modal` with a `&times;` X button
(`.img-modal-close`), fits the full image to 80vw/80vh, locks scrolling, and
closes on X, backdrop click, or Escape. No course-specific code is needed;
any standalone image gets the same behavior.

See [[concepts/generated-content-never-edit]] for why edits go in `content/`
and require a rebuild before checking `site/`.
