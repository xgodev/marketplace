# dev-rules

A single macro, **language-agnostic engineering-discipline** Claude Code
plugin. It encodes how to write, edit, and refactor code well in any
language -- the methodology and decision rules a mechanical gate cannot
measure (data ownership, zero coupling, single source of truth, RED-first
TDD, docs-synced commits, every exported unit documenting its contract,
technical docs with text diagrams kept in the repo, honest failure,
verify-before-done, measure each phase before optimizing, safe file
splits, concurrency-first design, 100% test coverage, debugging by
measurement -- LAWs 44-51) and the architecture LAWs
19-36 (platform before
code, three layers, no vendor binding, contract alone with implementations
apart, inversion of control, one public method per handler/service,
configuration by convention, stateless processes, operable lifecycle,
contract first, the ecosystem's standard layout, the market framework,
the language and the store chosen by the problem, many protocols over one
service, messaging as a contract with the broker proposed, observable by
default, everything behind a feature flag). `plugins/dev/skills/dev/engineering/rules.md` is the index (one line
per rule, which group to open); the full rules live in eight groups under
`plugins/dev/skills/dev/engineering/rules/` (flow, design, quality, testing, errors,
architecture, ddd, debugging). The ddd group (LAWs 59-71) turns Eric Evans' Domain-Driven Design Reference (CC BY 4.0) into rules and makes every delivery prove them with file:line (LAW 71). The quality group (LAW 40) adopts the ISO/IEC 25010
product quality model as the checklist every change answers, with CWE
entries as the concrete defects to rule out under each characteristic. Those say WHAT; each language leaf
(`plugins/dev/skills/dev/golang/index.md`, ...) says HOW in that language.

