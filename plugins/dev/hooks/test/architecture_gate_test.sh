#!/usr/bin/env bash
# Feeds hook-input JSON to architecture-gate.sh. Docker is shadowed by a stub
# that logs its arguments and exits with MOCK_DOCKER_RC, so the hook never
# pulls or runs a real image.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOOK="$HERE/../quality-gate/architecture-gate.sh"
SBX="$(mktemp -d)"; export CLAUDE_PROJECT_DIR="$SBX/repo"
trap 'rm -rf "$SBX"' EXIT
mkdir -p "$SBX/bin" "$SBX/repo"
git -C "$SBX/repo" init -q
printf '[package]\nname="x"\n' > "$SBX/repo/Cargo.toml"
git -C "$SBX/repo" add Cargo.toml
git -C "$SBX/repo" -c user.email=t@t -c user.name=t commit -qm init
LOG="$SBX/docker.log"; export MOCK_DOCKER_LOG="$LOG"
REPO="$(git -C "$SBX/repo" rev-parse --show-toplevel)"   # macOS: /var is /private/var
cat > "$SBX/bin/docker" <<'STUB'
#!/usr/bin/env bash
if [ "$1" = "info" ]; then [ "${MOCK_DOCKER_AVAILABLE:-1}" = 1 ]; exit $?; fi
if [ "$1" = "run" ]; then
  echo "$@" >> "$MOCK_DOCKER_LOG"
  [ -n "${MOCK_DOCKER_OUT:-}" ] && printf '%s\n' "$MOCK_DOCKER_OUT" >&2
  exit "${MOCK_DOCKER_RC:-0}"
fi
exit 0
STUB
chmod +x "$SBX/bin/docker"
export PATH="$SBX/bin:$PATH"
fail=0
run() { : > "$LOG"; out="$(printf '{"tool_name":"Bash","tool_input":{"command":%s}}' "$(jq -Rn --arg c "$1" '$c')" | bash "$HOOK" 2>&1)"; rc=$?; }
denied() { grep -q '"permissionDecision": *"deny"' <<<"$out"; }
ran() { [ -s "$LOG" ]; }
chk() { if eval "$1"; then echo "ok  : $2"; else echo "FAIL: $2 (rc=$rc) out=$out log=$(cat "$LOG")"; fail=1; fi; }

run 'ls -la'
chk '! ran && ! denied && [ "$rc" = 0 ]' "a command that is not a commit is not checked"

run 'git push'
chk '! ran && ! denied' "git push is not checked"

run 'echo "git commit"'
chk '! ran' "git commit inside a string is not a commit"

export MOCK_DOCKER_RC=0
run 'git commit -m x'
chk 'ran && ! denied' "a clean commit runs the check and is allowed"
chk 'grep -q -- "--only architecture" "$LOG"' "the check runs only the architecture metric"
chk 'grep -q "quality-gate/rust:" "$LOG"' "the image is the project's language image"
chk 'grep -q -- "-v $REPO:/src" "$LOG"' "the project root is mounted"

run 'git add -A && git commit -m x'
chk 'ran' "a commit after && is checked"

run 'FOO=1 git commit -m x'
chk 'ran' "a commit with a leading env assignment is checked"

run "git -C $SBX/repo commit -m x"
chk 'ran && grep -q -- "-v $REPO:/src" "$LOG"' "git -C <dir> commit checks <dir>"

export MOCK_DOCKER_RC=1 MOCK_DOCKER_OUT="::error::architecture: src/domain/a.rs:3: [layer-dependency] domain imports infrastructure"
run 'git commit -m x'
chk 'denied' "a violation denies the commit"
chk 'grep -q "src/domain/a.rs:3" <<<"$out"' "the deny reason names the violation"

export MOCK_DOCKER_RC=2 MOCK_DOCKER_OUT="::error::architecture: semgrep not found on PATH"
run 'git commit -m x'
chk 'denied' "a tool error denies the commit"

unset MOCK_DOCKER_OUT
export MOCK_DOCKER_RC=125
run 'git commit -m x'
chk '! denied && [ "$rc" = 0 ]' "image unavailable fails open"

export MOCK_DOCKER_RC=3
run 'git commit -m x'
chk '! denied' "no supported language allows"

export MOCK_DOCKER_AVAILABLE=0 MOCK_DOCKER_RC=1
run 'git commit -m x'
chk '! ran && ! denied' "docker unavailable fails open"
export MOCK_DOCKER_AVAILABLE=1

git -C "$SBX/repo" remote add origin https://example.invalid/x.git
git -C "$SBX/repo" update-ref refs/remotes/origin/main HEAD
git -C "$SBX/repo" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
export MOCK_DOCKER_RC=0
run 'git commit -m x'
chk 'grep -q -- "--changed --base origin/main" "$LOG"' "with a base, only the changed files and what they add are checked"

rm "$SBX/repo/Cargo.toml"
run 'git commit -m x'
chk '! ran && ! denied' "no supported language: nothing runs"

exit $fail
