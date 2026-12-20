#!/usr/bin/env python3
"""Build terraform-content: an OnlineCourses-platform course folder of
Terraform labs.

Source content: ~/repositories/TerraformLabs (Nir Geier's TerraformLabs),
plus authored lessons for the labs that ship no README (setup, functions,
modules, remote state).
Output format : vercel/OnlineCourses/platform/courses/<slug>/ - drop this
folder into platform/courses/ (or symlink) and the platform serves it.

Regenerate at any time:  python3 build-content.py
Verify only:             python3 build-content.py --check
"""
import json, re, shutil, sys, urllib.parse
from pathlib import Path

HERE = Path(__file__).resolve().parent
SRC  = Path.home() / "repositories/TerraformLabs"
LABS = SRC / "Labs"
SAMPLES = SRC / "Samples"
ASSETS_SRC = HERE.parent / "Courses/assets/images"
PLATFORM_COURSES = (HERE.parent / "vercel/OnlineCourses/platform/courses")
REPO = "https://github.com/nirgeier/TerraformLabs/blob/main"
COURSE = "terraform-content"      # deployment slug on the platform
CONTENT = HERE / "content"
OUT_LESSONS, OUT_TASKS = CONTENT / "lessons", CONTENT / "tasks"
SOURCES = HERE / "sources"

