#!/usr/bin/env bash
# Feeds hook-input JSON to skill-gate.sh and asserts deny/allow (issue #65):
# a code file is never written before the session invoked the dev skill.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GUARD="$HERE/../dev-rules/skill-gate.sh"
SBX="$(mktemp -d)"; export CLAUDE_PROJECT_DIR="$SBX"
trap 'rm -rf "$SBX"' EXIT
unset DEV_RULES_OFF
fail=0
denied() { grep -q '"permissionDecision":"deny"' <<<"$1"; }
ok()   { echo "ok  : $1"; }
bad()  { echo "FAIL: $1"; fail=1; }
expect_deny()  { if denied "$2"; then ok "$1"; else bad "$1 (expected deny): $2"; fi; }
expect_allow() { if denied "$2"; then bad "$1 (expected allow): $2"; else ok "$1"; fi; }

NO_SKILL="$SBX/no-skill.jsonl"
WITH_SKILL="$SBX/with-skill.jsonl"
WITH_SLASH="$SBX/with-slash.jsonl"
OTHER_SKILL="$SBX/other-skill.jsonl"
# Real transcript lines (shape copied from a Claude Code session .jsonl).
printf '%s\n' '{"type":"user","message":{"role":"user","content":"fix it"}}' > "$NO_SKILL"
{ cat "$NO_SKILL"
  printf '%s\n' '{"type":"assistant","message":{"role":"assistant","content":[{"type":"tool_use","id":"toolu_1","name":"Skill","input":{"skill":"dev:dev"},"caller":{"type":"direct"}}]}}'
} > "$WITH_SKILL"
printf '%s\n' '{"type":"user","message":{"role":"user","content":"<command-name>/dev:dev</command-name>"}}' > "$WITH_SLASH"
printf '%s\n' '{"type":"assistant","message":{"role":"assistant","content":[{"type":"tool_use","id":"toolu_2","name":"Skill","input":{"skill":"ux-ui:ux-ui"}}]}}' > "$OTHER_SKILL"
# A transcript that only MENTIONS the skill in prose does not count.
MENTION="$SBX/mention.jsonl"
printf '%s\n' '{"type":"user","message":{"role":"user","content":"please invoke \"skill\":\"dev:dev\" later"}}' > "$MENTION"

edit() { # tool transcript path
  jq -nc --arg t "$1" --arg tp "$2" --arg p "$3" \
    '{tool_name:$t, transcript_path:$tp, cwd:env.CLAUDE_PROJECT_DIR, tool_input:{file_path:$p, old_string:"a", new_string:"b", content:"x"}}' | bash "$GUARD"
}
bash_cmd() { # transcript command
  jq -nc --arg tp "$1" --arg c "$2" \
    '{tool_name:"Bash", transcript_path:$tp, cwd:env.CLAUDE_PROJECT_DIR, tool_input:{command:$c}}' | bash "$GUARD"
}

# 1. Code files are denied before the skill, for every write tool.
for f in internal/app/svc.go src/main.rs ui/app.slint pkg/x.py src/Main.java app/A.kt web/a.ts web/a.tsx web/a.js; do
  expect_deny "Write $f without the skill" "$(edit Write "$NO_SKILL" "$SBX/$f")"
done
expect_deny "Edit without the skill"      "$(edit Edit "$NO_SKILL" "$SBX/internal/x.go")"
expect_deny "MultiEdit without the skill" "$(edit MultiEdit "$NO_SKILL" "$SBX/internal/x.go")"
# Test files are code too: RED-first starts after the skill.
expect_deny "test file without the skill" "$(edit Write "$NO_SKILL" "$SBX/internal/x_test.go")"
# Inside an isolated clone as well.
expect_deny "code in .solvers clone" "$(edit Write "$NO_SKILL" "$SBX/.solvers/i1/cmd/main.go")"

# 2. The deny names the skill and what to do.
out="$(edit Write "$NO_SKILL" "$SBX/internal/x.go")"
if grep -q 'dev:dev' <<<"$out" && grep -qi 'leaf' <<<"$out" && grep -q 'skill_gate' <<<"$out"; then
  ok "deny tells to invoke dev:dev, follow the language leaf, names the opt-out"
