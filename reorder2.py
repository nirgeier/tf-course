#!/usr/bin/env python3
"""Splice 4 new labs into the course and renumber everything.

New lessons: terraform plan -destroy & -refresh-only (ch2), terraform apply
flags (ch2), terraform import: CLI & HCL (ch3), terraform state mv/rm/replace
(ch3). Renumbering keeps lesson ids contiguous 1..42 in chapter order, which
build-site.py depends on.
"""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
CONTENT = HERE / "content"

REMAP = {
    1: 1, 2: 2, 3: 3, 4: 4, 5: 5, 6: 6, 7: 7, 8: 8, 9: 9, 10: 10,
    11: 11, 12: 12,
    13: 15, 14: 17, 15: 19, 16: 20, 17: 21, 18: 22, 19: 23, 20: 24,
    21: 25, 22: 26, 23: 27, 24: 28, 25: 29, 26: 30, 27: 31, 28: 32,
    29: 33, 30: 34, 31: 35, 32: 36, 33: 37, 34: 38, 35: 39, 36: 40,
    37: 41, 38: 42,
}

NEW_LESSONS = [
    (13, "terraform plan -destroy & -refresh-only",
     "Preview a full teardown safely and reconcile state with reality without config changes.",
     "lessons/lesson-terraform-plan-modes.md"),
    (14, "terraform apply: -auto-approve, -target & -replace",
     "Control what apply touches and whether you get asked - including the emergency flags.",
     "lessons/lesson-terraform-apply-flags.md"),
    (16, "terraform import: CLI & HCL",
     "Bring existing infrastructure under management with the import CLI command and the declarative import block.",
     "lessons/lesson-terraform-import-hcl.md"),
    (18, "terraform state mv, rm & replace",
     "Rename, detach and re-point resources in state - and their declarative moved/removed twins.",
     "lessons/lesson-terraform-state-mv-rm.md"),
]

CHAPTERS = [
    (1, "Setup & Terraform CLI",            [1, 2, 3, 4, 5, 6]),
    (2, "Core CLI Workflow",                [7, 8, 9, 10, 11, 12, 13, 14]),
    (3, "State, Import & Advanced CLI",     [15, 16, 17, 18, 19, 20, 21, 22, 23, 24]),
    (4, "Variables, Functions & Loops",     [25, 26]),
    (5, "Workspaces & Modules",             [27, 28]),
    (6, "Backends & Templates",             [29, 30]),
    (7, "Kubernetes & Helm",                [31, 32]),
    (8, "Debugging & Validation",           [33]),
    (9, "Drift & Multiple Environments",    [34, 35]),
    (10, "Testing, CI/CD & Best Practices", [36, 37, 38]),
    (11, "Capstone Project",                [39]),
    (12, "Packer & Terraformer",            [40, 41]),
    (13, "Secrets Management with Vault",   [42]),
]

# new guided tasks: (lesson id, title, details file)
NEW_TASKS = [
    (13, "Guided Lab: terraform plan -destroy & -refresh-only", "tasks/task-43.md"),
    (14, "Guided Lab: terraform apply flags",                   "tasks/task-44.md"),
    (16, "Guided Lab: terraform import - CLI & HCL",            "tasks/task-41.md"),
    (18, "Guided Lab: terraform state mv, rm & replace",        "tasks/task-42.md"),
]


def main():
    lessons = json.loads((CONTENT / "lessons" / "lessons.json").read_text())
    tasks = json.loads((CONTENT / "tasks" / "tasks.json").read_text())

    chapter_of = {lid: cid for cid, _, lids in CHAPTERS for lid in lids}

    new_lessons = []
    for l in lessons:
        l["id"] = REMAP[l["id"]]
        l["chapter"] = chapter_of.get(l["id"], l.get("chapter"))
        new_lessons.append(l)
    for lid, title, summary, file in NEW_LESSONS:
        new_lessons.append({
            "id": lid, "title": title, "summary": summary, "file": file,
            "status": "published", "chapter": chapter_of[lid],
        })
    new_lessons.sort(key=lambda l: l["id"])
    assert [l["id"] for l in new_lessons] == list(range(1, 43)), "lesson ids broken"

    new_tasks = []
    for t in tasks:
        t["lesson"] = REMAP[t["lesson"]]
        new_tasks.append(t)
    for lid, title, details in NEW_TASKS:
        new_tasks.append({"id": 0, "lesson": lid, "title": title,
                          "details": details})
    new_tasks.sort(key=lambda t: t["lesson"])
    for i, t in enumerate(new_tasks, start=1):
        t["id"] = i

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
