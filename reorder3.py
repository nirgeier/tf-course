#!/usr/bin/env python3
"""Combine the two overlapping import labs (old ids 15 + 16) into one.

The combined lesson lives at lessons/lesson-09.md (concepts + TerraformLabs
hands-on lab) with a single merged guided task. Renumbering keeps lesson ids
contiguous 1..41 in chapter order.
"""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
CONTENT = HERE / "content"

# old id -> new id (old 15 and 16 collapse into new 15)
REMAP = {
    1: 1, 2: 2, 3: 3, 4: 4, 5: 5, 6: 6, 7: 7, 8: 8, 9: 9, 10: 10,
    11: 11, 12: 12, 13: 13, 14: 14, 15: 15,
    17: 16, 18: 17, 19: 18, 20: 19, 21: 20, 22: 21, 23: 22, 24: 23,
    25: 24, 26: 25, 27: 26, 28: 27, 29: 28, 30: 29, 31: 30, 32: 31,
    33: 32, 34: 33, 35: 34, 36: 35, 37: 36, 38: 37, 39: 38, 40: 39,
    41: 40, 42: 41,
}

CHAPTERS = [
    (1, "Setup & Terraform CLI",            [1, 2, 3, 4, 5, 6]),
    (2, "Core CLI Workflow",                [7, 8, 9, 10, 11, 12, 13, 14]),
    (3, "State, Import & Advanced CLI",     [15, 16, 17, 18, 19, 20, 21, 22, 23]),
    (4, "Variables, Functions & Loops",     [24, 25]),
    (5, "Workspaces & Modules",             [26, 27]),
    (6, "Backends & Templates",             [28, 29]),
    (7, "Kubernetes & Helm",                [30, 31]),
    (8, "Debugging & Validation",           [32]),
    (9, "Drift & Multiple Environments",    [33, 34]),
    (10, "Testing, CI/CD & Best Practices", [35, 36, 37]),
    (11, "Capstone Project",                [38]),
    (12, "Packer & Terraformer",            [39, 40]),
    (13, "Secrets Management with Vault",   [41]),
]


def main():
    lessons = json.loads((CONTENT / "lessons" / "lessons.json").read_text())
    tasks = json.loads((CONTENT / "tasks" / "tasks.json").read_text())

    chapter_of = {lid: cid for cid, _, lids in CHAPTERS for lid in lids}

    new_lessons = []
    for l in lessons:
        if l["id"] == 16:          # absorbed into the combined lesson 15
            continue
        if l["id"] == 15:
            l["title"] = "terraform import: CLI, HCL & Hands-On"
            l["summary"] = ("Bring existing infrastructure under management - "
                            "with the import CLI command, the declarative import "
                            "block, and a full hands-on namespace lab.")
            l["file"] = "lessons/lesson-09.md"
        l["id"] = REMAP[l["id"]]
        l["chapter"] = chapter_of.get(l["id"], l.get("chapter"))
        new_lessons.append(l)
    new_lessons.sort(key=lambda l: l["id"])
    assert [l["id"] for l in new_lessons] == list(range(1, 42)), "lesson ids broken"

    new_tasks = []
    seen_import = False
    for t in tasks:
        if t["lesson"] == 16:      # merged into the single import guided lab
            continue
        if t["lesson"] == 15 and not seen_import:
            t["title"] = "Guided Lab: terraform import - CLI, HCL & Hands-On"
            t["details"] = "tasks/task-09.md"
            seen_import = True
        t["lesson"] = REMAP[t["lesson"]]
        new_tasks.append(t)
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