# ---------------------------------------------------------------- plan
# (lesson id, title, source README or None, authored source file or None,
#  lab dirs to copy [(dest subfolder, src dir)])
LESSON_PLAN = [
    (1,  "Terraform Environment Setup",       None,
         SOURCES / "lesson-setup.md",         [("00-Setup", LABS / "00-Setup")]),
    (2,  "terraform init",                    LABS / "01.CLI/01.01-init",
         None,                                [("01.01-init", LABS / "01.CLI/01.01-init")]),
    (3,  "terraform get",                     LABS / "01.CLI/01.02-get",
         None,                                [("01.02-get", LABS / "01.CLI/01.02-get")]),
    (4,  "terraform validate",                LABS / "01.CLI/01.03-validate",
         None,                                [("01.03-validate", LABS / "01.CLI/01.03-validate")]),
    (5,  "terraform plan",                    LABS / "01.CLI/01.04-plan",
         None,                                [("01.04-plan", LABS / "01.CLI/01.04-plan")]),
    (6,  "terraform apply",                   LABS / "01.CLI/01.05-apply",
         None,                                [("01.05-apply", LABS / "01.CLI/01.05-apply")]),
    (7,  "terraform destroy",                 LABS / "01.CLI/01.06-destroy",
         None,                                [("01.06-destroy", LABS / "01.CLI/01.06-destroy")]),
    (8,  "terraform refresh",                 LABS / "01.CLI/01.07-refresh",
         None,                                [("01.07-refresh", LABS / "01.CLI/01.07-refresh")]),
    (9,  "terraform import",                  LABS / "01.CLI/01.09-import",
         None,                                [("01.09-import", LABS / "01.CLI/01.09-import")]),
    (10, "terraform state",                   LABS / "01.CLI/01.10-state",
         None,                                [("01.10-state", LABS / "01.CLI/01.10-state")]),
    (11, "terraform graph",                   None,
         SOURCES / "lesson-graph.md",         [("01.12-graph", LABS / "01.CLI/01.12-graph")]),
    (12, "terraform taint & untaint",         None,
         SOURCES / "lesson-taint-untaint.md", [("taint-untaint/01.13-taint", LABS / "01.CLI/01.13-taint"),
                                               ("taint-untaint/01.14-untaint", LABS / "01.CLI/01.14-untaint")]),
    (13, "Variables & Outputs",               LABS / "02-Variables",
         None,                                [("02-Variables", LABS / "02-Variables")]),
    (14, "Functions: count, for_each & Loops", None,
         SOURCES / "lesson-count-foreach.md", [("03-Functions", LABS / "03-Functions"),
                                               ("13-FunctionsB", LABS / "13-FunctionsB")]),
    (15, "Workspaces",                        LABS / "04-workspace",
         None,                                [("04-workspace", LABS / "04-workspace"),
                                               ("workspace-sample", SAMPLES / "Lesson-03-Labs/02-workspace")]),
    (16, "Modules",                           None,
         SOURCES / "lesson-modules.md",       [("modules", SAMPLES / "AWS-samples/terraform-module")]),
    (17, "Remote State & S3 Backends",        None,
         SOURCES / "lesson-remote-state.md",  [("s3-backend", SAMPLES / "AWS-S3-Backend"),
                                               ("remote-state", SAMPLES / "AWS-samples/terraform-remote-state")]),
    (18, "Templates & templatefile",          LABS / "12-Templates",
         None,                                [("12-Templates", LABS / "12-Templates"),
                                               ("yaml-template", SAMPLES / "yaml_template"),
                                               ("write-local-file", SAMPLES / "writeLocalFile")]),
    (19, "Kubernetes Provider",               LABS / "09-Getting-Started-Kubernetes",
         None,                                [("09-Getting-Started-Kubernetes", LABS / "09-Getting-Started-Kubernetes")]),
    (20, "Helm Provider",                     LABS / "10-Getting-Started-Helm-Chart",
         None,                                [("10-Getting-Started-Helm-Chart", LABS / "10-Getting-Started-Helm-Chart")]),
    (21, "Debugging & Validation",            LABS / "14-debugging",
         None,                                [("14-debugging", LABS / "14-debugging")]),
    (22, "State Drift & Reconciliation",      None,
         SOURCES / "lesson-drift.md",         [("drift", HERE / "labs-src/drift")]),
    (23, "Managing Multiple Environments",    None,
         SOURCES / "lesson-environments.md",  [("environments", HERE / "labs-src/capstone")]),
    (24, "Testing Terraform Code",            None,
         SOURCES / "lesson-testing.md",       [("testing", HERE / "labs-src/testing")]),
    (25, "CI/CD: GitHub Actions Workflows",   None,
         SOURCES / "lesson-cicd.md",          [("cicd", HERE / "labs-src/cicd"),
                                               ("azure-devops", SAMPLES / "Azure-devops-pipeline-setup")]),
    (26, "Best Practices & Common Mistakes",  None,
         SOURCES / "lesson-best-practices.md", []),
    (27, "Capstone: AWS App with Terraform",  None,
         SOURCES / "lesson-capstone.md",      [("capstone", HERE / "labs-src/capstone")]),
    (28, "Packer: Building Machine Images",   None,
         SOURCES / "lesson-packer.md",        [("11-Packer", LABS / "11-Packer")]),
    (29, "Terraformer: Reverse Terraform",    None,
         SOURCES / "lesson-terraformer.md",   [("08-Terraformer", LABS / "08-Terraformer")]),
    (30, "Vault + Terraform: Secrets Management", None,
         SOURCES / "lesson-vault.md",         [("vault", HERE / "labs-src/vault")]),
    # the Killercoda Terraform AWS Labs scenario, one lesson per step
    (31, "AWS Emulator Setup",               None,
         SOURCES / "lesson-aws-emulator-00.md", []),
    (32, "First AWS Resource: S3",            None,
         SOURCES / "lesson-aws-emulator-01.md", []),
    (33, "Variables & Outputs: SQS",          None,
         SOURCES / "lesson-aws-emulator-02.md", []),
    (34, "DynamoDB & References",             None,
         SOURCES / "lesson-aws-emulator-03.md", []),
    (35, "Data Sources",                     None,
         SOURCES / "lesson-aws-emulator-04.md", []),
    (36, "count & for_each",                  None,
         SOURCES / "lesson-aws-emulator-05.md", []),
    (37, "Import",                           None,
         SOURCES / "lesson-aws-emulator-06.md", []),
    (38, "Drift Detection",                  None,
         SOURCES / "lesson-aws-emulator-07.md", []),
    (39, "Destroy & Cleanup",                None,
         SOURCES / "lesson-aws-emulator-08.md", []),
    # recovered CLI lessons (restored from the pre-regeneration commit)
    (40, "terraform version",                 None,
         SOURCES / "lesson-terraform-version.md",      []),
    (41, "terraform fmt",                     None,
         SOURCES / "lesson-terraform-fmt.md",          []),
    (42, "terraform show",                    None,
         SOURCES / "lesson-terraform-show.md",         []),
    (43, "terraform output",                  None,
         SOURCES / "lesson-terraform-output.md",       []),
    (44, "terraform plan -destroy & -refresh-only", None,
         SOURCES / "lesson-terraform-plan-modes.md",   []),
    (45, "terraform apply: -auto-approve, -target & -replace", None,
         SOURCES / "lesson-terraform-apply-flags.md",  []),
    (46, "terraform state mv, rm & replace",   None,
         SOURCES / "lesson-terraform-state-mv-rm.md",  []),
    (47, "terraform console",                 None,
         SOURCES / "lesson-terraform-console.md",      []),
    (48, "terraform providers",               None,
         SOURCES / "lesson-terraform-providers.md",    []),
    (49, "terraform login & logout",          None,
         SOURCES / "lesson-terraform-login.md",        []),
    (50, "terraform force-unlock",            None,
         SOURCES / "lesson-terraform-force-unlock.md", []),
    (51, "Functions: strings, collections & numbers", None,
         SOURCES / "lesson-terraform-functions-a.md",  []),
    (52, "Functions: conditionals, try/can & conversions", None,
         SOURCES / "lesson-terraform-functions-b.md",  []),
    (53, "terraform data: data sources",       None,
         SOURCES / "lesson-terraform-data.md",         []),
]

