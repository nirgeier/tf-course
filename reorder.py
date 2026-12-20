#!/usr/bin/env python3
"""Reorder the course around a CLI-first flow and add 8 new CLI lessons.

One-shot maintenance script: rewrites content/lessons/lessons.json,
content/tasks/tasks.json and chapters.json. Old lesson ids are mapped to
the new order; new lessons (version, fmt, show, output, console,
providers, login & logout, force-unlock) get fresh ids.
"""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
CONTENT = HERE / "content"

# old id -> new id (existing lessons keep their md files)
REMAP = {
    1: 1,   2: 4,   3: 5,   4: 6,   5: 7,   6: 8,   7: 9,   8: 10,
    9: 13,  10: 14, 11: 16, 12: 17, 13: 21, 14: 22, 15: 23, 16: 24,
    17: 25, 18: 26, 19: 27, 20: 28, 21: 29, 22: 30, 23: 31, 24: 32,
    25: 33, 26: 34, 27: 35, 28: 36, 29: 37, 30: 38,
}

NEW_LESSONS = [
    (2,  "terraform version",
     "Print the Terraform version, read it as JSON, and enforce it with a required_version constraint.",
     "lessons/lesson-terraform-version.md"),
    (3,  "terraform fmt",
     "Rewrite configuration files to a canonical format and style, and check formatting in CI.",
     "lessons/lesson-terraform-fmt.md"),
    (11, "terraform show",
     "Inspect state files and saved plans in human-readable and JSON form.",
     "lessons/lesson-terraform-show.md"),
    (12, "terraform output",
     "Read configuration outputs - plainly, as JSON, or raw - and declare useful ones.",
     "lessons/lesson-terraform-output.md"),
    (15, "terraform console",
     "Evaluate expressions interactively against your real variables, locals and state.",
     "lessons/lesson-terraform-console.md"),
    (18, "terraform providers",
     "Audit which providers a configuration needs, their schemas, and lock their checksums.",
     "lessons/lesson-terraform-providers.md"),
    (19, "terraform login & logout",
     "Store and remove registry credentials for private modules, including CI-friendly login.",
     "lessons/lesson-terraform-login.md"),
    (20, "terraform force-unlock",
     "Recover from a stale state lock left behind by an interrupted operation.",
     "lessons/lesson-terraform-force-unlock.md"),
]

CHAPTERS = [
    (1, "Setup & Terraform CLI",            [1, 2, 3, 4, 5, 6]),
    (2, "Core CLI Workflow",                [7, 8, 9, 10, 11, 12]),
    (3, "State, Import & Advanced CLI",     [13, 14, 15, 16, 17, 18, 19, 20]),
    (4, "Variables, Functions & Loops",     [21, 22]),
    (5, "Workspaces & Modules",             [23, 24]),
    (6, "Backends & Templates",             [25, 26]),
    (7, "Kubernetes & Helm",                [27, 28]),
    (8, "Debugging & Validation",           [29]),
    (9, "Drift & Multiple Environments",    [30, 31]),
    (10, "Testing, CI/CD & Best Practices", [32, 33, 34]),
    (11, "Capstone Project",                [35]),
    (12, "Packer & Terraformer",            [36, 37]),
    (13, "Secrets Management with Vault",   [38]),
]

# new guided tasks: (task id, lesson id, title, details file)
NEW_TASKS = [
    (31, 2,  "Guided Lab: terraform version",     "tasks/task-33.md"),
    (32, 3,  "Guided Lab: terraform fmt",         "tasks/task-34.md"),
    (33, 11, "Guided Lab: terraform show",        "tasks/task-35.md"),
    (34, 12, "Guided Lab: terraform output",      "tasks/task-36.md"),
    (35, 15, "Guided Lab: terraform console",     "tasks/task-37.md"),
    (36, 18, "Guided Lab: terraform providers",   "tasks/task-38.md"),
    (37, 19, "Guided Lab: terraform login & logout", "tasks/task-39.md"),
    (38, 20, "Guided Lab: terraform force-unlock",   "tasks/task-40.md"),
]


def main():
    lessons = json.loads((CONTENT / "lessons" / "lessons.json").read_text())
    tasks = json.loads((CONTENT / "tasks" / "tasks.json").read_text())

    # ---- lessons
    new_lessons = []
    chapter_of = {}
    for cid, _, lids in CHAPTERS:
        for lid in lids:
            chapter_of[lid] = cid
    for l in lessons:
        nid = REMAP[l["id"]]
        l["id"] = nid
        l["chapter"] = chapter_of.get(nid, l.get("chapter"))
        new_lessons.append(l)
    for lid, title, summary, file in NEW_LESSONS:
        new_lessons.append({
            "id": lid, "title": title, "summary": summary, "file": file,
            "status": "published", "chapter": chapter_of[lid],
        })
    new_lessons.sort(key=lambda l: l["id"])
    assert [l["id"] for l in new_lessons] == list(range(1, 39)), "lesson ids broken"

    # ---- tasks: remap lesson ids, add new guided tasks, renumber, sort by lesson
    old_challenges = [t for t in tasks if t["title"].startswith("Challenge")]
    new_tasks = []
    for t in tasks:
        if t["title"].startswith("Challenge"):
            continue
        t["lesson"] = REMAP[t["lesson"]]
        new_tasks.append(t)
    for tid, lid, title, details in NEW_TASKS:
        new_tasks.append({"id": 0, "lesson": lid, "title": title,
                          "details": details})
    for t in old_challenges:
        t["lesson"] = REMAP[t["lesson"]]
        new_tasks.append(t)
    new_tasks.sort(key=lambda t: t["lesson"])
    for i, t in enumerate(new_tasks, start=1):
        t["id"] = i

    # ---- write
    (CONTENT / "lessons" / "lessons.json").write_text(
        json.dumps(new_lessons, indent=1) + "\n")
    (CONTENT / "tasks" / "tasks.json").write_text(
        json.dumps(new_tasks, indent=1) + "\n")
    ch = [{"id": cid, "title": title, "lessons": lids}
          for cid, title, lids in CHAPTERS]
    (HERE / "chapters.json").write_text(json.dumps(ch, indent=1) + "\n")
    print(f"{len(new_lessons)} lessons, {len(new_tasks)} tasks, "
          f"{len(ch)} chapters written")


if __name__ == "__main__":
    main()
