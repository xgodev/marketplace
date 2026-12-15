#!/usr/bin/env bash
# architecture-gate.sh -- PreToolUse hook (dev plugin).
# Blocks `git commit` while the change breaks the quality gate's
# `architecture` check: a layer importing a layer it must not, a framework in
# the domain, or the mechanical signs of a workaround (markers left in
# comments, suppressions with no reason, swallowed errors, glob imports).
# It runs ONLY that check (`qg --only architecture`): no build, no test, no
# coverage, so it stays cheap enough for every commit. The full gate is still
# the PR's (pr-gate.sh) and CI's.
# English only. Fails OPEN when docker or the image is unavailable: a missing
# runtime must never brick the user's git.

set -uo pipefail

input="$(cat)"

if ! command -v jq >/dev/null 2>&1; then
  echo "architecture-hook: jq not found; skipping" >&2
  exit 0
fi

cmd="$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null)"
[ -z "$cmd" ] && exit 0

# --- is there a `git commit` segment, and in which directory? --------------
# Matched as the leading tokens of a &&/||/;/| segment after leading env
# assignments, never as a substring (`echo "git commit"` is not a commit).
# `cd <dir>` in an earlier segment and `git -C <dir>` move the directory.
dir="$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)"
[ -n "$dir" ] || dir="${CLAUDE_PROJECT_DIR:-$PWD}"
gated=0
while IFS= read -r seg; do
  seg="$(printf '%s' "$seg" | sed -E 's/^[[:space:]]+//; s/^([A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*[[:space:]]+)+//')"
  read -r -a w <<<"$seg"
  [ "${#w[@]}" -gt 0 ] || continue
  if [ "${w[0]}" = "cd" ] && [ -n "${w[1]:-}" ]; then
    case "${w[1]}" in /*) dir="${w[1]}" ;; *) dir="$dir/${w[1]}" ;; esac
    continue
  fi
  [ "${w[0]}" = "git" ] || continue
  if [ "${w[1]:-}" = "commit" ]; then
    gated=1
  elif [ "${w[1]:-}" = "-C" ] && [ "${w[3]:-}" = "commit" ]; then
    case "${w[2]}" in /*) dir="${w[2]}" ;; *) dir="$dir/${w[2]}" ;; esac
    gated=1
  fi
done <<<"$(printf '%s' "$cmd" | sed -E 's/(\|\||&&|;|\|)/\n/g')"

[ "$gated" -eq 1 ] || exit 0

root="$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null)" || exit 0

# --- which image: the check is language-independent, so any gate image runs
# it; the project's own language image is the one already pulled. ----------
lang_of() {
  local d="$1"
  [ -f "$d/Cargo.toml" ] && { echo rust; return; }
  [ -f "$d/go.mod" ] && { echo go; return; }
  [ -f "$d/pom.xml" ] && { echo java; return; }
  { [ -f "$d/build.gradle" ] || [ -f "$d/build.gradle.kts" ]; } && { echo kotlin; return; }
  [ -f "$d/Package.swift" ] && { echo swift; return; }
  { [ -f "$d/pyproject.toml" ] || [ -f "$d/setup.py" ] || [ -f "$d/requirements.txt" ]; } && { echo python; return; }
  [ -f "$d/package.json" ] && { echo nodejs; return; }
  return 0
}
lang="$(lang_of "$root")"
if [ -z "$lang" ]; then
  for sub in "$root"/*/; do
    lang="$(lang_of "${sub%/}")"
    [ -n "$lang" ] && break
  done
fi
[ -n "$lang" ] || exit 0   # no supported language -> allow

if ! command -v docker >/dev/null 2>&1 || ! docker info >/dev/null 2>&1; then
  echo "architecture-hook: docker unavailable; skipping" >&2
  exit 0
fi

# In a git worktree, mount GIT_COMMON_DIR so git works inside /src.
common_dir="$(git -C "$root" rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"
worktree_vol=()
if [ -n "$common_dir" ] && [ -d "$common_dir" ]; then
  case "$common_dir" in
    "$root"|"$root"/*) ;;
    *) worktree_vol=(-v "$common_dir:$common_dir") ;;
  esac
fi

# --- base: what the change adds over the upstream (or the remote default
# branch); none -> every file is checked. --------------------------------
base="$(git -C "$root" rev-parse --abbrev-ref --symbolic-full-name '@{upstream}' 2>/dev/null || true)"
[ -n "$base" ] || base="$(git -C "$root" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null || true)"
scope=()
[ -n "$base" ] && scope=(--changed --base "$base")

image="${QG_IMAGE:-ghcr.io/xgodev/quality-gate/${lang}:${QG_TAG:-latest}}"
plat="${QG_PLATFORM:+--platform $QG_PLATFORM}"
# shellcheck disable=SC2086 # $plat is either empty or two words
out="$(docker run --rm "--pull=${QG_PULL:-always}" $plat ${worktree_vol[@]+"${worktree_vol[@]}"} \
  -v "$root:/src" -w /src "$image" --only architecture ${scope[@]+"${scope[@]}"} 2>&1)"
rc=$?

case "$rc" in
  0|3) exit 0 ;;
  125|126|127)
    echo "architecture-hook: image '$image' unavailable (docker rc $rc); skipping" >&2
    exit 0
    ;;
esac

verdict="violations"
[ "$rc" -eq 2 ] && verdict="tool error"
found="$(printf '%s\n' "$out" | grep -E '^::error::' | head -n 20 | sed -E 's/^::error::architecture: //; s/^::error:://')"
[ -n "$found" ] || found="$(printf '%s\n' "$out" | tail -n 6)"
reason="Architecture check ${verdict} (qg exit ${rc}) -- fix the cause, never silence or tag it:
${found}"

jq -n --arg r "$reason" '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "deny",
    permissionDecisionReason: $r
  }
}'
exit 0
