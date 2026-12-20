# terraform-content - Terraform Course, Hands-On Labs

Lab content for the **Terraform Course** (3-day), built from
[Nir Geier's TerraformLabs](https://github.com/nirgeier/TerraformLabs) and
packaged in the **OnlineCourses platform format** - the same shape as
`vercel/OnlineCourses/platform/courses/<slug>/` (see `../docker-content/`).

> Regenerate everything: `python3 build-content.py` (checks run automatically,
> non-zero exit on any layout/content failure). Verify only:
> `python3 build-content.py --check`.

## What's inside

```
terraform-content/
  site.json          course header, nav, tagline (platform contract)
  theme.json         Terraform-violet palette (CodeWizard course branding)
  chapters.json      14 chapters, mapped to the 3-day Terraform-Course modules
  content/
    lessons/         lessons.json + lesson-01..53.md
    tasks/           tasks.json    + task-01..46.md
  labs/              runnable support files per lab (tf configs, demo
                     scripts, setup.sh, S3 backend sample, ...)
  labs-src/          skeletons for the video-grounded lessons (drift,
                     environments, testing, cicd, capstone)
  templates/         starter project template (one-file-per-concern layout,
                     runs against minikube - no cloud account needed)
  sources/           authored lessons for labs that ship no README
                     (setup, functions, modules, remote state, graph, taint,
                     vault, aws emulator)
  assets/            header.svg + terraform images served at
                     /courses/terraform-content/images/
  build-content.py   the generator + verifier
```

- **53 lessons** - the full TerraformLabs story: environment setup, the whole
  CLI workflow (`init` → `get` → `validate` → `plan` → `apply` → `destroy` →
  `refresh`), state/import/graph/taint, variables, `count`/`for_each` and
  dynamic blocks, workspaces, modules, S3 backends & remote state,
  `templatefile`, the Kubernetes and Helm providers, debugging - plus six
  video-grounded lessons: **state drift**, **multiple environments**,
  **testing**, **CI/CD with GitHub Actions**, **best practices** and a
  **capstone AWS project** - plus **Packer** image building,
  **Terraformer** (reverse Terraform for existing infrastructure),
  **Vault** secrets management (static, dynamic and auth methods) and the
  nine **AWS Emulator labs** of the Killercoda Terraform AWS Labs scenario.
- **46 tasks** - 44 *Guided Labs* (one per lesson, platform house style:
  Before you start / Scope / Exercises / Goal) plus 2 *Challenges* from
  TerraformLabs (`Task.md`, `AWS-task.md`). The AWS Emulator lessons
  (45-53) ship no separate task - the lesson is the lab.

## Chapter map (mirrors the 3-day Terraform-Course)

1. Setup & Terraform CLI - lessons 1-6 (Modules 1-3)
2. Core CLI Workflow - 7-14 (Module 3)
3. State, Import & Advanced CLI - 15-23 (Modules 3, 6)
4. Variables, Functions & Loops - 24-28 (Modules 7-8)
5. Workspaces & Modules - 29-30 (Modules 11, 9)
6. Backends & Templates - 31-32 (Modules 6, 11)
7. Kubernetes & Helm - 33-34 (Module 5)
8. Debugging & Validation - 35 (Modules 10, 12)
9. Drift & Multiple Environments - 36-37 (Modules 6, 11)
10. Testing, CI/CD & Best Practices - 38-40 (Modules 12-13)
11. Capstone Project - 41 (all modules)
12. Packer & Terraformer - 42-43 (extra HashiCorp tooling)
13. Secrets Management with Vault - 44 (extra HashiCorp tooling)
14. AWS Emulator Labs - 45-53 (the Killercoda Terraform AWS Labs scenario)

## Deploy on the platform

```bash
cd vercel/OnlineCourses/platform/courses
ln -s ../../../../terraform-content terraform-content   # or cp -R
```

The platform discovers any folder with `site.json`. Asset URLs use the
`/courses/terraform-content/images/...` route; if you deploy under a
different slug, change `COURSE` in `build-content.py` and rebuild.

A standalone single-container deployment is possible with the same pattern
as `../docker-content/docker-image/` (Next.js standalone export); build that
only if you need an offline container.

## Conversions applied by the builder

- Banner/badge boilerplate, in-page TOCs and navigation footers are stripped
  from every TerraformLabs README.
- `!!!` admonitions → blockquotes with bold titles.
- Relative links to sibling lab folders → plain text.
- Missing-README labs (setup, functions, modules, remote state, graph,
  taint/untaint) are authored from the lab sources in `sources/`.

## Sources

- Labs: `~/repositories/TerraformLabs` (Labs/, Samples/, Task.md, AWS-task.md)
- Syllabus: `../Courses/Terraform/syllabus.md`
- Video-grounded lessons (22-27):
  - Kubesimplify - *Terraform Crash Course for Absolute Beginners*
    (<https://www.youtube.com/watch?v=bEXfPzoB4RE>, repo
    `kubesimplify/terraform-crash-course-2024`) - drift, practice project
  - DevOps Directive - *Complete Terraform Course, BEGINNER to PRO*
    (<https://www.youtube.com/watch?v=7xngnjfIlK4>, repo
    `sidpalas/devops-directive-terraform-course`) - environments, testing,
    developer workflows / GitHub Actions
  - ProgrammingKnowledge - *Terraform Tutorial Full Course (2026)*
    (<https://www.youtube.com/watch?v=Bzccj0jjRBM>) - best practices &
    common mistakes
- HashiCorp docs: drift blog, `terraform test`, automation & security
  tutorials
- Styling: platform theme + `portal.json` + `sale.json` mirroring the
  portal's `terraform-course` (cyan/slate palette, 🏗️ DevOps card)

©CodeWizard LTD