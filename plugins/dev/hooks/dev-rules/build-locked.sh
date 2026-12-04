#!/usr/bin/env bash
# build-locked.sh <command> [args...] -- runs a build or test command under a
# machine-wide lock, so agent sessions sharing one machine never build at the
# same time (two builds at once fight for CPU and memory, and on a shared
# build path overwrite each other's artifacts).
#
# The lock is a directory holding the holder's pid:
#   $DEV_BUILD_LOCK_DIR, default ${TMPDIR:-/tmp}/dev-build.lock
# A lock whose holder is gone is taken over. The holder exports
# DEV_BUILD_LOCK_HELD=1, so a nested call (a script that calls this wrapper
# again) runs at once instead of waiting on itself.
# Exit code: the command's own.
set -u

[ "$#" -gt 0 ] || { echo "usage: build-locked.sh <command> [args...]" >&2; exit 2; }
[ "${DEV_BUILD_LOCK_HELD:-}" = 1 ] && exec "$@"

lock="${DEV_BUILD_LOCK_DIR:-${TMPDIR:-/tmp}/dev-build.lock}"

alive() { [ -n "$1" ] && ps -p "$1" >/dev/null 2>&1; }

# stale <holder> -- true when the lock can be taken over: its holder is gone,
# or it never got a pid (holder died between mkdir and writing it) and is
# older than a minute.
stale() {
  if [ -n "$1" ]; then
    ! alive "$1"
  else
    [ -n "$(find "$lock" -maxdepth 0 -mmin +1 2>/dev/null)" ]
  fi
}

# take_over <holder> -- moves the stale lock aside atomically and deletes it
# only if it is still the one judged stale; a live lock moved by a race is
# put back.
take_over() {
  local grave="$lock.stale.$$"
  mv "$lock" "$grave" 2>/dev/null || return 0
  if [ "$(cat "$grave/pid" 2>/dev/null)" = "$1" ]; then
    echo "build-lock: took over a stale lock (holder ${1:-without pid} is gone)" >&2
    rm -rf "$grave"
  else
    mv "$grave" "$lock" 2>/dev/null || rm -rf "$grave"
  fi
}

said="-"
while ! mkdir "$lock" 2>/dev/null; do
  holder="$(cat "$lock/pid" 2>/dev/null || true)"
  if stale "$holder"; then
    take_over "$holder"
    continue
  fi
  if [ "$said" != "$holder" ]; then
    echo "build-lock: waiting for pid ${holder:-?} to finish its build ($lock)" >&2
    said="$holder"
  fi
  sleep 1
done

echo "$$" > "$lock/pid"
trap 'rm -rf "$lock"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
export DEV_BUILD_LOCK_HELD=1
"$@"
exit $?
