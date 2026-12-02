#!/usr/bin/env bash
# SessionStart (dev-rules): put LAW 42 in every session that opens inside a
# git repo, before any issue work starts -- the rule has to be in context the
# moment an unrelated fix turns up, not only once the dev skill is loaded
# (issue #41). Fires on every source (startup/resume/clear/compact), so a
# compacted session gets it back.
# Context only -- this hook never blocks anything.
set -euo pipefail

cat >/dev/null 2>&1 || true   # the event payload is not needed
command -v jq >/dev/null 2>&1 || exit 0

. "$(dirname "${BASH_SOURCE[0]}")/lib/detect.sh"
dr_enabled || exit 0

git -C "${CLAUDE_PROJECT_DIR:-.}" rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0

jq -n '{hookSpecificOutput:{hookEventName:"SessionStart",additionalContext:"dev-rules LAW 42 -- a fix or subject the current issue does not need (seen in passing, a cleanup, another area) never goes on this issue branch, not even as its own commit. Propose it in one line as a new issue plus a separate session (a rule against unasked issues forbids creating, not proposing). After the yes: `gh issue list --state all --search \"<terms>\"`, create the issue only if none covers it, start the session with a self-contained brief titled `TYPE - #N title` (no session tool -> give the user the brief and title). Full rule: dev skill, engineering/rules/flow.md."}}'