# extra sections appended after the generated lesson body
# (lesson id -> markdown file, rendered after the source content)
EXTRAS = {
    18: SOURCES / "extra-templates.md",
    25: SOURCES / "extra-cicd.md",
}

# authored lessons: where the "lab files" line should point
LESSON_LINKS = {
    22: "https://www.hashicorp.com/blog/detecting-and-managing-drift-with-terraform",
    23: "https://developer.hashicorp.com/terraform/language/state/workspaces",
    24: "https://developer.hashicorp.com/terraform/test",
    25: "https://developer.hashicorp.com/terraform/tutorials/automation/automate-terraform",
    26: "https://developer.hashicorp.com/terraform/tutorials/best-practices/security",
    27: "https://github.com/kubesimplify/terraform-crash-course-2024",
    30: "https://developer.hashicorp.com/vault/docs",
    31: "https://killercoda.com/codewizard/scenario/TerraformAWSLabs",
    32: "https://killercoda.com/codewizard/scenario/TerraformAWSLabs",
    33: "https://killercoda.com/codewizard/scenario/TerraformAWSLabs",
    34: "https://killercoda.com/codewizard/scenario/TerraformAWSLabs",
    35: "https://killercoda.com/codewizard/scenario/TerraformAWSLabs",
    36: "https://killercoda.com/codewizard/scenario/TerraformAWSLabs",
    37: "https://killercoda.com/codewizard/scenario/TerraformAWSLabs",
    38: "https://killercoda.com/codewizard/scenario/TerraformAWSLabs",
    39: "https://killercoda.com/codewizard/scenario/TerraformAWSLabs",
}

# challenge tasks: (title, source file, anchor lesson, extra note)
CHALLENGES = [
    ("K8S & Terraform", SRC / "Task.md", 19,
     "Exam-style challenge: cluster + Terraform deployment in one sitting."),
    ("AWS: EC2, Volumes & Modules", SRC / "AWS-task.md", 16,
     "AWS challenge. Fill in your own credentials where the lab says TODO - "
     "never commit them."),
]

# lessons that are pure labs: no guided task is generated for them
NO_TASKS = {31, 32, 33, 34, 35, 36, 37, 38, 39}

