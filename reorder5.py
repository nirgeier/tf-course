#!/usr/bin/env python3
"""Add two functions labs after 'Functions: count, for_each & Loops'.

New lessons: 'Functions: strings, collections & numbers' (id 26) and
'Functions: conditionals, try/can & conversions' (id 27); chapter 4 becomes
'Variables, Functions, Loops & Data' -> keep title, it now holds 5 labs.
Renumbering keeps lesson ids contiguous 1..44 in chapter order.
"""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
CONTENT = HERE / "content"

# old id -> new id: 25 stays, new labs take 26+27, everything >= 26 shifts +2
REMAP = {i: i for i in range(1, 26)}
REMAP.update({i: i + 2 for i in range(26, 43)})

NEW_LESSONS = [
    {"id": 26,
     "title": "Functions: strings, collections & numbers",
     "summary": ("The everyday function library drilled with console "
                 "one-liners: strings, collections, numeric conversions, "
                 "filesystem guards and CIDR math."),
     "file": "lessons/lesson-terraform-functions-a.md"},
    {"id": 27,
     "title": "Functions: conditionals, try/can & conversions",
     "summary": ("Decisions in configuration: conditional expressions, "
                 "try()/can() safe evaluation, type constraints and "
                 "fallback chains."),
     "file": "lessons/lesson-terraform-functions-b.md"},
]
for l in NEW_LESSONS:
    l["status"] = "published"
    l["chapter"] = 4

NEW_TASKS = [
    {"lesson": 26, "title": "Guided Lab: String, Collection & Numeric Functions",
     "details": "tasks/task-46.md"},
    {"lesson": 27, "title": "Guided Lab: Conditionals, try/can & Type Conversions",
     "details": "tasks/task-47.md"},
]

CHAPTERS = [
    (1, "Setup & Terraform CLI",            [1, 2, 3, 4, 5, 6]),
    (2, "Core CLI Workflow",                [7, 8, 9, 10, 11, 12, 13, 14]),
    (3, "State, Import & Advanced CLI",     [15, 16, 17, 18, 19, 20, 21, 22, 23]),
    (4, "Variables, Functions, Loops & Data", [24, 25, 26, 27, 28]),
    (5, "Workspaces & Modules",             [29, 30]),
    (6, "Backends & Templates",             [31, 32]),
    (7, "Kubernetes & Helm",                [33, 34]),
    (8, "Debugging & Validation",           [35]),
    (9, "Drift & Multiple Environments",    [36, 37]),
    (10, "Testing, CI/CD & Best Practices", [38, 39, 40]),
    (11, "Capstone Project",                [41]),
    (12, "Packer & Terraformer",            [42, 43]),
    (13, "Secrets Management with Vault",   [44]),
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
    new_lessons.extend(dict(l) for l in NEW_LESSONS)
    new_lessons.sort(key=lambda l: l["id"])
    assert [l["id"] for l in new_lessons] == list(range(1, 45)), "lesson ids broken"

    new_tasks = []
    for t in tasks:
        t["lesson"] = REMAP[t["lesson"]]
        new_tasks.append(t)
    new_tasks.extend({"id": 0, **t} for t in NEW_TASKS)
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
