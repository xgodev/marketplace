# xgodev marketplace

The **`xgodev`** plugin marketplace: independent plugins for Claude Code and
Google Antigravity. Install only the ones you use.

| Plugin | What it brings | Docs |
|---|---|---|
| `dev` | Engineering discipline for any code, the Quality Gate, Go/boost, Rust (with Slint UI), Python and Java discipline, git flows, RED-first hooks | [dev-rules](docs/dev-rules.md), [quality-gate](docs/quality-gate.md), [golang-boost](docs/golang-boost.md), [hooks](docs/hooks.md) |
| `ux-ui` | UI/UX design: a searchable catalog plus UX methodology references | [ux-catalog](docs/ux-catalog.md) |
| `skill-rules` | Skill-authoring discipline: every skill portable across developers and machines | [skill-rules](docs/skill-rules.md) |
| `jovee` | Drive the JoVee guitar apps: their seven MCP servers plus a skill for using them safely on a live rig, with measured workflows for faults, A/B, volume matching and show prep | [jovee](docs/jovee.md) |

## Plugins

- **`dev`** -- the `dev` skill is a door routing to the leaf for the work
  at hand:
  - **dev-rules** -- macro, language-agnostic engineering discipline
    (data ownership, zero coupling, RED-first TDD, 100% coverage,
    docs-synced commits, documented contracts, in-repo docs with diagrams,
    verify-before-done, measure-before-optimizing, debugging by measurement), the ISO/IEC 25010 quality characteristics checked
    against their CWE defect entries on every change, plus the architecture
    LAWs (platform first, layers, interfaces, IoC, one responsibility,
    configuration, statelessness, lifecycle, contract first, standard
    layout, market framework, language and store chosen by the problem,
    many protocols, messaging as a contract, observable by default, feature
    flags), and git that follows the project's declared flow -- when none
    is declared the team picks one of five ready-made flows
    (`release-train`, recommended; Git Flow, GitHub Flow, GitLab Flow,
    trunk-based) with SemVer tags and Conventional Commits. Work outside
    the current issue is proposed as a new issue plus a separate session,
    created only after the user's yes. A new feature resting on one
    request or an opinion is assessed first (`go` / `needs-clarification` /
    `kill`, the owner decides) before it is designed. Each language leaf
    says how a LAW is written in that language.
  - **Quality Gate** -- the gate flow, an architecture hook (every `git
    commit` runs only the gate's `architecture` check: layers, a framework
    in the domain, workarounds; no test run) and a PR-gate hook (`gh pr create`
    is gated; `git push` never is). The gate itself lives in
    [`xgodev/quality-gate`](https://github.com/xgodev/quality-gate) and
    ships as per-language Docker images
    (`ghcr.io/xgodev/quality-gate/<lang>`); the plugin runs the image
    (`docker` required, fails open when absent). It fails only when a
    change worsens a metric vs a base ref, and supports Git Worktrees and
    monorepos configured via `.qg.yaml`. A repo can turn the PR-gate hook
    off per language with a `.qg-hook.json` (`{"pr_gate": {"rust": false}}`)
    when a local gate is too slow to run on every PR and CI already
    enforces it -- not a bypass.
  - **Go / boost** -- grouped-index documentation for
    [`xgodev/boost`](https://github.com/xgodev/boost), the modular Go
    service framework, plus Go language discipline.
  - **Rust** (with Slint UI accessibility and view refresh), **Python** and
    **Java** discipline.
  - **Hooks** -- RED-first enforcement, a skill gate that denies writing
    a code file before the session invoked the `dev` skill, a main-folder
    guard (Edit/Write and Bash writes go to a `.solvers/` clone, set up in
    one run by the shipped `solver-setup.sh`), a line-cap guard, a
    git-flow guard that denies a direct commit or an out-of-flow merge on
    the branches the declared flow protects, an opt-in build-lock guard
    (one build or test at a time per machine, through a shipped lock
    wrapper), an interface-rules prompt hook that enforces the DDD
    layers in any code edit (a business rule in the User Interface, presentation logic
    in the Domain or Application layer, work on the UI thread other than
    drawing: denied), reminders, and the PR gate
    (which requires everything committed).
  - **Dependency: [`superpowers`](https://github.com/obra/superpowers)** --
    core skills library by Jesse Vincent (TDD, debugging, collaboration
    patterns), resolved from the official `claude-plugins-official`
    marketplace and auto-installed with `dev`. An existing
    `superpowers@claude-plugins-official` install satisfies it -- no
    duplicate copy.
- **`ux-ui`** -- the design skill: a searchable catalog (palettes, styles,
  typography, charts, UX guidelines, per-framework patterns) plus UX
  methodology references. Catalog data is queried by a bundled engine,
  never loaded into context. The `dev` door routes design work here, so
  install it alongside `dev` if you build UIs.
- **`skill-rules`** -- skill-authoring discipline: every skill must be
  portable across all developers and machines (no user paths, no absolute
  paths to other repos, no pinned versions).
- **`jovee`** -- for people who play through JoVee (Rig, Studio, Jam, Live,
  Tone, Lut, Router). Installing it registers the seven apps' MCP servers
  (`http://127.0.0.1:4123` ... `4183`, one per app); each app answers while
  it is open with Settings -> System / Integrations -> MCP server on. The
  `jovee` skill says which app owns which request, what to do when a server
  fails to connect, and how to write to a live rig: read the value first,
  say what changes, re-read after the write, restore what was temporary.
  Four workflows the apps do not run themselves, each loaded only when
  asked: diagnose no sound / wrong level / noise / crackle / latency stage
  by stage from the app's own meters and counters; A/B two presets at
  matched level; match the volume of presets and scenes; check the rig
  before a show.

Skills are namespaced by their plugin: `dev:dev`, `ux-ui:ux-ui`,
`skill-rules:skill-rules`, `jovee:jovee`. They trigger on natural phrases (e.g. "run
quality gate" / "run QG") without the prefix.

## Install

### Claude Code

```text
/plugin marketplace add git@github.com:xgodev/marketplace.git
/plugin install dev@xgodev
/plugin install ux-ui@xgodev
/plugin install skill-rules@xgodev
/plugin install jovee@xgodev
```

Install any subset. The `superpowers` dependency auto-installs with `dev`,
no extra step: it resolves from `claude-plugins-official` (preconfigured in
Claude Code; an existing install satisfies it).

### Windows

The `dev` hooks are bash scripts that need `bash` and `jq`. Claude Code
runs hooks in Git Bash when Git for Windows is installed; without it they
run in PowerShell, where they fail, and a failing `PreToolUse` hook can
block the tool call. Install Git for Windows, then `jq`
(`winget install jqlang.jq`): Git Bash does not ship it, and without `jq`
the hooks allow every call and enforce nothing. The Quality Gate also needs
Docker; without it the gate is skipped.

### Upgrading from `claude-plugin@xgodev`

The single `claude-plugin` was split into `dev`, `ux-ui` and `skill-rules`.

- `marketplace.json` renames `claude-plugin` to `dev`: once the marketplace
  updates, Claude Code rewrites `claude-plugin@xgodev` to `dev@xgodev` in
  your settings. Run `/plugin install dev@xgodev` once to fetch it -- until
  then a session reports `Plugin "dev" not cached`.
- `ux-ui` and `skill-rules` are new plugins: install them by hand
  (`/plugin install ux-ui@xgodev`, `/plugin install skill-rules@xgodev`).
- A plugin or settings file that names `claude-plugin@xgodev` switches to
  `dev@xgodev` (plus `ux-ui@xgodev` / `skill-rules@xgodev` if it uses them).
- The repository moved from `xgodev/claude-plugin` to `xgodev/marketplace`.
  GitHub redirects the old URL; point your marketplace source at the new
  one when convenient. The marketplace name stays `xgodev`.

### Google Antigravity

Antigravity loads plugins from a folder, so a clone of this repository is
the source. Link every plugin globally (`~/.gemini/config/plugins/<plugin>`):

```bash
./scripts/install-antigravity.sh
```

Only some plugins, or into one project (`<dir>/.agents/plugins/<plugin>`):

```bash
./scripts/install-antigravity.sh dev ux-ui
./scripts/install-antigravity.sh --project /path/to/project dev
```

See [`docs/antigravity.md`](docs/antigravity.md) for full integration
details.

## Update

Inside Claude Code:

```text
/plugin update dev@xgodev
```

From the CLI:

```bash
claude plugin update dev@xgodev
```

Same for `ux-ui@xgodev`, `skill-rules@xgodev` and `jovee@xgodev`. If it reports
`Plugin "..." not found`, specify the scope explicitly (`--scope user`,
`project`, `local`, or `managed`); `claude plugin list` shows where it is
installed. For Antigravity, `git pull` in the clone.

### Auto-update

Third-party marketplaces have auto-update disabled by default. Enable it via
`/plugin` -> **Marketplaces** -> `xgodev` -> **Enable auto-update**,
or declaratively in `~/.claude/settings.json`:

```json
{
  "extraKnownMarketplaces": {
    "xgodev": {
      "source": {
        "source": "git",
        "url": "git@github.com:xgodev/marketplace.git"
      },
      "autoUpdate": true
    }
  }
}
```

> An update is only recognized when the plugin's `version` is incremented.
> Commits without a version bump do not trigger an update.

## Context-window overhead

The always-on cost of a plugin is the name + description lines of its
skills plus its registration metadata; everything else is pay-per-use.
Installing only the plugins you use drops the others' lines.

| Component | Always-on | Loaded when |
|---|---|---|
| `dev` skill description (door: engineering, gate, boost, rust, python, java, git, design routing) | ~118 tokens | every session with `dev` |
| `ux-ui` skill description | ~85 tokens | every session with `ux-ui` |
| `skill-rules` skill description | ~40 tokens | every session with `skill-rules` |
| `jovee` skill description | ~110 tokens | every session with `jovee` |
| `dev` router SKILL.md + the leaf it routes to | 0 | only when the skill fires |
| Hooks (PR gate, RED-first, skill gate, main-folder, line-cap, git-flow, build-lock, issue reminder, mode prompt) | 0 | never (run as processes) |
| Interface-rules hook (a prompt hook) | 0 in the session | one background-model call per Edit/Write of a code file |
| MCP servers (`jovee` only: one per JoVee app) | tool names of each app that is open (tool search, the Claude Code default) | a tool's definition when it is used |

## Token hygiene

An installation drifts: a plugin left enabled in one project re-arms the
subagent-dispatch skills, an MCP server ends up declared three times, the
memory index grows until it is charged on every request, and finished agent
workspaces sit on disk by the gigabyte. `tools/token-hygiene/hygiene` audits
all of that deterministically, in under a minute, read-only unless you pass
`--fix`:

```bash
tools/token-hygiene/hygiene
HYGIENE_OWNERS="myorg" tools/token-hygiene/install-daily --hour 9
```

The daily run appends plain text to `~/.claude/hygiene.log`. It is a file and
not a scheduled agent session on purpose: an agent session is the expense the
tool exists to prevent. It is a repository tool, not a plugin. See
[`docs/token-hygiene.md`](docs/token-hygiene.md).

## Repository layout

```
.claude-plugin/marketplace.json   the xgodev marketplace: one entry per plugin
plugins/
  dev/                            .claude-plugin/ + .antigravity-plugin/ manifests,
                                  assets/logo.svg, hooks.json (Antigravity bridge),
                                  hooks/ (hooks.json registry, antigravity-adapter.sh,
                                  quality-gate/{pr,architecture}-gate.sh, dev-rules/, test/),
                                  skills/dev/ (SKILL.md door, engineering/,
                                  golang/boost/, rust/, python/, java/)
  ux-ui/                          manifests + skills/ux-ui/ (catalog + references)
  skill-rules/                    manifests + skills/skill-rules/
  jovee/                          manifests, .mcp.json (Claude Code) + mcp_config.json
                                  (Antigravity): the seven app servers; skills/jovee/
                                  (SKILL.md + diagnose, ab-compare, level-match,
                                  show-prep leaves)
scripts/                          check_manifests.sh (manifest + version rules),
                                  install-antigravity.sh (per-plugin installer),
                                  verify_references.py, verify_config_roots.py
                                  (boost skill checkers), check_laws.py,
                                  check_door.py (dev LAW registry + door
                                  table), test/
tools/token-hygiene/              hygiene (driver) + checks/ + install-daily
docs/                             marketplace design + per-area docs
```

The marketplace rules (two synced manifests per plugin, one version, no
cross-plugin paths) are in [`docs/marketplace/README.md`](docs/marketplace/README.md).
The quality gate is not bundled here -- it lives in
[`xgodev/quality-gate`](https://github.com/xgodev/quality-gate) as Docker
images. See [`docs/quality-gate.md`](docs/quality-gate.md).

## License

MIT -- see [LICENSE](LICENSE).

- Version: 2.19.0