LAW 41 makes git follow the project's declared flow. The `engineering/git.md`
leaf finds it (`"git_flow"` in `.dev-rules.json`, or the repo's own docs);
when none is declared it shows the team five ready-made flows to pick from
before the first branch -- `release-train` (recommended: issue branches
board the one active `release/vX.Y.Z`, cut from `main`, merged into `main`
and tagged; no `develop`), Git Flow, GitHub Flow, GitLab Flow and
Trunk-Based Development, one file each under `engineering/git/` -- and
records the pick in the repo. It also holds the rules every flow shares:
SemVer versions as annotated `vX.Y.Z` tags, Conventional Commits, branch
name `{type}/issue-N`, explicit staging, conflicts resolved by hand (never
`-X ours`/`-X theirs`), no rewriting of shared history, milestone before
closing an issue.

LAW 42 keeps each issue to its own work. A fix or subject the current issue
does not need stays off its branch (not even as its own commit); the agent
proposes it in one line as a new issue plus a separate session and creates
nothing until the user says yes. Then it searches open and closed issues
for one that already covers it, creates the issue only if none does, and
starts the session with a self-contained brief (issue link, scope, done
criteria), titled `TYPE - #N title`. A `SessionStart` hook carries the rule
into every session in a git repo (see *unrelated-work reminder* below).

LAW 13 opens with an assessment when the request is a NEW feature whose
need rests only on an opinion or a single request: the
`engineering/assess.md` leaf has the agent send one message before any
design -- problem, evidence for, evidence against and cost, options with
"do nothing" among them, and a verdict (`go`, `needs-clarification`,
`kill`; one request or an opinion is never `go`). The owner decides; the
decision is recorded on the idea's issue or in `docs/<idea>/`, and an
owner `go` against the verdict is recorded as theirs. Only then does
brainstorming start.

It is the companion to the [Quality Gate](quality-gate.md), whose Docker
images this plugin runs: the gate catches mechanical metric regressions (fmt, lint,
build, test, complexity, coverage); `dev-rules` governs the judgment the
gate cannot see. Use them together, not interchangeably.

It is a **discipline-enforcing** skill: rigid, concise, applied **before**
writing -- not a passive reference skimmed after the fact.

## Install

`dev-rules` ships in the `dev` plugin (`dev@xgodev`) -- see the
[repo README](../README.md) for install and update instructions in Claude Code,
and [`docs/antigravity.md`](antigravity.md) for Google Antigravity. Both harnesses
share the exact same state machine and sentinels (`.dev-rules/`).

## Enforcement hooks (shipped with the plugin)

`dev-rules` ships language-agnostic hooks that fire in every project where the
plugin is enabled. They make LAW 1 (RED-first) and LAW 13 (spec-driven flow)
deterministic instead of advisory.

**Requirement:** `jq` on `PATH`. Without it the hooks degrade to warn + allow
(they never block when they cannot inspect the call).

**State machine** (sentinels live under `<workspace>/.dev-rules/`, see
*Sentinel scope* below):

| Sentinel | Production READ | Production EDIT |
|---|---|---|
| none (bug default) | blocked | blocked |
| `.mode-feature` | allowed | allowed |
| `.red-first-unlocked` | allowed | allowed |

Test files, docs, and config are never blocked. Directory-scoped Bash
reads (`grep -r dir/`, `rg dir/`, `ls dir`, `find`, `tree`) are gated
like file reads: a directory that can contain files matching a
production glob counts as production (issue #6).

**Start of a cycle:** while no mode is chosen, a `UserPromptSubmit`
hook announces LAW 13 (ask the user: bug vs feature vs disable) so the
gate engages before the first production read, not at it. It announces
once per session and workspace -- the instruction stays in the context,
and the red-first guard repeats it on a denied read or edit -- keyed on
the hook's `session_id` with a marker under `$TMPDIR` (never in the
repo); a payload without `session_id` gets it on every prompt. It goes
silent as soon as a sentinel exists and under the kill switches; it
never blocks.

**Bug flow:** brainstorm with the user -> write the failing test (allowed) ->
see it RED -> `touch .dev-rules/.red-first-unlocked` -> read code and fix.

**Feature flow:** brainstorm -> `touch .dev-rules/.mode-feature` -> read code,
plan (`writing-plans`), and write the code. Red-first is the bug gate, so feature
mode unlocks edits too; TDD is still expected, governed by the plan and review
rather than the hook, and batched per delivery, never per plan unit: write all
the tests -> one compile + run, all RED -> implement everything -> one run of
the same targeted tests, all GREEN -> one commit (LAW 13). The full suite stays
in CI.

A cycle-closing commit (`fix(`/`feat(`/`bugfix(`/`Fix #`/`Fixes #`) auto-clears
both sentinels of the workspace it ran in, so the next cycle re-brainstorms
and re-REDs. That is why the commit closes the delivery: committing per plan
unit would force a new cycle per unit.

**Sentinel scope (per workspace).** A sentinel belongs to ONE workspace --
the one the call targets -- and never unlocks or re-arms another:

- `Read`/`Edit`/`Write`/`Grep`/`Glob`: the nearest `.solvers/<name>/`
  ancestor of the path, otherwise the project root. The tool's `file_path`
  (or `path` / `glob`) is one path, never split on spaces, so a clone under
  `/Volumes/MY DISK/...` uses its own sentinels.
- `Bash`: the effective cwd -- the target of `cd <dir> && ...` or
  `git -C <dir>` when present, otherwise the hook input's `cwd` -- and any
  path token resolved against it (`cat .solvers/A/src/x.go` from the root
  uses A). The command is split into words the way the shell splits it:
  a quoted or backslash-escaped space does not end a word, so
  `cd "/Volumes/MY DISK/.../.solvers/A" && cat src/x.go` and
  `cat "/Volumes/MY DISK/.../.solvers/A/src/x.go"` both use A; quotes are
  removed; `; & | ( ) < >` split off; `$(...)` and backticks (inside `"..."`
  too) are split as the commands they are; a heredoc body is stdin data, not
  words; `$VAR` is not expanded and stays literal text. A word with `:` is
  checked part by part (`-v "$PWD:/src"` is a volume spec, not production).
  A leading `~` in the `cd`/`-C` target or a path token is `$HOME`,
  as the shell expands it (`cd ~/repo/.solvers/A && ...` uses A); a quoted
  `"~/x"` and `~user` stay literal.
- A path in NO workspace -- outside the project and outside every
  `.solvers/<name>/` -- is not this project's file and is never gated: an
  absolute token like `/src` (a path inside a container, as in the quality-gate
  `docker run -v "$PWD:/src" -w /src ... >result.json`) is skipped, never
  treated as production of the root. A `.solvers/<name>/` clone outside the
  project still uses its own sentinels.
- The cycle-closing commit clears only the committing workspace's sentinels.
- The start-of-cycle prompt checks the session cwd's workspace. A root
  session with `.solvers/` workspaces present is told to create sentinels in
  `.solvers/<name>/.dev-rules/`, never in the root: a root sentinel only
  unlocks the root itself.

**Per-repo config / opt-out (`.dev-rules.json` at the repo root):**

```json
{
  "enabled": true,
  "production_globs": ["src/**", "internal/**", "crates/**/src/**"],
  "test_globs": ["**/*_test.*", "**/tests/**", "**/*.spec.*"],
  "main_folder_guard": false,
  "line_cap_guard": true,
  "skill_gate": true,
  "required_skills": ["<plugin>:<skill>"],
  "line_cap_default": 500,
  "line_caps": { ".go": 600, ".ts": 400 },
  "git_flow": "release-train",
  "git_flow_guard": true,
  "git_flow_direct_paths": ["site/**"],
  "build_lock": true,
  "build_lock_commands": ["cargo build", "cargo test", "go test"],
  "solver_setup": "make deps",
  "solver_run": "make run"
}
```

`"git_flow"` declares the project's git flow (`release-train`, `gitflow`,
`github-flow`, `gitlab-flow`, `trunk-based`); the `dev` skill's
`engineering/git.md` leaf reads it, and so does the git-flow guard below.
`"enabled": false`
disables all gating for the project. Omit the file to use
built-in detection (production segments: `src lib app cmd internal pkg crates
domain`, minus test/docs/config).

