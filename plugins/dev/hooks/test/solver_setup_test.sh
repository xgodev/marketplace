#!/usr/bin/env bash
# solver-setup.sh against a local bare origin: clone (never worktree), branch
# base per declared flow, push, idempotent re-run, prerequisites, run: line.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SETUP="$HERE/../dev-rules/solver-setup.sh"
SBX="$(cd "$(mktemp -d)" && pwd -P)"; trap 'rm -rf "$SBX"' EXIT
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
fail=0
ok()  { echo "ok  : $1"; }
bad() { echo "FAIL: $1"; fail=1; }
g() { git -C "$@"; }

# origin: main (tagged v1.0.0), release/v1.0.0 (shipped), release/v1.1.0 and
# release/v1.0.1 (not shipped -> v1.1.0 is the active one), develop.
ORIGIN="$SBX/origin.git"; SEED="$SBX/seed"
git init -q --bare -b main "$ORIGIN"
git init -q -b main "$SEED"; g "$SEED" commit -q --allow-empty -m init; g "$SEED" tag v1.0.0
for b in release/v1.0.0 release/v1.0.1 release/v1.1.0 develop; do
  g "$SEED" switch -q -c "$b" main; g "$SEED" commit -q --allow-empty -m "$b"
done
g "$SEED" remote add origin "$ORIGIN"; g "$SEED" push -q --all origin; g "$SEED" push -q --tags origin
MAIN="$SBX/main"; git clone -q "$ORIGIN" "$MAIN"
tip() { g "$ORIGIN" rev-parse "$1"; }
setup() { (cd "$MAIN" && bash "$SETUP" "$@" 2>&1); }

# 1. No flow declared: branch from the default branch, pushed, .solvers/ ignored.
out="$(setup issue-1 feature/issue-1)"; rc=$?
if [ "$rc" = 0 ] && [ -d "$MAIN/.solvers/issue-1/.git" ]; then ok "clone created with its own .git"; else bad "clone not created (rc=$rc): $out"; fi
if [ "$(g "$MAIN/.solvers/issue-1" rev-parse HEAD)" = "$(tip main)" ] && [ "$(tip feature/issue-1 2>/dev/null)" = "$(tip main)" ]; then ok "branch cut from main and pushed"; else bad "branch base/push wrong: $out"; fi
if g "$MAIN" check-ignore -q .solvers/issue-1 && [ -z "$(g "$MAIN" status --porcelain)" ]; then ok ".solvers/ ignored, main folder clean"; else bad ".solvers/ not ignored: $(g "$MAIN" status --porcelain)"; fi
grep -q "^clone: $MAIN/.solvers/issue-1$" <<<"$out" && ok "prints the absolute clone path" || bad "clone path missing: $out"

# 2. Re-run completes what is missing (the remote branch was deleted) and keeps the rest.
g "$ORIGIN" branch -q -D feature/issue-1
out="$(setup issue-1)"; rc=$?
if [ "$rc" = 0 ] && [ -n "$(tip feature/issue-1 2>/dev/null)" ]; then ok "re-run without branch re-pushes the clone's branch"; else bad "re-run (rc=$rc): $out"; fi
out="$(setup issue-1 feature/issue-1)"; rc=$?
if [ "$rc" = 0 ] && ! grep -q "cloned\|created\|pushed" <<<"$out"; then ok "re-run with nothing missing changes nothing"; else bad "idempotent re-run (rc=$rc): $out"; fi

# 3. release-train: the active release is the highest untagged release/*.
printf '{"git_flow": "release-train"}' > "$MAIN/.dev-rules.json"
out="$(setup issue-2 bug/issue-2)"
if [ "$(g "$MAIN/.solvers/issue-2" rev-parse HEAD)" = "$(tip release/v1.1.0)" ]; then ok "release-train: cut from the active release"; else bad "release-train base: $out"; fi
out="$(setup issue-3 hotfix/issue-3)"
if [ "$(g "$MAIN/.solvers/issue-3" rev-parse HEAD)" = "$(tip main)" ]; then ok "release-train: hotfix cut from main"; else bad "hotfix base: $out"; fi

# 4. gitflow: features from develop, fixes from main; --base wins.
printf '{"git_flow": "gitflow"}' > "$MAIN/.dev-rules.json"
setup issue-4 feature/issue-4 >/dev/null
[ "$(g "$MAIN/.solvers/issue-4" rev-parse HEAD)" = "$(tip develop)" ] && ok "gitflow: feature cut from develop" || bad "gitflow feature base"
setup issue-5 bug/issue-5 >/dev/null
[ "$(g "$MAIN/.solvers/issue-5" rev-parse HEAD)" = "$(tip main)" ] && ok "gitflow: bug cut from main" || bad "gitflow bug base"
setup issue-6 chore/issue-6 --base origin/release/v1.0.1 >/dev/null
[ "$(g "$MAIN/.solvers/issue-6" rev-parse HEAD)" = "$(tip release/v1.0.1)" ] && ok "--base overrides the flow" || bad "--base ignored"

# 5. Prerequisites run in the clone; solver_run becomes the absolute run: line.
printf '{"solver_setup": "touch prereq.done", "solver_run": "make run"}' > "$MAIN/.dev-rules.json"
out="$(setup issue-7 feature/issue-7)"
[ -f "$MAIN/.solvers/issue-7/prereq.done" ] && ok "solver_setup runs inside the clone" || bad "prerequisites not run: $out"
grep -qF "run: cd \"$MAIN/.solvers/issue-7\" && make run" <<<"$out" && ok "prints the absolute run: line" || bad "run line: $out"

# 6. Refusals.
out="$(setup issue-8)"; rc=$?
[ "$rc" = 2 ] && grep -q "name the branch" <<<"$out" && ok "a new clone needs a branch" || bad "missing branch (rc=$rc): $out"
out="$(cd "$MAIN/.solvers/issue-1" && bash "$SETUP" x feature/x 2>&1)"; rc=$?
[ "$rc" != 0 ] && grep -q "main folder" <<<"$out" && ok "refuses to run inside a clone" || bad "ran inside a clone (rc=$rc): $out"
mkdir -p "$MAIN/.solvers/wt"; echo "gitdir: /x" > "$MAIN/.solvers/wt/.git"
out="$(setup wt feature/wt)"; rc=$?
[ "$rc" != 0 ] && grep -q "worktree" <<<"$out" && ok "refuses a worktree as workspace" || bad "worktree accepted (rc=$rc): $out"

exit $fail