else bad "deny message incomplete: $out"; fi

# 3. After the skill (tool call or slash command): allowed.
expect_allow "Write after Skill dev:dev"     "$(edit Write "$WITH_SKILL" "$SBX/internal/x.go")"
expect_allow "Edit after /dev:dev"           "$(edit Edit "$WITH_SLASH" "$SBX/internal/x.go")"
expect_deny  "another skill does not count"  "$(edit Write "$OTHER_SKILL" "$SBX/internal/x.go")"
expect_deny  "a prose mention does not count" "$(edit Write "$MENTION" "$SBX/internal/x.go")"

# 4. Non-code files pass without the skill.
for f in README.md docs/a.md config.yaml go.mod package.json .github/workflows/ci.yml; do
  expect_allow "Write $f without the skill" "$(edit Write "$NO_SKILL" "$SBX/$f")"
done

# 5. .mode-feature and .red-first-unlocked do NOT unlock it.
mkdir -p "$SBX/.dev-rules"; touch "$SBX/.dev-rules/.mode-feature" "$SBX/.dev-rules/.red-first-unlocked"
expect_deny ".mode-feature does not unlock" "$(edit Write "$NO_SKILL" "$SBX/internal/x.go")"
rm -f "$SBX/.dev-rules/.mode-feature" "$SBX/.dev-rules/.red-first-unlocked"

# 6. Bash commands that WRITE a code file.
expect_deny "redirect > into .go"     "$(bash_cmd "$NO_SKILL" "echo 'package x' > internal/x.go")"
expect_deny "append >> into .py"      "$(bash_cmd "$NO_SKILL" "printf x >> src/a.py")"
expect_deny "heredoc cat > .rs"       "$(bash_cmd "$NO_SKILL" "cat > src/lib.rs <<'EOF'
fn main() {}
EOF")"
expect_deny "tee into .ts"            "$(bash_cmd "$NO_SKILL" "echo x | tee -a web/a.ts")"
expect_deny "sed -i on .java"         "$(bash_cmd "$NO_SKILL" "sed -i '' 's/a/b/' src/Main.java")"
expect_deny "cp onto .go"             "$(bash_cmd "$NO_SKILL" "cp /tmp/x internal/x.go")"
expect_deny "cd then write"           "$(bash_cmd "$NO_SKILL" "cd internal && echo x > y.go")"
expect_allow "Bash write after skill" "$(bash_cmd "$WITH_SKILL" "echo x > internal/x.go")"

# 7. Bash that only READS code, or writes non-code: allowed.
expect_allow "cat a .go"              "$(bash_cmd "$NO_SKILL" "cat internal/x.go")"
expect_allow "grep code to a .txt"    "$(bash_cmd "$NO_SKILL" "grep -rn foo internal/x.go > /tmp/out.txt")"
expect_allow "go test 2>&1"           "$(bash_cmd "$NO_SKILL" "go test ./... 2>&1 | tail")"
expect_allow "sed (no -i) on .go"     "$(bash_cmd "$NO_SKILL" "sed -n 1,10p internal/x.go")"
expect_allow "cp a .go elsewhere"     "$(bash_cmd "$NO_SKILL" "cp internal/x.go /tmp/backup.txt")"

# 8. Kill switches and per-repo opt-out.
touch "$SBX/.dev-rules/.off"
expect_allow ".dev-rules/.off" "$(edit Write "$NO_SKILL" "$SBX/internal/x.go")"
rm -f "$SBX/.dev-rules/.off"
expect_allow "DEV_RULES_OFF=1" "$(DEV_RULES_OFF=1 edit Write "$NO_SKILL" "$SBX/internal/x.go")"
printf '%s' '{"skill_gate": false}' > "$SBX/.dev-rules.json"
expect_allow "skill_gate:false" "$(edit Write "$NO_SKILL" "$SBX/internal/x.go")"
rm -f "$SBX/.dev-rules.json"