### Kill switches (all dev-rules guards at once)

When a gate blocks, the agent is instructed to ASK THE USER which flow
applies (bug -> RED first; feature -> `.mode-feature`) -- or the dev may
simply disable the gates:

| Switch | Scope | How |
|---|---|---|
| `DEV_RULES_OFF=1` | one session | launch with `DEV_RULES_OFF=1 claude` (env dies with the process) |
| `.dev-rules/.off` | until removed | `touch .dev-rules/.off` / `rm .dev-rules/.off` any time; commits never clear it |
| `"enabled": false` | the project | in `.dev-rules.json` |

They disable the RED-first guard (read and edit), the main-folder guard, the
line-cap guard, the skill gate, the git-flow guard and the build-lock guard together, and silence the mode-prompt,
issue-comment, push-after-commit and unrelated-work reminders.

### main-folder guard (opt-in)

With `"main_folder_guard": true`, the plugin treats agent changes to the
main working tree as NOT RECOMMENDED and enforces the isolated-workspace
flow: a write to a file of the MAIN working tree is denied -- by
`Edit`/`Write`, or by a `Bash` command that writes one (a `>`/`>>`
redirect, `tee`, `touch`, `mkdir`, `sed -i`/`perl -i`, the target of
`cp`/`mv`/`install`/`ln`, `dd of=`; each target resolved against the `cd`
in force where it appears) -- and so are bare mutating VCS commands (`git
commit/push/merge/rebase/reset/checkout/...`) whose working tree is the
main folder. Work happens inside `.solvers/<task-name>/` clones (`git -C
.solvers/<name> ...` and writes under `.solvers/` pass). Keyed off what the
operation TARGETS, so a session rooted in the main folder can still set up
and drive the clone. Reads/greps, `git status/log/diff/fetch`, `git clone`,
and writes to `.solvers/`, `.claude/`, `.git/` (e.g. `.git/info/exclude`),
the `.dev-rules/.off` kill switch, or outside the project are never
blocked. Control files live in the clone: a root `.dev-rules/` sentinel
(`.mode-feature`, `.red-first-unlocked`, ...) is denied with a pointer to
`.solvers/<name>/.dev-rules/`, since in the root it would gate only the
root. Default: OFF (projects not using the `.solvers/` convention are
unaffected).

