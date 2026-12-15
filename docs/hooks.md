# Enforcement hook (architecture check on every commit)

`hooks/quality-gate/architecture-gate.sh` runs on any `Bash` tool call and
fast-exits for everything except `git commit` (leading tokens of a command
segment, after env assignments; `cd <dir> &&` and `git -C <dir>` move the
directory it checks). For a commit it runs ONLY the quality gate's
`architecture` check -- no build, no test, no coverage:

    docker run [-v "$GIT_COMMON_DIR:$GIT_COMMON_DIR"] -v "$root:/src" -w /src \
      ghcr.io/xgodev/quality-gate/<lang>:latest --only architecture --changed --base <ref>

- `<lang>` is the project's first detected language (root sentinels, then
  immediate subdirectories); the check itself is language-independent, so
  this only picks an image already pulled. No supported language -> allow.
- `<ref>` is the branch upstream, else `origin/HEAD`: only the files the
  change touches, and only what it adds over `<ref>`. No base -> every file.
- Exit `1` (violations) or `2` (tool error) -> **deny**, the reason listing
  each `file:line: [rule] message`. `0`/`3` -> allow. docker unavailable or
  image not pulled (`125`/`126`/`127`) -> allow (fail open).
- No opt-out file and no bypass: the rules belong to the gate
  (`xgodev/quality-gate`, `docs/architecture/README.md`).

# Enforcement hook (PR quality gate)

The plugin ships an **opt-in** `PreToolUse` hook that blocks `gh pr create`
unless the quality gate passes for the current HEAD.

**`git push` is NEVER gated.** The gate belongs to the PR moment (and to
CI): pushing work-in-progress must stay cheap, and on a heavy project a
per-push gate costs minutes. Enforce the same gate in CI for the hard,
server-side guarantee.

## What it does

On any `Bash` tool call, `hooks/quality-gate/pr-gate.sh` runs. It fast-exits
for everything except `gh pr create` (matched as the leading tokens of a
command segment, not as a substring). For a gated command it:

1. Detects supported languages from `.qg.yaml` (`projects:`) in monorepos,
   or from root file-sentinels (`Cargo.toml` -> rust, `go.mod` -> go, ...) and
   immediate subdirectories; no supported language -> allow.
2. Requires everything committed when at least one language is gated: the
   gate reads the working tree, but the PR carries only the committed HEAD,
   so an uncommitted edit or an untracked file -> **deny**, naming the first
   files. The plugin's own `.dev-rules/` sentinels are ignored; a repo with
   no commit yet skips the check.
3. Resolves the base ref: the branch upstream (`@{upstream}`), else the remote
   default branch (`origin/HEAD`), else **absolute mode** (no base).
4. For each active language (honoring per-language opt-outs), runs
   `docker run [-v "$GIT_COMMON_DIR:$GIT_COMMON_DIR"] -v "$root:/src" -w /src ghcr.io/xgodev/quality-gate/<lang>:latest [--base <ref>]`
   (logs bind-mounted to a temp host dir). In Git Worktrees, `GIT_COMMON_DIR` is
   resolved and mounted so git commands inside `/src` succeed.
5. Maps the gate exit code to a decision:
   - `0` passed / bypassed, `3` no supported language -> **allow**
   - `1` regressed / threshold, `2` tool error -> **deny** (JSON
     `permissionDecision: "deny"` with a concise reason)
   - docker unavailable / image not pulled (`125`/`126`/`127`) -> **allow**
     (fail open; CI is the hard gate)

## Per-project opt-out (`.qg-hook.json`)

A repo can turn the PR-gate hook OFF for a given language with a versioned
`.qg-hook.json` at its root -- useful when a language's local gate is too slow
to run on every `gh pr create` (e.g. Rust) and CI already enforces it. The
check runs right after language detection, before docker is even consulted, so
a disabled language never pulls or runs the image.

    { "pr_gate": { "rust": false } }   // off for rust only
    { "pr_gate": false }               // off for every language

This is **not a bypass**: it sets no `QG_BYPASS_REASON`, writes no audit-log
entry, and touches no code, test, or ruleset. It declares that this language's
gate lives in CI only -- the hard, server-side guarantee is unchanged. The
`/gate` skill honors the same file: with a language disabled it no longer
auto-offers to run before a PR (you can still invoke it explicitly).

Fail-safe toward enforcement: an absent file, invalid JSON, a missing key, or
any value that is not exactly `false` leaves the gate **ON**. Only a literal
`false` disables it.

## Bypass

The hook adds no bypass logic of its own. Exporting `QG_BYPASS_REASON` (already
honored by every gate, and audit-logged) makes the gate return `0`, so the PR
is allowed. Example:

    QG_BYPASS_REASON="hotfix: gate infra down, reviewed manually" gh pr create

## Fail-open by design

A broken hook must never brick the user's git. If `jq` is missing, stdin is
malformed, `docker` (or its daemon) is unavailable, the image cannot be
pulled, no supported language is detected, or the project is not a git repo,
the hook allows the command and prints a note to stderr.

## Registration

Declared in `plugins/dev/hooks/hooks.json` (matcher `Bash`), which Claude Code
loads **automatically** because it sits at the `dev` plugin's standard hooks
path. The plugin manifest must NOT also reference it: a
`"hooks": "./hooks/hooks.json"` key in `plugins/dev/.claude-plugin/plugin.json`
duplicates the auto-loaded file and makes
the whole plugin fail to load (`manifest.hooks` is only for *additional*,
non-standard hook files). The script locates the gate through
`${CLAUDE_PLUGIN_ROOT}` and the project through `${CLAUDE_PROJECT_DIR}`.

For Google Antigravity, `plugins/dev/hooks.json` bridges Antigravity runtime
events via `hooks/antigravity-adapter.sh`, which loads the same canonical
`hooks/hooks.json` rules and honors the same opt-outs and bypasses. See
[`docs/antigravity.md`](antigravity.md).

## Known limitations

This hook is **advisory enforcement**, not a hard security boundary: it is
opt-in and it fails open. Detection keys on the leading tokens of each command
segment, so uncommon forms (a subshell-wrapped or `eval`-ed `gh pr create`)
are not gated. For a gate that cannot be sidestepped, enforce the gate in CI
(the `xgodev/quality-gate` reusable workflow) -- the hook is a fast local
check, not a replacement for a server-side gate.
