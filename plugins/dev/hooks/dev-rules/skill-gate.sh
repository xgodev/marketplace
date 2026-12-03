#!/usr/bin/env bash
# dev-rules skill gate (issue #65, language-agnostic, on by default).
# Denies writing a CODE file (Edit/Write/MultiEdit, or a Bash command that
# writes one: redirect, tee, sed -i/perl -i, cp/mv/install target, dd of=)
# while the session transcript shows no invocation of the dev skill
# (`Skill` tool call with skill "dev:dev", or the user's /dev:dev command),
# plus every skill the project lists in .dev-rules.json "required_skills".
# Bug and feature work alike: no .dev-rules sentinel unlocks it.
# Off: DEV_RULES_OFF=1, .dev-rules/.off, .dev-rules.json enabled:false, or
# .dev-rules.json "skill_gate": false. No jq / no transcript -> allow + warn.
set -euo pipefail

input="$(cat)"

warn() {
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"allow","additionalContext":"%s"}}\n' "$1"
  exit 0
}

command -v jq >/dev/null 2>&1 || warn "dev-rules skill gate skipped: jq not found on PATH."
printf '%s' "$input" | jq -e . >/dev/null 2>&1 || exit 0

tool="$(printf '%s' "$input" | jq -r '.tool_name // empty')"
case "$tool" in Edit|Write|MultiEdit|Bash) ;; *) exit 0 ;; esac

. "$(dirname "${BASH_SOURCE[0]}")/lib/detect.sh"
dr_enabled || exit 0
[ "$(dr_config '.skill_gate' 'true')" != "false" ] || exit 0

# A code file is decided by its extension alone (tests are code too).
is_code() {
  local ext
  case "${1##*/}" in *.*) ext="${1##*.}" ;; *) return 1 ;; esac
  ext="$(printf '%s' "$ext" | tr '[:upper:]' '[:lower:]')"
  case "$ext" in
    go|rs|slint|py|java|kt|kts|scala|groovy|ts|tsx|js|jsx|mjs|cjs|c|h|cc|cpp|cxx|hpp|cs|swift|rb|php|dart|lua|ex|exs|vue|svelte) return 0 ;;
  esac
  return 1
}

# The files this call writes.
targets=()
if [ "$tool" = "Bash" ]; then
  cmd="$(printf '%s' "$input" | jq -r '.tool_input.command // empty')"
  [ -n "$cmd" ] || exit 0
  dr_shell_words "$cmd"
  seg=(); redir=0
  flush() { # the segment's command decides which of its words it writes
    [ "${#seg[@]}" -gt 0 ] || return 0
    local name="${seg[0]##*/}" w inplace=0
    case "$name" in
      tee) for w in "${seg[@]:1}"; do case "$w" in -*) ;; *) targets+=("$w") ;; esac; done ;;
      sed|perl)
        for w in "${seg[@]:1}"; do case "$w" in -i*|--in-place*) inplace=1 ;; esac; done
        [ "$inplace" = 0 ] || for w in "${seg[@]:1}"; do case "$w" in -*) ;; *) targets+=("$w") ;; esac; done ;;
      cp|mv|install|ln) [ "${#seg[@]}" -lt 3 ] || targets+=("${seg[${#seg[@]}-1]}") ;;
      dd) for w in "${seg[@]:1}"; do case "$w" in of=*) targets+=("${w#of=}") ;; esac; done ;;
    esac
    seg=()
  }
  for w in ${DR_WORDS[@]+"${DR_WORDS[@]}"}; do
    if [ "$redir" = 1 ]; then targets+=("$w"); redir=0; continue; fi
    case "$w" in
      *'>&'|*'<'*) continue ;;              # fd dup (2>&1) / input: not a file write
      *'>'*) redir=1; continue ;;            # > >> >| &>: the next word is the file
      ';'*|'&'*|'|'*|'('|')') flush; continue ;;
    esac
    seg+=("$w")
  done
  flush
else
  fp="$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty')"
  [ -z "$fp" ] || targets=("$fp")
fi

code=""
for t in ${targets[@]+"${targets[@]}"}; do
  if is_code "$t"; then code="$t"; break; fi
done
[ -n "$code" ] || exit 0

tp="$(printf '%s' "$input" | jq -r '.transcript_path // empty')"
[ -n "$tp" ] && [ -r "$tp" ] || warn "dev-rules skill gate skipped: no readable transcript_path to check for the dev skill. Invoke the dev:dev skill before writing code."

# dev:dev always; the project may require more skills in .dev-rules.json
# "required_skills": ["<plugin>:<skill>", ...] (e.g. a stack-specific one).
invoked() { # <skill> -- a Skill tool call, or the user's /<skill> command
  local re; re="$(printf '%s' "$1" | sed 's/[][\.^$*+?(){}|/]/\\&/g')"
  grep -qE "\"name\":\"Skill\",\"input\":\\{[^}]*\"skill\":\"$re\"" "$tp" && return 0
  grep -qF "<command-name>/$1</command-name>" "$tp"
}
missing=()
while IFS= read -r sk; do
  [ -n "$sk" ] || continue
  case " ${missing[*]-} " in *" \"$sk\" "*) continue ;; esac
  invoked "$sk" || missing+=("\"$sk\"")
done <<SKILLS
dev:dev
$(dr_config '.required_skills[]?' '')
SKILLS
[ "${#missing[@]}" -gt 0 ] || exit 0

jq -nc --arg r "Code write blocked (dev-rules skill gate): this session has not invoked ${missing[*]}, so ${code##*/} would be written without the rules this project requires. Invoke the Skill tool for each of them NOW (from the dev skill: read engineering/rules.md and the leaf its door table routes this language to), follow them, then retry. Applies to bug and feature work alike: .mode-feature does not unlock it. The dev may turn it off per repo with \"skill_gate\": false in .dev-rules.json." \
  '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
exit 0
