---
title: Packer init requires an explicit template argument
tags: [packer, cli, gotcha, docs]
sourceRefs: [course-packer/labs/capstone/image/web.pkr.hcl, course-packer/labs/capstone/README.md, course-packer/content/lessons/lesson-02.md, course-packer/content/lessons/lesson-06.md, content/lessons/lesson-42.md, sources/lesson-packer.md]
lastReviewed: 2026-12-30
---

# Packer init requires an explicit template argument

Packer v1.16.3 requires a `TEMPLATE` path for `packer init`, `packer validate`
and `packer build`. Running bare `packer init` in a template directory prints
`Usage: packer init [options] TEMPLATE` and exits without installing plugins.
This differs from `terraform init`, which works with no arguments in a module
directory. Official syntax is `packer init <path-to-template>`, with `.` for
the current directory (`https://developer.hashicorp.com/packer/docs/commands/init`).

All command blocks in the Packer course already passed `.`, but several prose
references showed `packer init` without it, inviting literal copying. Those
were fixed on 2026-12-30:

- `course-packer/labs/capstone/image/web.pkr.hcl`: header comment now says
  `packer init .`.
- `course-packer/labs/capstone/README.md` and
  `course-packer/content/lessons/lesson-06.md`: command references now include
  `.`.
- `course-packer/content/lessons/lesson-02.md`: added a bullet explaining that
  `init`, `validate` and `build` print usage without the template argument.
- `content/lessons/lesson-42.md` and `sources/lesson-packer.md`: comparison
  table now shows `packer init .` and calls out the difference from
  `terraform init`.

`packer fmt` and `packer inspect` accept an optional `TEMPLATE` and default to
the current directory; the course still passes `.` for consistency.

Verification: `packer init .` in `course-packer/labs/capstone/image` exits 0,
both generated sites were rebuilt with `python3 build-site.py --course
course-packer` and `python3 build-site.py`, and all 6 Terragrunt unit tests
pass. See [[concepts/generated-content-never-edit]] for the rebuild contract
and [[concepts/packer-plugin-version-pin]] for the related `packer init .`
plugin download gotcha.
