#!/usr/bin/env python3
"""Door integrity for the dev skill.

The dev skill is a router: SKILL.md holds a table whose rows send the agent to
a leaf file. A row pointing at a leaf that was moved or renamed fails SILENTLY
at runtime -- the agent reads nothing and improvises. This check:

  1. fails when a leaf named in the door table (a backticked path ending in
     .md, in the row's last cell) does not exist under skills/dev/;
  2. warns about every top-level leaf of engineering/, golang/, rust/,
     python/ and java/ that neither the door table nor a door leaf reaches,
     so an orphan leaf is a decision, not an accident.

Usage: check_door.py [--root DIR]
"""
import argparse
import pathlib
import re
import sys

LEAF = re.compile(r"`([a-z0-9_/.-]+\.md)`")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=pathlib.Path(__file__).resolve().parent.parent)
    args = ap.parse_args()
    dev = pathlib.Path(args.root) / "plugins/dev/skills/dev"
    errors, warnings = [], []

    door = set()
    for line in (dev / "SKILL.md").read_text(encoding="utf-8").splitlines():
        if line.startswith("|") and not line.startswith("|---"):
            cells = line.split("|")
            if len(cells) > 2:
                door.update(LEAF.findall(cells[-2]))
    if not door:
        errors.append("no leaf found in the dev door table")
    for leaf in sorted(door):
        if not (dev / leaf).is_file():
            errors.append(f"door table routes to {leaf}, which does not exist")

    reached = set(door)
    for leaf in list(door):
        p = dev / leaf
        if p.is_file():
            for ref in LEAF.findall(p.read_text(encoding="utf-8")):
                for base in (p.parent, dev):
                    q = base / ref
                    if q.is_file():
                        reached.add(str(q.resolve().relative_to(dev.resolve())))
    for sub in ("engineering", "golang", "rust", "python", "java"):
        for p in sorted(dev.glob(f"{sub}/*.md")):
            rel = str(p.relative_to(dev))
            if rel not in reached:
                warnings.append(f"leaf {rel} is not reached from the door table")

    for w in warnings:
        print(f"warn: {w}")
    for e in errors:
        print(f"FAIL: {e}")
    if errors:
        return 1
    print(f"ok  : door routes {len(door)} leaves, all present")
    return 0


if __name__ == "__main__":
    sys.exit(main())
