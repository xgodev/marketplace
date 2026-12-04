#!/usr/bin/env bash
# dev-rules main-folder guard (OPT-IN, language-agnostic).
# Enforces the isolated-workspace flow: when a project sets
#   {"main_folder_guard": true} in .dev-rules.json
# work must happen inside .solvers/<name>/ clones (git clone, own .git --
# NEVER git worktree, which registers its branch in the main .git and breaks
# checkouts there; `git worktree add` is denied) -- Edit/Write targeting
# the MAIN working tree is denied, and so are bare mutating VCS commands
# whose working tree is the main folder. Keyed off what the operation
# TARGETS, never the session root. Reads/greps are never blocked. A Bash
# command that WRITES into the main tree (redirect, tee, touch, mkdir, cp/mv,
# sed -i, ...) is denied like Edit/Write.
# Exempt: .solvers/**, .claude/**, .git/**, the .dev-rules/.off kill switch,
# and paths outside the project root. Control files live in the clone: a
# root .dev-rules/ sentinel is denied, pointing at .solvers/<name>/.dev-rules/.
set -euo pipefail

input="$(cat)"

if ! command -v jq >/dev/null 2>&1; then
  printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"allow","additionalContext":"dev-rules main-folder guard skipped: jq not found on PATH."}}'
  exit 0
fi
printf '%s' "$input" | jq -e . >/dev/null 2>&1 || exit 0

tool="$(printf '%s' "$input" | jq -r '.tool_name // empty')"
proj="${CLAUDE_PROJECT_DIR:-$(printf '%s' "$input" | jq -r '.cwd // "."')}"

. "$(dirname "${BASH_SOURCE[0]}")/lib/detect.sh"
dr_enabled || exit 0
# OPT-IN: only projects that explicitly enable it are gated.
[ "$(dr_config '.main_folder_guard' 'false')" = "true" ] || exit 0

deny() {
  jq -nc --arg r "$1" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
  exit 0
}

OPTS="(b) the dev may disable this guard (\"main_folder_guard\": false in .dev-rules.json) or all dev-rules gates (touch .dev-rules/.off, or DEV_RULES_OFF=1)."
SETUP="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/solver-setup.sh"
CLONE="create the isolated clone yourself and work there -- bash \"$SETUP\" <name> <type>/issue-<n> does it all (git clone <remote> .solvers/<name>, a clone with its own .git, NEVER git worktree; .solvers/ ignored; the branch cut from the flow's base and pushed); name it issue-<n> when the work has a related issue, or a session/task slug when there is no related issue (e.g. sess-<yyyymmdd>-<short-task>)"

# norm <abs path> -- folds "." and ".." lexically.
norm() {
  local parts out=() p
  IFS=/ read -ra parts <<<"$1"
  for p in ${parts[@]+"${parts[@]}"}; do
    case "$p" in
      ''|.) ;;
      ..) [ "${#out[@]}" -eq 0 ] || out=("${out[@]:0:${#out[@]}-1}") ;;
      *) out+=("$p") ;;
    esac
  done
  printf '/%s' ${out[@]+"${out[@]}"}
}

# check_target <path> <base-dir> -- denies a write into the main tree.
check_target() {
  local t="$1" abs rel
  case "$t" in /*) abs="$t" ;; *) abs="$2/$t" ;; esac
  abs="$(norm "$abs")"
  case "$abs" in "$proj"/*) rel="${abs#"$proj"/}" ;; *) return 0 ;; esac
  case "$rel" in
    .solvers/*|.claude/*|.git/*|.dev-rules/.off) return 0 ;;
    .dev-rules/*)
      deny "Control files live in the clone (dev-rules main-folder guard): $rel in the MAIN folder unlocks nothing there -- work happens in .solvers/<name>/, so write it to .solvers/<name>/.dev-rules/ instead. If no clone exists yet, ASK THE USER first: (a) RECOMMENDED: $CLONE; $OPTS" ;;
  esac
  deny "An agent writing to the MAIN working tree is not recommended (dev-rules main-folder guard; target: $rel). Do NOT decide alone -- ASK THE USER how to proceed: (a) RECOMMENDED: $CLONE; $OPTS"
}

case "$tool" in
  Edit|Write)
    target="$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty')"
    [ -n "$target" ] || exit 0
    check_target "$target" "$proj"
    exit 0
    ;;
  Bash)
    cmd="$(printf '%s' "$input" | jq -r '.tool_input.command // empty')"
    [ -n "$cmd" ] || exit 0
    # Workspaces are clones, never worktrees -- checked before the .solvers/
    # exemption because `git worktree add .solvers/x` names that path.
    case " $cmd " in
      *" git worktree add"*|*" git -"*" worktree add"*)
        deny "git worktree is not allowed for isolated workspaces (dev-rules main-folder guard): a worktree registers its branch in the MAIN .git and breaks checkouts there. Use a clone with its own .git instead: git clone <remote> .solvers/<name> (keep .solvers/ in .gitignore), then work with git -C .solvers/<name> ..." ;;
    esac
    # Files the command writes, each resolved against the `cd` in force.
    dr_write_targets "$cmd"
    base="$(printf '%s' "$input" | jq -r '.cwd // empty')"; base="${base:-$proj}"
    for i in ${DR_TARGETS[@]+"${!DR_TARGETS[@]}"}; do
      d="${DR_TARGET_DIRS[$i]}"
      case "$d" in "") d="$base" ;; /*) ;; *) d="$base/$d" ;; esac
      check_target "${DR_TARGETS[$i]}" "$d"
    done
    # Anything explicitly aimed at a .solvers clone is the sanctioned flow.
    case "$cmd" in *".solvers/"*) exit 0 ;; esac
    # Deny only bare MUTATING vcs subcommands (clone/status/log/diff/
    # fetch stay allowed -- they set up or inspect, they do not mutate the tree).
    c=" $cmd "
    for sub in commit push merge rebase "reset" "checkout" switch restore cherry-pick revert apply stash am; do
      case "$c" in
        *" git $sub "*|*" git $sub"|*" git -"*" $sub "*)
          deny "An agent mutating VCS in the MAIN working tree is not recommended (dev-rules main-folder guard). Do NOT decide alone -- ASK THE USER how to proceed: (a) RECOMMENDED: run git $sub inside a .solvers/<name>/ clone (git -C .solvers/<name> $sub ...); create it first if needed (git clone <remote> .solvers/<name> -- a clone with its own .git, NEVER git worktree; name it issue-<n> with a related issue, or a session/task slug like sess-<yyyymmdd>-<short-task> when there is no related issue); (b) the dev may disable this guard (\"main_folder_guard\": false in .dev-rules.json) or all dev-rules gates (touch .dev-rules/.off, or DEV_RULES_OFF=1)." ;;
      esac
    done
    exit 0
    ;;
  *) exit 0 ;;
esac