The guard never creates the clone itself -- it instructs the AGENT to
create it after asking the user, with `solver-setup.sh` (below) or by hand
(`git clone <remote> .solvers/<name>`, with `.solvers/` ignored). A workspace is always a CLONE with its
own `.git`, never a worktree: `git worktree add` is denied, because a
worktree registers its branch in the main `.git` and breaks `git checkout`
there. **Clone naming:** `issue-<n>` when the work has a related issue;
when there is none, a session/task slug (e.g. `sess-<yyyymmdd>-<short-task>`),
so every session still gets its own isolated folder.

### solver-setup.sh (workspace setup script)

`hooks/dev-rules/solver-setup.sh <name> [<branch>] [--base <ref>]` sets up
one task's clone in one run, from the main folder:

1. Adds `.solvers/` to `.git/info/exclude` when it is not ignored yet.
2. Clones `origin` into `.solvers/<name>` (refuses a worktree or a
   non-empty folder that is not a clone) and fetches the tags.
3. Switches to `<branch>`: an existing local branch, else the remote one
   (tracked), else a new branch cut from the flow's base -- on
   `release-train` the active release (the highest `release/vX.Y.Z` with
   no `vX.Y.Z` tag) and `main` for `hotfix/*`; on `gitflow` `develop`, and
   `main` for `bug/*` and `hotfix/*`; otherwise the remote's default
   branch. `--base <ref>` overrides it. Without `<branch>` it keeps the
   clone's current branch, unless that is the default branch.
4. Pushes the branch with its upstream when it has none or is ahead.
5. Runs `"solver_setup"` from `.dev-rules.json` inside the clone (the
   project's prerequisites: dependencies, generated files, a copied
   config); a failure stops the script with the command to fix.
6. Prints `clone:`, `branch:` and, when `"solver_run"` is set, the
   absolute `run: cd "<clone>" && <solver_run>` line for the validation
   checklist (LAW 53).

Re-running it completes what is missing and changes nothing else. The
main-folder guard's deny message gives its absolute path.

### git-flow guard (on once a flow is declared)

A `PreToolUse` hook on `Bash` that holds the declared flow at the branches
it protects. It reads `"git_flow"` from the `.dev-rules.json` COMMITTED at
`HEAD` of the repo the command targets (so the commit that declares the
flow passes, and a repo with no declared flow is not gated):

| Flow | No direct commit on | Merges into `main` allowed from |
|---|---|---|
| `release-train` | `main` | `release/*`, `hotfix/*` |
| `gitflow` | `main`, `develop` | `release/*`, `hotfix/*`, `bug/*` (`develop` takes any branch) |
| `github-flow`, `gitlab-flow` | `main` | any branch |
| `trunk-based`, any other name | -- | not gated |

A merge is `git merge <branch>`, `git pull <remote> <branch>` and
`gh pr create` (base from `--base`/`-B`, else the remote's default branch;
head from `--head`/`-H`, else the current branch). The target is the branch
the command runs on, following `git switch`/`git checkout` earlier in the
same command, `git -C <dir>` and `cd <dir> &&`. Always allowed: syncing a
branch with its own remote (`git merge origin/main`, a bare `git pull`),
`git merge --abort/--continue/--quit`, and the commit that concludes a merge
(`MERGE_HEAD` present). The deny names the flow and the branch, points at
the flow's leaf in the `dev` skill, and tells the agent to ASK THE USER
rather than work around it.

