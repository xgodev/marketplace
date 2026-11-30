#!/usr/bin/env bash
# Responsibility: enforce the marketplace manifest rules (docs/marketplace/README.md).
#
# Usage: scripts/check_manifests.sh [marketplace-root]   (default: this repo)
# Exit 0 when every rule holds; 1 with one line per violation otherwise.
#
# Rules: every plugins/<name>/ has a Claude and an Antigravity manifest with
# the same name, version and description; name equals the folder; every
# plugin is listed in marketplace.json with source ./plugins/<name> and every
# entry has a folder; all plugins share one version, which matches the README
# `- Version:` line and a CHANGELOG `## [x]` heading; Claude manifests never
# declare `hooks`; Antigravity manifests never declare `dependencies`.
set -u
shopt -s nullglob
ROOT="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
MARKET="$ROOT/.claude-plugin/marketplace.json"
SYNCED_KEYS="name version description"

problems=0
report() { echo "FAIL: $*"; problems=$((problems + 1)); }

valid_json() { jq -e . "$1" >/dev/null 2>&1; }

check_plugin() { # <plugin-dir>
  local dir="$1" name claude agy key a b
  name="$(basename "$dir")"
  claude="$dir/.claude-plugin/plugin.json"
  agy="$dir/.antigravity-plugin/plugin.json"
  if ! valid_json "$claude"; then report "$name: .claude-plugin/plugin.json missing or invalid JSON"; return; fi
  if ! valid_json "$agy"; then report "$name: .antigravity-plugin/plugin.json missing or invalid JSON"; return; fi
  [ "$(jq -r .name "$claude")" = "$name" ] || report "$name: manifest name '$(jq -r .name "$claude")' != folder name"
  for key in $SYNCED_KEYS; do
    a="$(jq -r ".$key" "$claude")"; b="$(jq -r ".$key" "$agy")"
    [ "$a" = "$b" ] || report "$name: $key differs between Claude ('$a') and Antigravity ('$b') manifests"
  done
  jq -e 'has("hooks")' "$claude" >/dev/null && report "$name: Claude manifest declares hooks (hooks/hooks.json is auto-discovered)"
  jq -e 'has("dependencies")' "$agy" >/dev/null && report "$name: Antigravity manifest declares dependencies (Antigravity does not install them)"
  local src
  src="$(jq -r --arg n "$name" '.plugins[] | select(.name == $n) | .source' "$MARKET")"
  if [ -z "$src" ]; then report "$name: not listed in marketplace.json"
  elif [ "$src" != "./plugins/$name" ]; then report "$name: marketplace source '$src' != ./plugins/$name"
  fi
}

if ! valid_json "$MARKET"; then
  report ".claude-plugin/marketplace.json missing or invalid JSON"
  exit 1
fi

versions=""
for dir in "$ROOT"/plugins/*/; do
  dir="${dir%/}"
  check_plugin "$dir"
  v="$(jq -r .version "$dir/.claude-plugin/plugin.json" 2>/dev/null)"
  [ -n "$v" ] && versions="$versions$(basename "$dir")=$v"$'\n'
done

for entry in $(jq -r '.plugins[].name' "$MARKET"); do
  [ -d "$ROOT/plugins/$entry" ] || report "$entry: listed in marketplace.json but plugins/$entry does not exist"
done

distinct="$(printf '%s' "$versions" | cut -d= -f2 | sort -u)"
if [ "$(printf '%s\n' "$distinct" | grep -c .)" -gt 1 ]; then
  report "plugins do not share one version: $(printf '%s' "$versions" | tr '\n' ' ')"
elif [ -n "$distinct" ]; then
  grep -qF -- "- Version: $distinct" "$ROOT/README.md" 2>/dev/null \
    || report "README.md has no '- Version: $distinct' line"
  grep -qF "## [$distinct]" "$ROOT/CHANGELOG.md" 2>/dev/null \
    || report "CHANGELOG.md has no '## [$distinct]' entry"
fi

[ "$problems" -eq 0 ] || exit 1
echo "ok  : manifests consistent ($(printf '%s' "$versions" | grep -c .) plugins, version ${distinct:-none})"
