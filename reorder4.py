#!/usr/bin/env python3
"""Add the 'terraform data: data sources' lab and renumber everything.

The new lesson slots into chapter 4 (Variables, Functions & Loops -> now
'Variables, Functions, Loops & Data') right after Functions. Renumbering
keeps lesson ids contiguous 1..42 in chapter order.
"""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
CONTENT = HERE / "content"

# old id -> new id (new data lab takes 26; everything >= 26 shifts by +1)
REMAP = {i: (i if i < 26 else i + 1) for i in range(1, 42)}
REMAP.update({24: 24, 25: 25})   # unchanged, explicit for clarity

NEW_LESSON = {
    "id": 26,
    "title": "terraform data: data sources",
    "summary": ("Read existing infrastructure, other stacks and the outside "
                "world into configuration - data blocks, for_each data, "
                "terraform_remote_state, http/external and the data-vs-variable "
                "decision."),
    "file": "lessons/lesson-terraform-data.md",
    "status": "published",
    "chapter": 4,
}

NEW_TASK = {"lesson": 26, "title": "Guided Lab: Terraform data sources",
            "details": "tasks/task-45.md"}

CHAPTERS = [
    (1, "Setup & Terraform CLI",            [1, 2, 3, 4, 5, 6]),
    (2, "Core CLI Workflow",                [7, 8, 9, 10, 11, 12, 13, 14]),
    (3, "State, Import & Advanced CLI",     [15, 16, 17, 18, 19, 20, 21, 22, 23]),
    (4, "Variables, Functions, Loops & Data", [24, 25, 26]),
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


def main():
    lessons = json.loads((CONTENT / "lessons" / "lessons.json").read_text())
    tasks = json.loads((CONTENT / "tasks" / "tasks.json").read_text())

    chapter_of = {lid: cid for cid, _, lids in CHAPTERS for lid in lids}

    new_lessons = []
    for l in lessons:
        l["id"] = REMAP[l["id"]]
        l["chapter"] = chapter_of.get(l["id"], l.get("chapter"))
        new_lessons.append(l)
    new_lessons.append(dict(NEW_LESSON))
    new_lessons.sort(key=lambda l: l["id"])
    assert [l["id"] for l in new_lessons] == list(range(1, 43)), "lesson ids broken"

    new_tasks = []
    for t in tasks:
        t["lesson"] = REMAP[t["lesson"]]
        new_tasks.append(t)
    new_tasks.append({"id": 0, **NEW_TASK})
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