Repo exceptions live in the same file: `"git_flow_direct_paths"` lists globs
that may be committed straight on a protected branch (a docs site published
from `main`, say). The commit passes only when every path it carries --
already staged, `git add`-ed earlier in the same command, or named as a
pathspec -- matches one; `git add -A`, `git add .` or `git add -u` before it
make the set unknown, so the commit is denied. Merges are never exempt.
Disable the guard for a repo with `"git_flow_guard": false`.

### issue-comment reminder (on by default, never blocks)

After a `git push` on an issue branch (`feature/issue-N`, `bugfix/issue-N`,
any branch containing `issue-N`), a PostToolUse hook injects a reminder to
comment issue #N with the commit hash(es), files changed, and build/test
result. Reminder only -- it never denies anything, and it is silent off
issue branches, outside git repos, and under the kill switches.

### push-after-commit reminder (on by default, never blocks)

After a `git commit` that the same command does not also push, a
PostToolUse hook injects a reminder to `git fetch` and `git push` right away
(`git pull --rebase` and retest first when the remote moved). A commit left
local is invisible to every other clone, to CI and to repos that install this
one from its remote. Reminder only -- silent when the command pushes too, and
under the kill switches.

### unrelated-work reminder (on by default, never blocks)

A `SessionStart` hook puts LAW 42 into every session that opens inside a
git repo, on every start source (startup, resume, clear, compact): a fix or
subject the current issue does not need stays off its branch and is
proposed to the user in one line as a new issue plus a separate session;
only after their yes does the agent search open and closed issues for one
that covers it, create the issue if none does, and start the session with
a self-contained brief, titled `TYPE - #N title`. The rule is in context
before the first unrelated finding, not only once the dev skill is read.
Context only -- it never denies anything, and it is silent outside git
repos and under the kill switches.

### skill gate (on by default)