CHAPTERS = [
    (1, "Setup & Terraform CLI",              [1, 40, 41, 2, 3, 4]),
    (2, "Core CLI Workflow",                  [5, 6, 7, 8, 42, 43, 44, 45]),
    (3, "State, Import & Advanced CLI",       [9, 10, 46, 47, 11, 12, 48, 49, 50]),
    (4, "Variables, Functions & Loops",       [13, 14, 51, 52, 53]),
    (5, "Workspaces & Modules",               [15, 16]),
    (6, "Backends & Templates",               [17, 18]),
    (7, "Kubernetes & Helm",                  [19, 20]),
    (8, "Debugging & Validation",             [21]),
    (9, "Drift & Multiple Environments",      [22, 23]),
    (10, "Testing, CI/CD & Best Practices",   [24, 25, 26]),
    (11, "Capstone Project",                  [27]),
    (12, "Packer & Terraformer",              [28, 29]),
    (13, "Secrets Management with Vault",     [30]),
    (14, "AWS Emulator Labs",                [31, 32, 33, 34, 35, 36, 37, 38, 39]),
]
LESSON_TITLE = {lid: title for lid, title, *_ in LESSON_PLAN}

# ------------------------------------------------- course order
# Lesson ids follow the order the lessons appear in CHAPTERS (the course
# order), not the order they were added to LESSON_PLAN - so a lesson can be
# appended to the plan and inserted into a chapter without numbering gaps.
_COURSE_ORDER = [lid for _, _, ids in CHAPTERS for lid in ids]
assert sorted(_COURSE_ORDER) == sorted(lid for lid, *_ in LESSON_PLAN), \
    "CHAPTERS must list every lesson exactly once"
_NEW_ID = {old: new for new, old in enumerate(_COURSE_ORDER, 1)}
LESSON_PLAN = sorted(
    ((_NEW_ID[lid], title, readme, authored, copies)
     for lid, title, readme, authored, copies in LESSON_PLAN))
CHAPTERS = [(cid, ctitle, [_NEW_ID[lid] for lid in ids])
            for cid, ctitle, ids in CHAPTERS]
EXTRAS = {_NEW_ID[k]: v for k, v in EXTRAS.items()}
LESSON_LINKS = {_NEW_ID[k]: v for k, v in LESSON_LINKS.items()}
NO_TASKS = {_NEW_ID[k] for k in NO_TASKS}
CHALLENGES = [(title, f, _NEW_ID[anchor], note)
              for title, f, anchor, note in CHALLENGES]
LESSON_TITLE = {lid: title for lid, title, *_ in LESSON_PLAN}

# ---------------------------------------------------------------- helpers
def admonish_to_quote(md: str) -> str:
    """mkdocs !!! / ??? admonitions -> blockquotes the platform can render."""
    out, lines, i = [], md.splitlines(), 0
    labels = {"note": "Note", "tip": "Tip", "warning": "Warning",
              "important": "Important", "abstract": "Overview", "info": "Info",
              "example": "Example", "success": "Done", "danger": "Danger",
              "caution": "Caution", "question": "Did you know?"}
    while i < len(lines):
        m = re.match(r"^(\s*)(!!!|\?\?\?)\s+(\w+)(\s+\"(.*)\")?\s*$", lines[i])
        if m:
            indent, _, kind, _, title = m.groups()
            title = (title or labels.get(kind.lower(), kind.title())).strip()
            out.append(f"{indent}> **{title}**")
            i += 1
            while i < len(lines):
                ln = lines[i]
                if not ln.strip():
                    nxt = lines[i + 1] if i + 1 < len(lines) else ""
                    if nxt.startswith(indent + "    "):
                        out.append(f"{indent}>"); i += 1; continue
                    break
                if ln.startswith(indent + "    "):
                    out.append(f"{indent}> {ln[len(indent) + 4:]}")
                elif ln.startswith("    "):
                    out.append(f"{indent}> {ln.lstrip()}")
                else:
                    break
                i += 1
            continue
        out.append(lines[i]); i += 1
    return "\n".join(out)

