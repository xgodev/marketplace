#!/usr/bin/env bash
# install-antigravity.sh -- link this marketplace's plugins into Google Antigravity.
#
# Each plugin folder (plugins/<name>/, the ones with .antigravity-plugin/plugin.json)
# is linked on its own:
#   Global (default): ~/.gemini/config/plugins/<name>
#   Project only:     --project <dir> writes <dir>/.agents/plugins/<name>
#                     and never touches the global configuration.
# No plugin named = every plugin. The clone stays the source of truth:
# `git pull` updates Claude Code and Antigravity together.
#
# Usage:
#   ./scripts/install-antigravity.sh [--project <dir>] [--force] [plugin ...]
#   ./scripts/install-antigravity.sh [--project <dir>] --uninstall [plugin ...]
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
LEGACY_LINK_NAME="claude-plugin"
PROJECT_DIR=""
PROJECT_SET=0
FORCE=0
UNINSTALL=0
REQUESTED=()

usage() {
  cat <<'EOF'
Usage:
  ./scripts/install-antigravity.sh [--project <dir>] [--force] [plugin ...]
  ./scripts/install-antigravity.sh [--project <dir>] --uninstall [plugin ...]

Links each plugin folder of this clone (plugins/<name>) into Antigravity:
globally into ~/.gemini/config/plugins/<name>, or with --project <dir> into
<dir>/.agents/plugins/<name>. No plugin named = every plugin.

Flags:
  --force      Replace an existing target that is not a symlink to this clone
  --uninstall  Remove the plugin symlinks installed by this script
  -h, --help   Show this help
EOF
}

die() { echo "install-antigravity: $1" >&2; exit "${2:-1}"; }

available_plugins() {
  local d
  for d in "$REPO_ROOT"/plugins/*/; do
    [ -f "$d.antigravity-plugin/plugin.json" ] && basename "$d"
  done
  return 0
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --force) FORCE=1; shift ;;
    --uninstall) UNINSTALL=1; shift ;;
    -h|--help) usage; exit 0 ;;
    --project=*) PROJECT_SET=1; PROJECT_DIR="${1#--project=}"; shift ;;
    --project)
      [ "$#" -ge 2 ] || { usage >&2; die "--project requires a directory argument" 2; }
      PROJECT_SET=1; PROJECT_DIR="$2"; shift 2 ;;
    -*) usage >&2; die "unknown argument: $1" 2 ;;
    *) REQUESTED+=("$1"); shift ;;
  esac
done

[ "$PROJECT_SET" -eq 1 ] && [ -z "$PROJECT_DIR" ] && die "--project requires a non-empty directory argument" 2

ALL="$(available_plugins)"
if [ "${#REQUESTED[@]}" -eq 0 ]; then
  read -r -a REQUESTED <<<"$(echo $ALL)"
fi
for p in "${REQUESTED[@]}"; do
  printf '%s\n' "$ALL" | grep -qx -- "$p" || die "unknown plugin: $p (available: $(echo $ALL))" 2
done

if [ -n "$PROJECT_DIR" ]; then
  [ -d "$PROJECT_DIR" ] || die "project directory not found: $PROJECT_DIR"
  PROJECT_ROOT="$(cd "$PROJECT_DIR" && pwd -P)"
  TARGET_PARENT="$PROJECT_ROOT/.agents/plugins"
  SCOPE="project $PROJECT_ROOT"
else
  TARGET_PARENT="${HOME}/.gemini/config/plugins"
  SCOPE="global ($TARGET_PARENT)"
fi

is_link_to() { [ -L "$1" ] && [ "$(readlink "$1")" = "$2" ]; }

uninstall_one() { # <plugin>
  local link="$TARGET_PARENT/$1" src="$REPO_ROOT/plugins/$1"
  if is_link_to "$link" "$src"; then
    rm -f "$link"; echo "removed: $link"
  elif [ -e "$link" ] || [ -L "$link" ]; then
    die "$link is not a symlink to $src; left intact"
  else
    echo "not installed: $link"
  fi
}

install_one() { # <plugin>
  local link="$TARGET_PARENT/$1" src="$REPO_ROOT/plugins/$1"
  if is_link_to "$link" "$src"; then
    echo "already linked: $link -> $src"; return 0
  fi
  if [ -e "$link" ] || [ -L "$link" ]; then
    [ "$FORCE" -eq 1 ] || die "refusing to replace $link (use --force): not a symlink to $src"
    rm -rf "$link"
  fi
  ln -s "$src" "$link"
  echo "linked: $link -> $src"
}

if [ "$UNINSTALL" -eq 1 ]; then
  for p in "${REQUESTED[@]}"; do uninstall_one "$p"; done
  exit 0
fi

mkdir -p "$TARGET_PARENT"
if is_link_to "$TARGET_PARENT/$LEGACY_LINK_NAME" "$REPO_ROOT"; then
  rm -f "$TARGET_PARENT/$LEGACY_LINK_NAME"
  echo "removed legacy all-in-one link: $TARGET_PARENT/$LEGACY_LINK_NAME"
fi
for p in "${REQUESTED[@]}"; do install_one "$p"; done

echo
echo "Installed for $SCOPE: ${REQUESTED[*]}"
if [ -n "$PROJECT_DIR" ]; then
  echo "To use in your project, open $PROJECT_ROOT in Antigravity."
else
  echo "Restart Antigravity or the Antigravity CLI (agy) to discover the plugins."
fi
echo "Update anytime with: git -C \"$REPO_ROOT\" pull"
