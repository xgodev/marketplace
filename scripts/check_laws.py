#!/usr/bin/env python3
"""LAW registry integrity for the dev engineering rules.

The LAWs are numbered globally and cited by number from the language leaves,
so a number must never vanish, repeat, or point at nothing. For
plugins/dev/skills/dev/engineering this check enforces:

  1. every LAW is defined exactly once, in one group file (rules/<group>.md,
     a numbered "N. **Title.**" item under its "## LAWs" heading);
  2. numbers run 1..max with no gap (never renumber);
  3. rules.md (the index) lists each LAW once, under the section of the group
     that defines it;
  4. every group has its excuses file (rules/excuses/<group>.md);
  5. every "LAW N" cited anywhere under skills/dev/ exists.

Usage: check_laws.py [--root DIR]
"""
import argparse
import pathlib
import re
import sys

DEF = re.compile(r"^(\d+)\. \*\*")
IDX = re.compile(r"^- LAW (\d+)\b")
SECTION = re.compile(r"^## .*`rules/([a-z-]+)\.md`")
CITE = re.compile(r"\bLAWs? (\d+)\b")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=pathlib.Path(__file__).resolve().parent.parent)
    args = ap.parse_args()
    dev = pathlib.Path(args.root) / "plugins/dev/skills/dev"
    eng = dev / "engineering"
    errors = []

    defined = {}  # law -> group
    for g in sorted((eng / "rules").glob("*.md")):
        group = g.stem
        in_laws = False
        for line in g.read_text(encoding="utf-8").splitlines():
            if line.startswith("## "):
                in_laws = line.strip() == "## LAWs"
                continue
            m = DEF.match(line)
            if in_laws and m:
                n = int(m.group(1))
                if n in defined:
                    errors.append(f"LAW {n} defined twice ({defined[n]} and {group})")
                defined[n] = group
        if not (eng / "rules" / "excuses" / f"{group}.md").is_file():
            errors.append(f"group '{group}' has no excuses file rules/excuses/{group}.md")

    if not defined:
        errors.append("no LAW definitions found")
    else:
        missing = sorted(set(range(1, max(defined) + 1)) - set(defined))
        if missing:
            errors.append(f"LAW numbers missing (renumbered or deleted?): {missing}")

    indexed = {}
    section = None
    for line in (eng / "rules.md").read_text(encoding="utf-8").splitlines():
        s = SECTION.match(line)
        if s:
            section = s.group(1)
            continue
        if line.startswith("## "):
            section = None
            continue
        m = IDX.match(line)
        if m:
            n = int(m.group(1))
            if n in indexed:
                errors.append(f"LAW {n} indexed twice in rules.md")
            indexed[n] = section
    for n, group in sorted(defined.items()):
        if n not in indexed:
            errors.append(f"LAW {n} ({group}) has no index line in rules.md")
        elif indexed[n] != group:
            errors.append(f"LAW {n} is defined in {group}.md but indexed under {indexed[n]}")
    for n in sorted(set(indexed) - set(defined)):
        errors.append(f"rules.md indexes LAW {n}, which no group defines")

    for p in sorted(dev.rglob("*.md")):
        for i, line in enumerate(p.read_text(encoding="utf-8").splitlines(), 1):
            for m in CITE.finditer(line):
                n = int(m.group(1))
                if defined and n not in defined:
                    errors.append(f"{p.relative_to(dev)}:{i} cites LAW {n}, which does not exist")

    for e in errors:
        print(f"FAIL: {e}")
    if errors:
        return 1
    print(f"ok  : LAW registry consistent ({len(defined)} LAWs, {len(set(defined.values()))} groups)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
