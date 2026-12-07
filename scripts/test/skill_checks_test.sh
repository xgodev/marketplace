#!/usr/bin/env bash
# check_laws.py and check_door.py pass on this repository and fail, with a
# message naming the defect, on a broken copy of it.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
S="$ROOT/scripts"
SBX="$(mktemp -d)"; trap 'rm -rf "$SBX"' EXIT
DEV="$SBX/r/plugins/dev/skills/dev"
fail=0
chk() { if eval "$1"; then echo "ok  : $2"; else echo "FAIL: $2"; fail=1; fi; }
copy() { rm -rf "$SBX/r"; mkdir -p "$SBX/r/plugins/dev"; cp -R "$ROOT/plugins/dev/skills" "$SBX/r/plugins/dev/"; }

# Green on the real repository.
chk 'python3 "$S/check_laws.py" >/dev/null' "LAW registry passes on the repo"
chk 'python3 "$S/check_door.py" >/dev/null' "dev door passes on the repo"

# LAW registry: a missing index line, a gap, a duplicate, a dangling citation.
copy
sed -i.bak '/^- LAW 43 /d' "$DEV/engineering/rules.md"
out="$(python3 "$S/check_laws.py" --root "$SBX/r")"; rc=$?
chk '[ "$rc" -ne 0 ] && grep -q "LAW 43 (flow) has no index line" <<<"$out"' "missing index line is reported"
copy
sed -i.bak 's/^43\. \*\*/430. **/' "$DEV/engineering/rules/flow.md"
out="$(python3 "$S/check_laws.py" --root "$SBX/r")"
chk 'grep -q "LAW numbers missing.*43" <<<"$out"' "a renumbered LAW leaves a reported gap"
copy
printf '\n## LAWs\n\n1. **Duplicate.** text\n' >> "$DEV/engineering/rules/debugging.md"
out="$(python3 "$S/check_laws.py" --root "$SBX/r")"
chk 'grep -q "LAW 1 defined twice" <<<"$out"' "a LAW defined twice is reported"
copy
printf '\nSee LAW 999 for details.\n' >> "$DEV/rust/rules.md"
out="$(python3 "$S/check_laws.py" --root "$SBX/r")"
chk 'grep -q "rust/rules.md:.* cites LAW 999, which does not exist" <<<"$out"' "dangling LAW citation is reported"

# Door: a door row routing to a renamed leaf fails.
copy
mv "$DEV/java/rules.md" "$DEV/java/java.md"
out="$(python3 "$S/check_door.py" --root "$SBX/r")"; rc=$?
chk '[ "$rc" -ne 0 ] && grep -q "routes to java/rules.md, which does not exist" <<<"$out"' "door row to a missing leaf is reported"

exit $fail
