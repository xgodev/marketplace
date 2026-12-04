#!/usr/bin/env bash
# solver-setup.sh <name> [<branch>] [--base <ref>]
#
# Sets up an isolated workspace for one task: a CLONE of the current repo in
# <repo>/.solvers/<name> (its own .git -- never a worktree) on <branch>,
# pushed. Run it from the main folder. Re-running it completes what is
# missing (clone, branch, push, prerequisites) and changes nothing else.
#
# The branch's base, unless --base is given, follows "git_flow" in
# .dev-rules.json:
#   release-train  the active release (highest release/vX.Y.Z with no vX.Y.Z
#                  tag); hotfix/* from main
#   gitflow        develop; bug/* and hotfix/* from main
#   other / none   the remote's default branch
# Project prerequisites: "solver_setup": "<command>" in .dev-rules.json runs
# inside the clone. "solver_run": "<command>" is printed as the absolute
# `run:` line for the validation checklist.
set -euo pipefail

die() { echo "solver-setup: $*" >&2; exit "${2:-1}"; }
usage() { die "usage: solver-setup.sh <name> [<branch>] [--base <ref>]" 2; }

name="" branch="" base=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --base) [ "$#" -ge 2 ] || usage; base="$2"; shift 2 ;;
    -h|--help) usage ;;
    -*) usage ;;
    *) if [ -z "$name" ]; then name="$1"; elif [ -z "$branch" ]; then branch="$1"; else usage; fi; shift ;;
  esac
done
[ -n "$name" ] || usage
case "$name" in */*|.*) die "the name is one folder name (issue-<n> or a task slug), got '$name'" 2 ;; esac

root="$(git rev-parse --show-toplevel 2>/dev/null)" || die "not inside a git repository"
case "$root" in */.solvers/*) die "run it from the main folder, not from inside a clone ($root)" ;; esac
remote="$(git -C "$root" remote get-url origin 2>/dev/null)" || die "the main folder has no 'origin' remote"
dir="$root/.solvers/$name"

# .solvers/ never shows up as untracked in the main folder: a local exclude,
# no commit needed.
if ! git -C "$root" check-ignore -q ".solvers/$name"; then
  mkdir -p "$root/.git/info"
  echo ".solvers/" >> "$root/.git/info/exclude"
  echo "solver-setup: added .solvers/ to .git/info/exclude"
fi

# 1. The clone.
if [ -e "$dir/.git" ]; then
  [ -d "$dir/.git" ] || die "$dir is a worktree (.git is a file); a workspace is a clone with its own .git"
else
  [ ! -e "$dir" ] || [ -z "$(ls -A "$dir")" ] || die "$dir exists and is not a clone; move it away first"
  git clone -q "$remote" "$dir"
  echo "solver-setup: cloned $remote"
fi
git -C "$dir" fetch -q --tags origin

cfg() { # <jq filter> -- from the clone's .dev-rules.json, else the main folder's
  local f
  for f in "$dir/.dev-rules.json" "$root/.dev-rules.json"; do
    if [ -f "$f" ]; then jq -r "$1 // empty" "$f" 2>/dev/null; return; fi
  done
}

# 2. The branch.
current="$(git -C "$dir" symbolic-ref -q --short HEAD || true)"
default="$(git -C "$dir" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null || echo origin/main)"
if [ -z "$branch" ]; then
  [ -n "$current" ] && [ "origin/$current" != "$default" ] || die "name the branch: solver-setup.sh $name <type>/issue-<n>" 2
  branch="$current"
fi

active_release() { # highest origin/release/vX.Y.Z whose tag vX.Y.Z does not exist
  local ref v
  git -C "$dir" for-each-ref --format='%(refname:short)' 'refs/remotes/origin/release/*' |
    while IFS= read -r ref; do
      v="${ref#origin/release/}"
      git -C "$dir" rev-parse -q --verify "refs/tags/$v" >/dev/null || echo "$v"
    done | sort -V | tail -n 1
}

if git -C "$dir" show-ref -q --verify "refs/heads/$branch"; then
  [ "$current" = "$branch" ] || git -C "$dir" switch -q "$branch"
elif git -C "$dir" show-ref -q --verify "refs/remotes/origin/$branch"; then
  git -C "$dir" switch -q --track "origin/$branch"
  echo "solver-setup: $branch exists on the remote; switched to it"
else
  if [ -z "$base" ]; then
    flow="$(cfg '.git_flow')"
    case "$flow:$branch" in
      release-train:hotfix/*|gitflow:hotfix/*|gitflow:bug/*) base="origin/main" ;;
      release-train:*)
        rel="$(active_release)"
        [ -n "$rel" ] || die "no active release (release/vX.Y.Z without its tag): cut one from main first, or pass --base"
        base="origin/release/$rel" ;;
      gitflow:*) base="origin/develop" ;;
      *) base="$default" ;;
    esac
  fi
  git -C "$dir" rev-parse -q --verify "$base^{commit}" >/dev/null || die "base '$base' not found"
  git -C "$dir" switch -q -c "$branch" --no-track "$base"
  echo "solver-setup: created $branch from $base"
fi

# 3. Pushed, with its upstream.
if ! git -C "$dir" rev-parse -q --verify "@{upstream}" >/dev/null 2>&1 \
   || [ -n "$(git -C "$dir" rev-list "@{upstream}..HEAD" 2>/dev/null)" ]; then
  git -C "$dir" push -q -u origin "$branch"
  echo "solver-setup: pushed $branch"
fi

# 4. Project prerequisites.
setup="$(cfg '.solver_setup')"
if [ -n "$setup" ]; then
  (cd "$dir" && bash -c "$setup") || die "prerequisites failed: $setup (fix and re-run)"
fi

echo "clone: $dir"
echo "branch: $branch"
run="$(cfg '.solver_run')"
[ -z "$run" ] || echo "run: cd \"$dir\" && $run"
