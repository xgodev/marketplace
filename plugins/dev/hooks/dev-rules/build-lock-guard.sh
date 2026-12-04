#!/usr/bin/env bash
# dev-rules build-lock guard (opt-in).
# Denies a Bash call that starts a build or test straight (`cargo build`,
# `go test`, ...) instead of through build-locked.sh, the machine-wide lock
# that keeps agent sessions sharing one machine from building at once.
# Matched as the command of a segment (after `;`, `&&`, `||`, `|`, `(`),
# past leading VAR=value assignments, `time`/`env`/`nice`/`command`/`exec`
# and a cargo `+toolchain`; anything the wrapper runs passes.
# In .dev-rules.json:
#   "build_lock": true                          -> on (default off)
#   "build_lock_commands": ["npm test", "make"] -> replaces the default list
#     (an entry is "<tool> <subcommand>", or a bare "<tool>" for all of it)
set -euo pipefail

input="$(cat)"
command -v jq >/dev/null 2>&1 || exit 0
printf '%s' "$input" | jq -e . >/dev/null 2>&1 || exit 0
[ "$(printf '%s' "$input" | jq -r '.tool_name // empty')" = Bash ] || exit 0
cmd="$(printf '%s' "$input" | jq -r '.tool_input.command // empty')"
[ -n "$cmd" ] || exit 0

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/lib/detect.sh"
dr_enabled || exit 0
[ "$(dr_config '.build_lock' 'false')" = true ] || exit 0

default="cargo build
cargo test
cargo check
cargo run
cargo nextest
cargo clippy
cargo doc
cargo bench
go build
go test
go run
go vet"
list="$(dr_config '.build_lock_commands[]?' '')"
[ -n "$list" ] || list="$default"

gated() { # <tool> <subcommand>
  local l
  while IFS= read -r l; do
    { [ "$l" = "$1 $2" ] || [ "$l" = "$1" ]; } && return 0
  done <<<"$list"
  return 1
}

dr_shell_words "$cmd"
words=("${DR_WORDS[@]+"${DR_WORDS[@]}"}")
n=${#words[@]}
i=0
start=1
while [ "$i" -lt "$n" ]; do
  w="${words[$i]}"
  case "$w" in
    ';'|'&&'|'||'|'|'|'&'|'('|')') start=1; i=$((i+1)); continue ;;
  esac
  if [ "$start" -eq 1 ]; then
    case "$w" in
      [A-Za-z_]*=*|time|env|nice|command|exec) i=$((i+1)); continue ;;
    esac
    start=0
    tool="${w##*/}"
    [ "$tool" = build-locked.sh ] && { i=$((i+1)); continue; }
    if [ "$tool" = bash ] || [ "$tool" = sh ]; then
      [ "${words[$((i+1))]-}" != "" ] && [ "${words[$((i+1))]##*/}" = build-locked.sh ] && { i=$((i+2)); continue; }
    fi
    j=$((i+1))
    sub="${words[$j]-}"
    if [ "$tool" = cargo ]; then
      case "$sub" in +*) j=$((j+1)); sub="${words[$j]-}" ;; esac
    fi
    if gated "$tool" "$sub"; then
      jq -nc --arg r "dev-rules build-lock guard: \`$tool $sub\` runs straight, outside the machine-wide build lock (\"build_lock\": true in .dev-rules.json), so it can collide with a build of another session on this machine. Run it through the lock instead: bash \"$here/build-locked.sh\" $tool $sub ... (it waits for the running build, then runs yours). Do NOT get around it on your own -- if it must run outside the lock, ASK THE USER: they may turn the guard off with \"build_lock\": false or disable all dev-rules gates (touch .dev-rules/.off, or DEV_RULES_OFF=1)." \
        '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
      exit 0
    fi
  fi
  i=$((i+1))
done
exit 0