def clean_lab_md(md: str) -> str:
    """Strip the TerraformLabs boilerplate every README shares."""
    # cut everything up to the end of the in-page TOC (banners, badges,
    # requirements tables, highlights list all live above it)
    end = md.find("<!-- inPage TOC end -->")
    if end != -1:
        md = md[end + len("<!-- inPage TOC end -->"):]
    # navigation footer
    md = re.sub(r"<!-- navigation start -->.*?(<!-- navigation end -->|\Z)",
                "", md, flags=re.S)
    # decorative images (banner, badges, lab photos, tool logos)
    md = re.sub(r"!\[[^\]]*\]\([^)]*\)[ \t]*\n?", "", md)
    # inline links to other lab folders -> plain text
    md = re.sub(r"\[([^\]]+)\]\((?:\.\.?/)[^)]*\)", r"\1", md)
    # stray html comments / rules left over
    md = re.sub(r"^\s*<!--[^>]*?-->\s*$", "", md, flags=re.M)
    md = re.sub(r"<kbd>.*?</kbd>", "", md)
    md = re.sub(r"^---\s*$", "", md, flags=re.M)
    md = admonish_to_quote(md)
    md = re.sub(r"\n{3,}", "\n\n", md).strip() + "\n"
    return md

def clean_authored(md: str) -> str:
    md = re.sub(r"^#\s.*$", "", md, count=1, flags=re.M)
    return re.sub(r"\n{3,}", "\n\n", md).strip() + "\n"

def prose_lines(md: str):
    out, fenced = [], False
    for ln in md.splitlines():
        if ln.lstrip().startswith("```"):
            fenced = not fenced
            continue
        if not fenced:
            out.append(ln)
    return out

def h_titles(md: str):
    """H2 section titles for the guided task (H3 fallback)."""
    def titles_from(prefix):
        found = []
        for ln in prose_lines(md):
            m = re.match(rf"^{prefix}\s+(?!#)(.+)$", ln)
            if not m:
                continue
            t = re.sub(r"<!--.*?-->", "", m.group(1)).strip()
            t = re.sub(r"^\d+[.)]?\s*[.-]?\s*", "", t)
            t = t.replace("`", "").replace("**", "").strip()
            if t and t.lower() not in ("table of contents", "overview") \
                    and not t.lower().startswith("solution"):
                found.append(t)
        return found
    titles = titles_from(r"##")
    if len(titles) < 3:
        titles = titles_from(r"###") or titles
    return titles

def first_summary(md: str, fallback: str) -> str:
    for ln in prose_lines(md):
        s = ln.strip()
        if (len(s) >= 40 and not s.startswith(("#", "-", ">", "`", "|", "!", "*", ">"))
                and "](" not in s):
            s = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", s.replace("`", ""))
            return (s[:137] + "...") if len(s) > 140 else s
    for ln in prose_lines(md):
        m = re.match(r"^\s*[-*]\s+(?!\[)([A-Za-z].{20,})", ln)
        if m:
            s = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1",
                       m.group(1).replace("`", "").replace("**", ""))
            return (s[:137] + "...") if len(s) > 140 else s
    return fallback