Denies writing a CODE file while the session has not invoked the `dev`
skill. Code is decided by extension (`.go .rs .slint .py .java .kt .kts
.scala .groovy .ts .tsx .js .jsx .mjs .cjs .c .h .cc .cpp .cxx .hpp .cs
.swift .rb .php .dart .lua .ex .exs .vue .svelte`; test files included).
Writes it sees: `Edit`, `Write`, `MultiEdit`, and a `Bash` command that
writes the file (a `>`/`>>` redirect, `tee`, `sed -i`/`perl -i`, the target
of `cp`/`mv`/`install`/`ln`, `dd of=`). It reads the hook input's
`transcript_path` and looks for a `Skill` tool call with skill `dev:dev`
(or the user's `/dev:dev` command); a mention in prose does not count.
`dev:dev` is always required; a project adds its own required skills (a
stack-specific dev skill from another plugin, say) with
`"required_skills": ["<plugin>:<skill>", ...]`, and every one of them must
be invoked too. The deny names each missing skill and tells the agent to
invoke them, read `engineering/rules.md` and the leaf the `dev` door table
routes the language to, then retry. Bug and feature
work alike: no `.dev-rules/` sentinel (`.mode-feature`,
`.red-first-unlocked`) unlocks it. Fails open with a warning when `jq` or a
readable transcript is missing (Antigravity sends no `transcript_path`, so
there it only warns). Disable per repo with `"skill_gate": false`.

### line-cap guard (on by default)

Denies `Edit`/`Write` that would GROW a source file to over its line cap
-- a file already over it, an edit that takes a file past it, or a new
file born over it -- forcing a split BEFORE the file gets bigger: the
agent side of the debt ratchet (LAW 54). Shrinking edits and split
rewrites always pass, as do test files and docs/config. Caps:
per-extension via `"line_caps"`, global default via `"line_cap_default"`
(built-in default: 500). Disable with `"line_cap_guard": false`.

### build-lock guard (opt-in)

For a machine where several agent sessions build and test the same kind
of project: two builds at once fight for CPU and memory, and on a shared
build path overwrite each other's artifacts. With `"build_lock": true`, a
`PreToolUse` hook on `Bash` denies a build or test that runs straight --
`cargo build|test|check|run|nextest|clippy|doc|bench` and `go
build|test|run|vet` by default -- and points to the wrapper
`hooks/dev-rules/build-locked.sh`, which runs the same command under one
machine-wide lock: `bash <plugin>/hooks/dev-rules/build-locked.sh cargo
test -p core` (the deny message gives the absolute path). Matched as the
command of a segment (after `;`, `&&`, `||`, `|`, `(`), past leading
`VAR=value`, `time`/`env`/`nice` and a cargo `+toolchain`; `cargo fmt`,
`cargo metadata`, `go mod` and anything the wrapper runs pass.
`"build_lock_commands"` replaces the default list: each entry is `"<tool>
<subcommand>"`, or a bare `"<tool>"` for all of it (`"make"`).

The wrapper's lock is a directory holding the holder's pid
(`$DEV_BUILD_LOCK_DIR`, default `${TMPDIR:-/tmp}/dev-build.lock`). A run
that finds it held waits, saying once which pid it waits for; a lock whose
holder is gone (or that never got a pid and is over a minute old) is taken
over. The holder exports `DEV_BUILD_LOCK_HELD=1`, so a script it runs can
call the wrapper again without waiting on itself. The exit code is the
command's own. Default: OFF. The kill switches turn the guard off; the
wrapper works with or without it.

### interface-rules hook (on by default, Claude Code only)

Enforces LAW 58, Domain-Driven Design's layered architecture (Evans):
the User Interface layer shows information and interprets the user's
actions, the Application layer coordinates use cases, the Domain layer
holds every business rule. A `PreToolUse` **prompt** hook
(`"type": "prompt"`: the background model judges the edit and answers
`{"ok": ...}`), so it is the one `dev` hook that spends tokens and adds a
few seconds per call. It runs on `Edit`/`Write` of code files, one `if`
pattern per extension (`slint`, `tsx`, `jsx`, `vue`, `svelte`, `swift`,
`dart`, `xaml`, `qml`, `rs`, `go`, `ts`, `js`, `py`, `kt`, `java`, `cs`,
`cpp`; no directory pattern, so no file is judged twice). The model
first sorts the file: User Interface code is checked for rules 1 and 3,
Domain or Application code for rule 2; tests, config and Infrastructure
pass. It DENIES the call (the reason goes back to the agent as the tool
error, `continueOnBlock`):

1. **A business rule in the User Interface** -- a price, a discount or a
   total, a status or an eligibility (an order can be cancelled, an
   account is overdue), invariants and validation of business data,
   filtering or sorting by a business criterion, state the business must
   remember kept only in the view.
2. **Presentation logic in the Domain or Application layer** -- layout,
   hover, focus, animation, visual state, which panel, dialog or tab is
   open, the selected item, visible columns, formatting a computed value
   for display (currency, percentage, date), value to pixels and back,
   the timing of a toast. An entity field, a use case, a domain service
   or a public API that gains one (`openPanel`, `selectTab`,
   `visibleColumns`, `formatPercent`) is denied.
3. **Work on the UI thread** other than drawing what a background worker
   already computed (I/O, decoding, parsing, heavy computation).

Decision test in its prompt: would another client of the same domain --
another UI, a public API, a batch job, a test with no UI -- need it?
Yes -> Domain; no -> User Interface. `rust/slint.md` rule 8 has the
Slint shape. A prompt hook cannot read `.dev-rules.json` or the
environment, so the kill switches do not reach it; turn it off with
`disableAllHooks` or by disabling the `dev` plugin. The Antigravity
adapter runs command hooks only, so Antigravity does not run it.