# 8b. Project-declared extra skills (required_skills): dev:dev stays required.
printf '%s' '{"required_skills": ["stack:dev", "qa:rules"]}' > "$SBX/.dev-rules.json"
BOTH="$SBX/both.jsonl"; ALL="$SBX/all.jsonl"; EXTRA_ONLY="$SBX/extra-only.jsonl"
{ cat "$WITH_SKILL"
  printf '%s\n' '{"type":"assistant","message":{"role":"assistant","content":[{"type":"tool_use","id":"toolu_3","name":"Skill","input":{"skill":"stack:dev","args":"go"}}]}}'
} > "$BOTH"
{ cat "$BOTH"; printf '%s\n' '{"type":"user","message":{"role":"user","content":"<command-name>/qa:rules</command-name>"}}'; } > "$ALL"
{ printf '%s\n' '{"type":"assistant","message":{"role":"assistant","content":[{"type":"tool_use","id":"toolu_4","name":"Skill","input":{"skill":"stack:dev"}}]}}'
  printf '%s\n' '{"type":"assistant","message":{"role":"assistant","content":[{"type":"tool_use","id":"toolu_5","name":"Skill","input":{"skill":"qa:rules"}}]}}'
} > "$EXTRA_ONLY"
out="$(edit Write "$WITH_SKILL" "$SBX/internal/x.go")"
expect_deny "dev:dev alone is not enough when extras are declared" "$out"
if grep -q 'stack:dev' <<<"$out" && grep -q 'qa:rules' <<<"$out"; then ok "deny names every missing skill"; else bad "deny must name missing skills: $out"; fi
out="$(edit Write "$BOTH" "$SBX/internal/x.go")"
expect_deny "one extra still missing" "$out"
if grep -q 'qa:rules' <<<"$out" && ! grep -q '\\"stack:dev\\"' <<<"$out"; then ok "deny names only the missing one"; else bad "deny should name only qa:rules: $out"; fi
expect_allow "all required skills invoked" "$(edit Write "$ALL" "$SBX/internal/x.go")"
expect_deny  "extras without dev:dev"      "$(edit Write "$EXTRA_ONLY" "$SBX/internal/x.go")"
expect_allow "extras never gate non-code"  "$(edit Write "$WITH_SKILL" "$SBX/README.md")"
rm -f "$SBX/.dev-rules.json"

# 9. No transcript to read: fail open, with a warning.
out="$(edit Write "" "$SBX/internal/x.go")"
expect_allow "no transcript_path" "$out"
if grep -q 'additionalContext' <<<"$out"; then ok "missing transcript warns"; else bad "missing transcript must warn: $out"; fi
expect_allow "unreadable transcript" "$(edit Write "$SBX/nope.jsonl" "$SBX/internal/x.go")"

# 10. Other tools and malformed stdin: clean allow.
out="$(jq -nc --arg tp "$NO_SKILL" '{tool_name:"Read", transcript_path:$tp, tool_input:{file_path:"internal/x.go"}}' | bash "$GUARD")"
expect_allow "Read is not a write" "$out"
printf '%s' 'not-json' | bash "$GUARD" >/dev/null 2>&1; rc=$?
if [ "$rc" = 0 ]; then ok "malformed stdin exits 0"; else bad "malformed stdin exit $rc"; fi

# 11. No jq: allow with a warning.
NOJQ="$SBX/nojq"; mkdir -p "$NOJQ"
for b in bash cat dirname grep sed tr wc head printf; do
  p="$(command -v "$b" 2>/dev/null)" && [ -x "$p" ] && ln -sf "$p" "$NOJQ/$b"
done
out="$(printf '%s' '{"tool_name":"Write"}' | PATH="$NOJQ" "$NOJQ/bash" "$GUARD")"
if grep -q '"allow"' <<<"$out" && grep -qi 'jq' <<<"$out"; then ok "no jq -> allow + warning"; else bad "no jq: $out"; fi

exit $fail