# ---------------------------------------------------------------- build
def build():
    if CONTENT.exists():
        shutil.rmtree(CONTENT)
    for d in (OUT_LESSONS, OUT_TASKS, HERE / "assets", HERE / "labs"):
        d.mkdir(parents=True, exist_ok=True)

    lessons_json, tasks_json = [], []
    task_id = 0
    lesson_bodies = {}

    for lid, title, readme, authored, lab_copies in LESSON_PLAN:
        if readme is not None:
            readme = readme / "README.md" if readme.is_dir() else readme
            md = clean_lab_md(readme.read_text(encoding="utf-8"))
        elif authored is not None:
            md = clean_authored(authored.read_text(encoding="utf-8"))
        else:
            md = clean_lab_md(readme.read_text(encoding="utf-8"))

        # authored extra sections appended to a generated lesson
        if lid in EXTRAS:
            extra = EXTRAS[lid].read_text(encoding="utf-8").strip()
            md = md.rstrip() + "\n\n---\n\n" + extra + "\n"

        fname = f"lessons/lesson-{lid:02d}.md"
        (CONTENT / fname).write_text(md, encoding="utf-8")
        chapter = next(c for c, _, ids in CHAPTERS if lid in ids)
        lessons_json.append({"id": lid, "title": title,
                             "summary": first_summary(md, title),
                             "file": fname, "status": "published",
                             "chapter": chapter})
        lesson_bodies[lid] = (title, md)

        # copy lab support files
        for dest, src_dir in lab_copies:
            lab_out = HERE / "labs" / dest
            for f in src_dir.rglob("*"):
                if f.is_file() and f.name != "README.md":
                    rel = f.relative_to(src_dir)
                    (lab_out / rel).parent.mkdir(parents=True, exist_ok=True)
                    shutil.copy2(f, lab_out / rel)

        # ---- guided task (platform house style)
        if lid in NO_TASKS:
            continue
        task_id += 1
        steps = h_titles(md)
        src_rel = None
        for d in lab_copies:
            try:
                src_rel = str(Path(d[1]).relative_to(SRC))
                break
            except ValueError:
                continue
        if src_rel:
            repo_url = f"{REPO}/{urllib.parse.quote(src_rel)}"
        else:
            repo_url = LESSON_LINKS.get(lid, REPO)
        has_sol = any(list((HERE / "labs" / d[0]).glob("solution*"))
                      for d in lab_copies)
        ex, n = [], 1
        for t in steps[:9]:
            ex.append(f"{n}. Work through \"{t}\" from the lesson and run it in your lab environment."); n += 1
        if len(steps) > 9:
            ex.append(f"{n}. Complete the remaining steps of the lab, in order."); n += 1
        ex.append(f"{n}. Change one parameter in each step and predict the outcome before running it."); n += 1
        if has_sol:
            ex.append(f"{n}. Compare your result with the lab's solution, then explain every difference you find."); n += 1
        ex.append(f"{n}. Clean up: run `terraform destroy` and remove every generated file and workspace you created.")
        body = [f"# Guided Lab: {title}", "", "## Before you start",
                "  - Work through the lesson material - every step comes from the TerraformLabs lab.",
                f"  - Lab files: <{repo_url}>",
                "  - Use an isolated lab environment (minikube or a sandbox account) before touching real systems.", "",
                "## Scope"]
        body += [f"  - {t}" for t in (steps[:10] or [title])]
        body += ["", "## Exercises"] + ex + ["", "## Goal",
                 "Finish with every documented step of the lab working in your environment."]
        tf = f"tasks/task-{task_id:02d}.md"
        (CONTENT / tf).write_text("\n".join(body) + "\n", encoding="utf-8")
        tasks_json.append({"id": task_id, "lesson": lid,
                           "title": f"Guided Lab: {title}", "details": tf})

    # ---- challenge tasks
    for ct, src_file, anchor, note in CHALLENGES:
        raw = src_file.read_text(encoding="utf-8")
        raw = re.sub(r"<h1>.*?</h1>", "", raw)
        cb = clean_lab_md(raw)
        cb = re.sub(r"^#\s+AWS - Terraform Lab\s*$", "", cb, flags=re.M)
        cb = re.sub(r"^#\s+K8S & Terraform\s*$", "", cb, flags=re.M)
        cb = re.sub(r"\n{3,}", "\n\n", cb).strip()
        lesson_title = LESSON_TITLE[anchor]
        hdr = (f"# Challenge: {ct}\n\n> Drills lesson {anchor} ({lesson_title}). "
               f"Source: [TerraformLabs]({REPO}). {note}\n\n")
        task_id += 1
        tf = f"tasks/task-{task_id:02d}.md"
        (CONTENT / tf).write_text(hdr + cb + "\n", encoding="utf-8")
        tasks_json.append({"id": task_id, "lesson": anchor,
                           "title": f"Challenge: {ct}", "details": tf})

    # ---- course JSON (platform contract)
    (OUT_LESSONS / "lessons.json").write_text(
        json.dumps(lessons_json, ensure_ascii=False, indent=1) + "\n",
        encoding="utf-8")
    (OUT_TASKS / "tasks.json").write_text(
        json.dumps(tasks_json, ensure_ascii=False, indent=1) + "\n",
        encoding="utf-8")
    (HERE / "chapters.json").write_text(json.dumps(
        [{"id": i, "title": t, "lessons": ids} for i, t, ids in CHAPTERS],
        ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    (HERE / "site.json").write_text(json.dumps({
        "siteConfig": {
            "title": "Terraform Course - Hands-On Labs",
            "tagline": ("TerraformLabs as a structured course: the full CLI "
                        "workflow, variables, functions, workspaces, modules, "
                        "remote state and backends, templates, the Kubernetes "
                        "and Helm providers, debugging, drift, multiple "
                        "environments, testing, CI/CD, a capstone AWS project, "
                        "plus Packer image building, Terraformer, Vault and the "
                        "AWS emulator labs - every lesson is a lab you run, no "
                        "cloud account required."),
            "email": "nirgeier@gmail.com",
            "headerImage": f"/courses/{COURSE}/images/header.svg",
            "lang": "en",
        },
        "socialLinks": {
            "instagram": "https://www.instagram.com/nirgeier/",
            "whatsapp": "https://chat.whatsapp.com/G37YgcUUr5W0PNMrwBRIuz",
        },
        "topNav": [{"href": "/", "label": "Home"},
                   {"href": "/lessons", "label": "Lessons"},
                   {"href": "/tasks", "label": "Tasks"}],
        "sideNav": [{"href": "/lessons", "label": "Lessons", "icon": "⚙️"},
                    {"href": "/tasks", "label": "Labs", "icon": "🧪"}],
    }, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")

    # Platform theme - identical to the portal's terraform-course
    (HERE / "theme.json").write_text(json.dumps({
        "--primary": "#0F172A", "--primary-dark": "#020617",
        "--accent": "#06B6D4", "--accent-light": "#67E8F9",
        "--gradient-start": "#0F172A", "--gradient-mid": "#155E75",
        "--gradient-end": "#22D3EE", "--bg": "#F8FAFC",
        "--bg-card": "#FFFFFF", "--text": "#1E293B",
        "--text-light": "#94A3B8", "--muted": "#64748B",
        "--border": "#E2E8F0", "--sidebar-bg": "#FFFFFF",
        "--sidebar-width": "280px", "--header-bg": "#FFFFFF",
        "--header-border": "#E2E8F0", "--hover-bg": "#ECFEFF",
        "--active-bg": "#CFFAFE",
        "--font": "'Heebo', system-ui, sans-serif",
    }, indent=1) + "\n", encoding="utf-8")

    # portal card - same shape as the platform's terraform-course portal.json
    (HERE / "portal.json").write_text(json.dumps({
        "icon": "🏗️",
        "gradient": "linear-gradient(135deg, #0F172A, #155E75 50%, #22D3EE)",
        "category": {"en": "DevOps", "es": "DevOps", "he": "DevOps"},
        "status": "active",
    }, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")

    # assets: the platform's terraform header art + course images
    plat_header = PLATFORM_COURSES / "terraform-course/assets/header.svg"
    dst = HERE / "assets" / "header.svg"
    if plat_header.exists():
        shutil.copy2(plat_header, dst)
    elif not dst.exists():
        dst.write_text(HEADER_SVG, encoding="utf-8")
    for name in ("terraform.png", "terraform.svg", "lab.jpg"):
        if (ASSETS_SRC / name).exists():
            shutil.copy2(ASSETS_SRC / name, HERE / "assets" / name)

    print(f"lessons: {len(lessons_json)}  tasks: {len(tasks_json)}  "
          f"(guided {sum(1 for t in tasks_json if t['title'].startswith('Guided'))}"
          f", challenges {sum(1 for t in tasks_json if t['title'].startswith('Challenge'))})")
    return lessons_json, tasks_json

HEADER_SVG = """<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96">
  <defs>
    <linearGradient id="g" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#2E1B52"/>
      <stop offset="0.5" stop-color="#5C33A6"/>
      <stop offset="1" stop-color="#7B42BC"/>
    </linearGradient>
  </defs>
  <rect width="96" height="96" rx="20" fill="url(#g)"/>
  <!-- stylized Terraform mark: three slanted bars -->
  <g fill="#EDE7F6">
    <path d="M22 30l16-7v24l-16 7z"/>
    <path d="M42 38l16-7v24l-16 7z"/>
    <path d="M42 66l16-7v12l-16 7z" opacity="0.85"/>
    <path d="M62 30l12-5v24l-12 5z" opacity="0.7"/>
  </g>
</svg>
"""

# ---------------------------------------------------------------- verify
def check():
    fails = []
    def ck(ok, msg):
        print(("OK   " if ok else "FAIL ") + msg)
        if not ok:
            fails.append(msg)
    lessons = json.loads((OUT_LESSONS / "lessons.json").read_text())
    tasks   = json.loads((OUT_TASKS   / "tasks.json").read_text())
    chaps   = json.loads((HERE / "chapters.json").read_text())
    site    = json.loads((HERE / "site.json").read_text())
    n = len(lessons)
    ck(n == len(LESSON_PLAN), f"{len(LESSON_PLAN)} lessons (got {n})")
    ck([l["id"] for l in lessons] == list(range(1, n + 1)), "lesson ids 1..N in order")
    for l in lessons:
        ck(set(l) == {"id", "title", "summary", "file", "status", "chapter"},
           f"lesson {l['id']} schema")
        f = CONTENT / l["file"]
        ck(f.exists() and len(f.read_text().strip()) > 200, f"lesson {l['id']} file present")
        ck(l["status"] == "published", f"lesson {l['id']} published")
    ids = set()
    for c in chaps:
        ids ^= set(c["lessons"])
    ck(ids == set(range(1, n + 1)), "chapters cover every lesson exactly once")
    tids = [t["id"] for t in tasks]
    ck(tids == sorted(tids) and len(set(tids)) == len(tids)
       and tids == list(range(1, len(tids) + 1)), "task ids unique and dense")
    lesson_ids = {l["id"] for l in lessons}
    for t in tasks:
        ck(t["lesson"] in lesson_ids, f"task {t['id']} anchors a real lesson")
        f = CONTENT / t["details"]
        ck(f.exists() and len(f.read_text().strip()) > 120, f"task {t['id']} file present")
        ck(set(t) == {"id", "lesson", "title", "details"}, f"task {t['id']} schema")
    for p in (OUT_LESSONS, OUT_TASKS):
        for md in p.glob("*.md"):
            txt = md.read_text()
            ck("](" not in txt or "](../" not in txt and "](./" not in txt,
               f"{md.name}: no relative links")
            ck("<details" not in txt, f"{md.name}: no details wrappers")
            ck(not re.search(r"^\s*!!!\s", txt, re.M), f"{md.name}: admonitions converted")
            ck("omit from toc" not in txt and "inPage TOC" not in txt,
               f"{md.name}: no toc-marker residue")
            ck("navigation start" not in txt and "Terraform Hands-on Repository" not in txt,
               f"{md.name}: no source boilerplate residue")
    guided = [t for t in tasks if t["title"].startswith("Guided")]
    ck(len(guided) == n - len(NO_TASKS), f"one guided task per lesson ({len(guided)})")
    for t in guided:
        body = (CONTENT / t["details"]).read_text()
        ck("## Exercises" in body and "## Goal" in body and "## Scope" in body,
           f"guided {t['id']} house sections")
    ck("siteConfig" in site and "sideNav" in site, "site.json platform keys")
    portal_p = HERE / "portal.json"
    ck(portal_p.exists() and json.loads(portal_p.read_text()).get("status")
       == "active", "portal.json portal card")
    print(f"\nRESULT: {'ALL CHECKS PASSED' if not fails else str(len(fails)) + ' FAILURES'}")
    for f in fails:
        print("  -", f)
    return not fails

if __name__ == "__main__":
    if "--check" not in sys.argv:
        build()
    sys.exit(0 if check() else 1)