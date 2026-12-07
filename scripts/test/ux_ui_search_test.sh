#!/usr/bin/env bash
# Smoke test for the ux-ui catalog engine: a domain search and a design
# system both answer, and an unmatched query does not crash.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPTS="$HERE/../../plugins/ux-ui/skills/ux-ui/scripts"
fail=0
chk() { if eval "$1"; then echo "ok  : $2"; else echo "FAIL: $2"; fail=1; fi; }

out="$(cd "$SCRIPTS" && python3 search.py "dashboard fintech" --max-results 2 2>&1)"; rc=$?
chk '[ "$rc" = 0 ]' "domain search exits 0"
chk 'grep -q "Found:" <<<"$out"' "domain search reports results"

out="$(cd "$SCRIPTS" && python3 search.py "saas" --design-system -p Demo 2>&1)"; rc=$?
chk '[ "$rc" = 0 ]' "design system exits 0"
chk 'grep -q "RECOMMENDED DESIGN SYSTEM" <<<"$out"' "design system prints its header"

out="$(cd "$SCRIPTS" && python3 search.py "zzzz-no-match-zzzz" 2>&1)"; rc=$?
chk '[ "$rc" = 0 ]' "unmatched query exits 0"

exit $fail
