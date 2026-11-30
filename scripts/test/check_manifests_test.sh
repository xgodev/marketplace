#!/usr/bin/env bash
# Tests scripts/check_manifests.sh against fixture marketplaces: a clean one
# passes, and every kind of drift the marketplace rules forbid fails with a
# message naming it.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CHECK="$HERE/../check_manifests.sh"

SBX="$(mktemp -d)"
trap 'rm -rf "$SBX"' EXIT

fail=0
chk() { if eval "$1"; then echo "ok  : $2"; else echo "FAIL: $2"; fail=1; fi; }

# fixture <dir>: a valid two-plugin marketplace at version 2.0.0.
fixture() {
  local d="$1" p
  mkdir -p "$d/.claude-plugin"
  cat > "$d/.claude-plugin/marketplace.json" <<'EOF'
{
  "name": "demo",
  "owner": { "name": "demo" },
  "plugins": [
    { "name": "alpha", "source": "./plugins/alpha", "description": "Alpha plugin" },
    { "name": "beta", "source": "./plugins/beta", "description": "Beta plugin" }
  ]
}
EOF
  printf '# demo\n\n- Version: 2.0.0\n' > "$d/README.md"
  printf '# Changelog\n\n## [2.0.0] - 2026-11-30\n' > "$d/CHANGELOG.md"
  for p in alpha beta; do
    mkdir -p "$d/plugins/$p/.claude-plugin" "$d/plugins/$p/.antigravity-plugin"
    jq -n --arg n "$p" '{name: $n, version: "2.0.0", description: ($n + " plugin")}' \
      > "$d/plugins/$p/.claude-plugin/plugin.json"
    jq -n --arg n "$p" '{name: $n, version: "2.0.0", description: ($n + " plugin")}' \
      > "$d/plugins/$p/.antigravity-plugin/plugin.json"
  done
}

# case_fails <name> <mutation> <expected message regex>
case_fails() {
  local name="$1" mutate="$2" want="$3" d="$SBX/$1" out rc
  fixture "$d"
  ( cd "$d" && eval "$mutate" )
  out="$(bash "$CHECK" "$d" 2>&1)"; rc=$?
  chk '[ "$rc" -ne 0 ]' "$name: exits non-zero"
  chk 'printf "%s" "$out" | grep -Eq "$want"' "$name: reports /$want/"
}

chk '[ -f "$CHECK" ]' "check_manifests.sh exists"

fixture "$SBX/clean"
out="$(bash "$CHECK" "$SBX/clean" 2>&1)"; rc=$?
chk '[ "$rc" -eq 0 ]' "clean marketplace passes (got: $out)"

case_fails missing-agy \
  'rm plugins/beta/.antigravity-plugin/plugin.json' \
  'beta.*antigravity'
case_fails version-drift \
  'jq ".version = \"2.0.1\"" plugins/alpha/.antigravity-plugin/plugin.json > t && mv t plugins/alpha/.antigravity-plugin/plugin.json' \
  'alpha.*version'
case_fails description-drift \
  'jq ".description = \"other\"" plugins/beta/.antigravity-plugin/plugin.json > t && mv t plugins/beta/.antigravity-plugin/plugin.json' \
  'beta.*description'
case_fails name-not-folder \
  'jq ".name = \"gamma\"" plugins/alpha/.claude-plugin/plugin.json > t && mv t plugins/alpha/.claude-plugin/plugin.json' \
  'alpha.*name'
case_fails not-in-marketplace \
  'jq ".plugins |= map(select(.name != \"beta\"))" .claude-plugin/marketplace.json > t && mv t .claude-plugin/marketplace.json' \
  'beta.*marketplace'
case_fails wrong-source \
  'jq "(.plugins[] | select(.name == \"alpha\") | .source) = \"./alpha\"" .claude-plugin/marketplace.json > t && mv t .claude-plugin/marketplace.json' \
  'alpha.*source'
case_fails marketplace-orphan \
  'jq ".plugins += [{\"name\": \"ghost\", \"source\": \"./plugins/ghost\"}]" .claude-plugin/marketplace.json > t && mv t .claude-plugin/marketplace.json' \
  'ghost'
case_fails versions-differ \
  'for m in plugins/beta/.claude-plugin/plugin.json plugins/beta/.antigravity-plugin/plugin.json; do jq ".version = \"2.1.0\"" $m > t && mv t $m; done' \
  'beta.*2\.1\.0'
case_fails readme-version \
  'printf "# demo\n\n- Version: 1.0.0\n" > README.md' \
  'README'
case_fails changelog-version \
  'printf "# Changelog\n\n## [1.0.0]\n" > CHANGELOG.md' \
  'CHANGELOG'
case_fails hooks-key \
  'jq ".hooks = \"./hooks/hooks.json\"" plugins/alpha/.claude-plugin/plugin.json > t && mv t plugins/alpha/.claude-plugin/plugin.json' \
  'alpha.*hooks'
case_fails agy-dependencies \
  'jq ".dependencies = [\"x\"]" plugins/beta/.antigravity-plugin/plugin.json > t && mv t plugins/beta/.antigravity-plugin/plugin.json' \
  'beta.*dependencies'
case_fails invalid-json \
  'printf "{" > plugins/alpha/.claude-plugin/plugin.json' \
  'alpha.*JSON'

exit $fail
