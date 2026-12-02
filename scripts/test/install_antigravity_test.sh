#!/usr/bin/env bash
# Tests scripts/install-antigravity.sh: links each marketplace plugin folder
# into Antigravity's plugins directory (global or per project), one link per
# plugin, and removes only the links it owns.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd -P)"
INSTALLER="$REPO/scripts/install-antigravity.sh"

SBX="$(mktemp -d)"
trap 'rm -rf "$SBX"' EXIT
SBX="$(cd "$SBX" && pwd -P)"

fail=0
chk() { if eval "$1"; then echo "ok  : $2"; else echo "FAIL: $2"; fail=1; fi; }
run() { bash "$INSTALLER" "$@" >/dev/null 2>&1; }

PLUGINS="$(cd "$REPO/plugins" && for d in */; do [ -f "$d/.antigravity-plugin/plugin.json" ] && echo "${d%/}"; done)"

chk '[ -x "$INSTALLER" ]' "installer exists and is executable"
chk 'run --help' "--help works"
chk '! run --invalid-flag' "rejects an unknown flag"
chk '! run --project "$SBX/p0" ' "rejects a missing project directory"

P="$SBX/proj"; mkdir -p "$P"; L="$P/.agents/plugins"
chk '! run --project "$P" no-such-plugin' "rejects an unknown plugin name"
chk '[ ! -e "$L/no-such-plugin" ]' "unknown plugin leaves nothing behind"

run --project "$P"
for p in $PLUGINS; do
  chk '[ "$(readlink "$L/$p")" = "$REPO/plugins/$p" ]' "no plugin named: links $p to its plugin folder"
done
chk '[ -f "$L/dev/hooks.json" ] && [ -f "$L/dev/.antigravity-plugin/plugin.json" ]' "dev link exposes Antigravity hooks and manifest"
chk '[ -f "$L/ux-ui/skills/ux-ui/SKILL.md" ]' "ux-ui link exposes its skill"
chk '[ -f "$L/jovee/mcp_config.json" ] && [ -f "$L/jovee/skills/jovee/SKILL.md" ]' "jovee link exposes its MCP servers and skill"
chk 'bash "$INSTALLER" --project "$P" dev 2>&1 | grep -q "already linked"' "re-running is idempotent"

run --uninstall --project "$P" dev
chk '[ ! -e "$L/dev" ] && [ -L "$L/ux-ui" ]' "--uninstall <plugin> removes only that link"
run --uninstall --project "$P"
chk '[ -z "$(ls -A "$L")" ]' "--uninstall with no plugin removes every link it owns"

P2="$SBX/proj2"; mkdir -p "$P2/.agents/plugins/ux-ui"
chk '! run --project "$P2" ux-ui' "refuses to replace a target that is not its link"
chk '[ -d "$P2/.agents/plugins/ux-ui" ] && [ ! -L "$P2/.agents/plugins/ux-ui" ]' "the foreign target is left intact"
chk 'run --project "$P2" --force ux-ui' "--force replaces it"
chk '[ "$(readlink "$P2/.agents/plugins/ux-ui")" = "$REPO/plugins/ux-ui" ]' "--force leaves the plugin link"
mkdir -p "$P2/.agents/plugins/skill-rules"
chk '! run --uninstall --project "$P2" skill-rules' "--uninstall refuses a target that is not its link"

P3="$SBX/proj3"; mkdir -p "$P3/.agents/plugins"
ln -s "$REPO" "$P3/.agents/plugins/claude-plugin"
run --project "$P3" skill-rules
chk '[ ! -e "$P3/.agents/plugins/claude-plugin" ] && [ ! -L "$P3/.agents/plugins/claude-plugin" ]' "removes the legacy all-in-one claude-plugin link to this clone"
chk '[ -L "$P3/.agents/plugins/skill-rules" ]' "and installs the requested plugin"

H="$SBX/home"; mkdir -p "$H"
HOME="$H" bash "$INSTALLER" ux-ui >/dev/null 2>&1
chk '[ "$(readlink "$H/.gemini/config/plugins/ux-ui")" = "$REPO/plugins/ux-ui" ]' "global install links into ~/.gemini/config/plugins"

exit $fail
