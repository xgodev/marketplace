#!/usr/bin/env bash
# build-lock-guard.sh: deny/allow per command shape and opt-in; build-locked.sh:
# serializes two runs, takes over a stale lock, runs a nested call at once,
# keeps the command's exit code (issue #59).
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GUARD="$HERE/../dev-rules/build-lock-guard.sh"
LOCKED="$HERE/../dev-rules/build-locked.sh"
SBX="$(mktemp -d)"; export CLAUDE_PROJECT_DIR="$SBX"
trap 'rm -rf "$SBX"' EXIT
unset DEV_RULES_OFF DEV_BUILD_LOCK_HELD
export DEV_BUILD_LOCK_DIR="$SBX/build.lock"
fail=0
denied() { grep -q '"permissionDecision":"deny"' <<<"$1"; }
ok()   { echo "ok  : $1"; }
bad()  { echo "FAIL: $1"; fail=1; }
run()  { jq -nc --arg c "$1" '{tool_name:"Bash", tool_input:{command:$c}}' | bash "$GUARD"; }
expect_deny()  { local o; o="$(run "$1")"; if denied "$o"; then ok "deny : $1"; else bad "expected deny: $1 -> $o"; fi; }
expect_allow() { local o; o="$(run "$1")"; if denied "$o"; then bad "expected allow: $1 -> $o"; else ok "allow: $1"; fi; }

# --- guard: off by default -------------------------------------------------
expect_allow 'cargo build'
printf '{"build_lock": false}' > "$SBX/.dev-rules.json"
expect_allow 'cargo test'

# --- guard: on -------------------------------------------------------------
printf '{"build_lock": true}' > "$SBX/.dev-rules.json"
expect_deny  'cargo build'
expect_deny  'cargo test -p core'
expect_deny  'cargo +nightly clippy --all'
expect_deny  'RUSTFLAGS=-Dwarnings cargo check'
expect_deny  'cd crates/a && cargo test'
expect_deny  'echo start; go test ./...'
expect_deny  'time go build ./cmd/x'
expect_deny  '(cd svc && go vet ./...)'
expect_deny  '/usr/local/bin/cargo build'
expect_allow 'cargo fmt --check'
expect_allow 'cargo metadata --format-version 1'
expect_allow 'go mod tidy'
expect_allow 'git commit -m "cargo build fixed"'
expect_allow 'grep -rn "go test" docs/'
expect_allow "bash $LOCKED cargo build"
expect_allow "bash \"$LOCKED\" cargo test -p core | tail -5"
expect_allow "$LOCKED go test ./..."
expect_allow "cd crates/a && RUSTFLAGS=x bash $LOCKED cargo check"
o="$(run 'cargo build')"
if grep -q "build-locked.sh" <<<"$o" && grep -q "ASK THE USER" <<<"$o" && grep -q '\\"build_lock\\": false' <<<"$o"; then ok "deny names the wrapper, asks the user, names the opt-out"; else bad "deny message incomplete: $o"; fi

# --- guard: custom list replaces the default -------------------------------
printf '{"build_lock": true, "build_lock_commands": ["npm test", "make"]}' > "$SBX/.dev-rules.json"
expect_deny  'npm test'
expect_deny  'make -j8'
expect_allow 'cargo build'

# --- guard: kill switches --------------------------------------------------
printf '{"build_lock": true}' > "$SBX/.dev-rules.json"
o="$(DEV_RULES_OFF=1 run 'cargo build')"; if denied "$o"; then bad "DEV_RULES_OFF=1 must allow"; else ok "DEV_RULES_OFF=1 allows"; fi
mkdir -p "$SBX/.dev-rules"; : > "$SBX/.dev-rules/.off"
expect_allow 'cargo build'
rm -f "$SBX/.dev-rules/.off"

# --- wrapper: exit code ----------------------------------------------------
bash "$LOCKED" sh -c 'exit 7'; rc=$?
if [ "$rc" = 7 ]; then ok "wrapper keeps the command's exit code"; else bad "wrapper exit code $rc, want 7"; fi
if [ ! -e "$DEV_BUILD_LOCK_DIR" ]; then ok "wrapper releases the lock"; else bad "lock left behind"; fi

# --- wrapper: two runs never overlap ---------------------------------------
# a holds the lock until GO exists; b must announce it is waiting before GO is
# created, and b's command runs only after a's ends. Waits are on conditions.
LOG="$SBX/order.log"; GO="$SBX/go"; BERR="$SBX/b.err"; : > "$LOG"
until_true() { local n=0; until eval "$1"; do n=$((n+1)); [ "$n" -gt 200 ] && return 1; sleep 0.05; done; }
bash "$LOCKED" sh -c "echo start-a >> '$LOG'; while [ ! -f '$GO' ]; do sleep 0.05; done; echo end-a >> '$LOG'" 2>/dev/null & pa=$!
until_true "grep -q start-a '$LOG'" || bad "first run never started"
bash "$LOCKED" sh -c "echo start-b >> '$LOG'; echo end-b >> '$LOG'" 2>"$BERR" & pb=$!
until_true "grep -q waiting '$BERR'" || bad "second run never waited"
: > "$GO"
wait "$pa" "$pb"
if [ "$(tr '\n' ' ' < "$LOG")" = "start-a end-a start-b end-b " ]; then ok "second run waits for the first"; else bad "runs overlapped: $(tr '\n' ' ' < "$LOG")"; fi

# --- wrapper: stale lock (dead holder) is taken over -----------------------
sh -c 'exit 0' & dead=$!; wait "$dead"
mkdir -p "$DEV_BUILD_LOCK_DIR"; echo "$dead" > "$DEV_BUILD_LOCK_DIR/pid"
out="$(bash "$LOCKED" echo ran 2>&1)"
if grep -q "^ran$" <<<"$out" && grep -q "stale" <<<"$out"; then ok "stale lock taken over"; else bad "stale lock not taken over: $out"; fi

# --- wrapper: nested call does not wait on itself --------------------------
out="$(bash "$LOCKED" bash "$LOCKED" echo nested 2>&1)"
if [ "$out" = nested ]; then ok "nested call runs at once"; else bad "nested call: $out"; fi

exit $fail
