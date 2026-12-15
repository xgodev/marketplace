# CLAUDE.md -- xgodev marketplace

This repo (`xgodev/marketplace`, formerly `xgodev/claude-plugin`) is the
**`xgodev` plugin marketplace**: `.claude-plugin/marketplace.json` lists
independent plugins, each in `plugins/<name>/` (source `./plugins/<name>`),
each installable on its own in Claude Code (`<name>@xgodev`) and in Google
Antigravity:

- `dev` -- the `dev` skill door (engineering rules, gate flow, Go/boost,
  Rust/Slint, Python, Java, git flows), EVERY hook, and the `superpowers`
  dependency.
- `ux-ui` -- the design skill (catalog + references).
- `skill-rules` -- the skill-authoring portability skill.
- `jovee` -- for people who play through the JoVee guitar apps: the seven
  apps' MCP servers (`.mcp.json` / `mcp_config.json`) plus the `jovee`
  skill for using them safely, with four workflow leaves.

Design, layout and migration: `docs/marketplace/README.md`. The **quality
gate** is not here: it lives in `xgodev/quality-gate` (per-language Docker
images on GHCR); `dev` only CONSUMES those images via the `gate.md` skill
and the PR-gate hook. The plugins ship ONLY what is their own: no
third-party MCP servers (users who want one add it to their own config);
the one MCP exception is `jovee`, whose servers are the JoVee apps' own.
`tools/token-hygiene/` is a repo tool, not a plugin.

These are hard rules, most of them learned the expensive way in the source
repos. Read them before changing anything.

## Hard rules (repo-wide)

- **Docs are ALWAYS updated in the same change. No exceptions.** Any change
  to code, structure, behavior, or version updates -- in the **same
  commit** -- every doc it affects: `README.md`, `CHANGELOG.md`, this
  `CLAUDE.md`, `docs/**`, per-language `<lang>/README.md`, the skills'
  `SKILL.md`s, and both manifests' `description` if it no longer matches
  reality. A doc that lies is a defect, not a follow-up.
- **One version for the whole marketplace.** A version change moves
  together, same commit: `version` in EVERY plugin's two manifests
  (`plugins/<name>/.claude-plugin/plugin.json` and
  `plugins/<name>/.antigravity-plugin/plugin.json`), the README
  `- Version:` line, and a `CHANGELOG.md` entry. Any content change
  anywhere (a skill, a hook, a script) bumps it, or auto-update will not
  pick it up. `scripts/check_manifests.sh` (CI) fails on any drift.
- **Two manifests per plugin, kept in sync.** `name` (= the folder name),
  `version` and `description` are identical in the Claude and the
  Antigravity manifest; every plugin is listed in `marketplace.json` with
  source `./plugins/<name>` and every entry has a folder.
  `scripts/check_manifests.sh` enforces all of it -- run it before commit.
- **A plugin never reaches into another plugin's folder.** Claude Code
  caches each plugin on its own, so a relative path to a sibling plugin
  (`../ux-ui/index.md`) does not resolve. A cross-plugin pointer names the
  skill (`invoke the ux-ui skill`) and says what to do when it is not
  installed (2.0.0: the dev door's UI row).
- **Every change that impacts the plugin ships released.** The bump
  (patch for docs/fixes, minor for new rules/features) goes out in the
  same push as the content -- never park content under `[Unreleased]`
  waiting for a release call, and never ask the owner whether to
  release. Content pushed without a bump never reaches installed users.
- **English only. Everywhere.** Docs, manifests, skills, code comments, and
  all runtime output. Public OSS -- no Portuguese anywhere.
- **Zero proprietary / internal references.** No employer/client company
  or product names, internal hosts, or private repo URLs -- in code,
  docs, keywords, or examples. Before push, sweep for the internal names
  you know apply (the pattern itself must NOT be written in this public
  repo -- naming the names here is itself a leak).
- **The plugin knows no consumer project.** Work here is about the plugin
  only: never name the owner's other projects in content, commits, chat,
  proposals or follow-ups, and never offer to adopt a change in one of them
  (that happens in that project's own session). A real case becomes a
  generic example (`site/**`, not "<project>'s site"). Carve-out: the
  `jovee` plugin is JoVee's own plugin, so it names JoVee and its apps --
  and nothing else of the owner's.
- **Generic content speaks the textbook, not one system.** A rule, a hook
  prompt or an example states the concept in the standard vocabulary of
  its pattern (DDD layers: User Interface, Application, Domain,
  Infrastructure; GoF; PoEAA) and uses neutral examples (a price, an
  order's status), never one system's architecture or domain (its
  `Command` type, its protocols, its audio terms). Not every system has
  commands or MCP. **Why:** 2.16.0 shipped the interface-rules hook in one
  project's terms (Command, MCP, MIDI, note and cents) and the owner said
  "nem todo sistema usa command" and "domain driven design".
- **ASCII identifiers/commands; `--` not em-dash** in anything new.
- **Never guess Claude Code plugin specifics.** Verify against
  https://code.claude.com/docs (plugins / plugin-marketplaces /
  plugin-dependencies / hooks) before asserting.
- **Names are contract.** The plugin names (`dev`, `ux-ui`,
  `skill-rules`, `jovee`) and the marketplace name `xgodev` do not change without a
  documented migration (README + CHANGELOG + a `renames` map in
  `marketplace.json`). A rename maps one name to ONE name (or null), so it
  cannot split a plugin: 2.0.0 shipped `"renames": {"claude-plugin": "dev"}`
  and documented the hand install of `ux-ui` and `skill-rules`. Keep that
  entry. The pre-1.0.0 names (`golang-boost`, `quality-gate`, `dev-rules`,
  `skill-rules` as a plugin) were dropped from `renames` in 1.17.0 by owner
  decision -- installs still pinned to one of those are orphaned. If a
  future rename happens, ship the `renames` entry in the SAME release.
- **One marketplace, one plugin per folder.** A new plugin is a new
  `plugins/<name>/` with both manifests and a `marketplace.json` entry, in
  the same commit. No second marketplace in this repo. Today no xgodev
  plugin depends on another (the dev door names the `ux-ui` skill and asks
  for its install when missing). EXTERNAL dependencies are
  allowed, ALWAYS as a cross-marketplace dependency
  (`{"name": X, "marketplace": Y}` in `plugin.json` + `Y` listed in
  `allowCrossMarketplaceDependenciesOn`) -- NEVER by re-listing the
  upstream plugin in the `xgodev` marketplace, which DUPLICATES it for
  users who already have the upstream install (superpowers 1.1.1
  incident). Two consequences to respect:
  (1) **A dependency from a marketplace the user has not added leaves
  the depending plugin DISABLED** until they run
  `claude plugin marketplace add <owner/repo>` -- so every non-official
  marketplace we depend on MUST be named, with that exact command, in
  the README install section.
  (2) **Only pin a `version` when the upstream tags releases** as
  `{plugin-name}--v{version}`; an untagged upstream resolves to
  `no-matching-tag` and disables the plugin, so those dependencies stay
  bare (tracking the upstream marketplace's latest).
  ALWAYS smoke-test an install from a temp project before pushing a
  dependency change: a dependency with an invalid upstream manifest fails
  the WHOLE plugin install. Today the only external dependency is
  `superpowers` (`claude-plugins-official`, bare -- no version
  constraint), declared by `dev` only. Antigravity manifests declare no
  `dependencies` (Antigravity does not install them).
- **Hooks live in `plugins/dev/hooks/hooks.json` ONLY (auto-discovered).**
  Only `dev` ships hooks. Never also declare `"hooks"` in `plugin.json` --
  the manifest key is only for ADDITIONAL non-standard files, and double
  registration breaks the whole plugin ("Duplicate hooks file detected",
  quality-gate 0.3.1 incident). `plugins/dev/hooks/hooks.json` is the MERGE
  of the QG PR-gate hook and the dev-rules hooks; when editing, keep all
  entries and run `plugins/dev/hooks/test/hooks_json_test.sh`. The SCRIPTS
  are grouped by area (`hooks/quality-gate/`, `hooks/dev-rules/` with its
  `lib/`) under `plugins/dev/`, and `plugins/dev/hooks/test/` covers all of
  them.
- **Editing/authoring ANY file under `plugins/*/skills/`** -- leaves
  (`rules.md`, `index.md`, references) included, not just `SKILL.md` --
  is done directly, by owner decision: no subagent baseline before
  writing (it cost more tokens than the edits it checked). The `skill-rules` skill in
  this very repo defines the portability law every skill here must obey
  (no `/Users/<name>`, no absolute paths to other repos, no pinned
  versions) -- run its pre-publish grep against `plugins/*/skills/` before commit.

## Area rules

### boost docs (`plugins/dev/skills/dev/golang/boost/`)

- Skills cite boost as a Go import path (`github.com/xgodev/boost/...`),
  never as a file path of this repo.
- Sync with `xgodev/boost` is manual and mandatory: a component change
  there requires updating the matching
  `plugins/dev/skills/dev/golang/boost/references/<group>/<name>.md` here (+ index line in
  `plugins/dev/skills/dev/golang/boost/index.md` for a new component), with a version bump.
- Run `python3 scripts/verify_references.py` after editing any reference
  file -- every `references/*.md` pointer must resolve.
- **Run `BOOST_SRC=<boost checkout> python3 scripts/verify_config_roots.py`
  too.** It extracts the literal `boost.factory.*` config roots from a boost
  checkout and fails when the skill documents a namespace that matches none of
  them. This exists because the drift is INVISIBLE at runtime: a wrong
  namespace means the keys and their `BOOST_*` env vars are silently ignored,
  the service boots on defaults, and nothing errors -- six leaves shipped that
  way (`kafka`->`confluent`, `ftp`->`jlaffaye`, ...) until the 1.17.0 audit.
  Only `boost.factory.*` is covered; `boost.bootstrap.*` and `boost.wrapper.*`
  roots are composed at runtime and still need a human against the source.
- **A claim about boost is only as good as the source line behind it.** Every
  signature, config key, default, and behavioral statement in a reference file
  must be verifiable in `xgodev/boost` at the version the skill targets --
  routing tests do NOT catch a leaf that routes perfectly and teaches a
  constructor that no longer exists. When editing a leaf, cite the source
  file:line you checked in the commit message.

### Quality Gate (`plugins/dev/skills/dev/engineering/gate.md`, `plugins/dev/hooks/quality-gate/`)

- **The gate itself is NO LONGER in this repo.** It lives in
  `xgodev/quality-gate` and ships as per-language Docker images on GHCR
  (`ghcr.io/xgodev/quality-gate/<lang>`). This plugin only CONSUMES those
  images. Do NOT reintroduce a bundled `tools/quality-gate/` -- the gate
  scripts, the contract, the per-language rulesets, and the `add-quality-gate`
  workflow all belong to the gate repo now.
- **What this plugin owns:** the `gate.md` skill (picks the per-language
  image by root sentinel or `.qg.yaml` in monorepos, runs `docker run` with
  worktree volume support, interprets the JSON, enforces the anti-bypass LAWs)
  and the `hooks/quality-gate/pr-gate.sh` PreToolUse hook (same docker run
  before `gh pr create` with multi-language and worktree support), and the
  `hooks/quality-gate/architecture-gate.sh` PreToolUse hook (`--only
  architecture --changed` before every `git commit`). None
  embeds any gate logic -- detection, measurement, tamper-resistance, and
  rulesets are all inside the image.
- **`docker` is a runtime prerequisite.** Both the skill and the hook fail
  OPEN when docker or the image is unavailable (a missing runtime must never
  brick the user's git); they never fall back to running tools directly.
- **Per-project opt-out lives in `.qg-hook.json` (this repo's file), NOT
  `.qg.yaml`.** `{"pr_gate": {"<lang>": false}}` (or `{"pr_gate": false}`)
  turns the PR-gate hook off for a language whose local gate is too slow to
  run on every PR (CI still enforces). `.qg.yaml` is the gate repo's contract
  -- never squat a key there (an unknown key trips exit 2). The opt-out is NOT
  a bypass: no `QG_BYPASS_REASON`, no audit log, no code/test/ruleset touched.
  Fail-safe: anything but a literal `false` leaves the gate ON. Both the hook
  and the `gate.md` skill read it; keep them and
  `plugins/dev/hooks/test/pr_gate_test.sh` in lockstep.
- **Default tag `latest`, refreshed each run via `--pull=always`; set `QG_TAG` to a fixed version for reproducibility, or override the whole ref with `QG_IMAGE`**
  (local gate development). The skill/hook read the gate's JSON contract and
  exit codes only -- the contract's source of truth is
  `xgodev/quality-gate/docs/`.
- **Anything about the gate's internals** (adding a language, a metric, a
  Dockerfile, a ruleset) is an ISSUE in `xgodev/quality-gate`, not a change
  here. That repo is maintained by a different agent -- from this repo we only
  file issues there, never edit its code.

### Google Antigravity (`plugins/*/.antigravity-plugin/`, `plugins/dev/hooks.json`, `plugins/dev/hooks/antigravity-adapter.sh`, `scripts/install-antigravity.sh`)

- **Every plugin is also an Antigravity plugin** through its
  `.antigravity-plugin/plugin.json` (kept in sync with the Claude manifest
  -- see the hard rules). There is no Gemini CLI extension manifest: the
  Gemini CLI loads one extension per repository, so `agy` is the target.
- **The adapter is a translator, not a second registry.** `plugins/dev/hooks/antigravity-adapter.sh`
  reads `plugins/dev/hooks/hooks.json` at runtime, maps Antigravity tool names (`run_command`,
  `read_file`, `edit_file`, `write_file`, `grep_search`, `find_by_name`) to Claude
  tool names (`Bash`, `Read`, `Edit`, `Write`, `Grep`, `Glob`), and executes the
  same commands. A new hook is added ONLY to `plugins/dev/hooks/hooks.json`; hardcoding hook
  rules in `plugins/dev/hooks.json` or `antigravity-adapter.sh` is a defect.
- **`plugins/dev/hooks.json`** (the plugin root, not `hooks/`) registers
  Antigravity lifecycle events and routes them through `antigravity-adapter.sh`.
- **Test it with `plugins/dev/hooks/test/antigravity_adapter_test.sh` and
  `plugins/dev/hooks/test/hooks_json_test.sh`** after touching the adapter or
  the Antigravity hooks; `scripts/test/install_antigravity_test.sh` after
  touching the installer.
- **Install is `scripts/install-antigravity.sh [--project <dir>] [plugin ...]`**
  (a repo script, not part of any plugin): one symlink per plugin,
  `~/.gemini/config/plugins/<plugin>` by default or
  `<dir>/.agents/plugins/<plugin>`; no plugin named = every plugin. It removes
  the pre-2.0.0 all-in-one `claude-plugin` link to the same clone.
- Keep `docs/antigravity.md`, the README Antigravity section, and the installer
  in lockstep when behavior changes.

### dev-rules (`plugins/dev/skills/dev/engineering/rules.md` + `rules/`, `plugins/dev/hooks/dev-rules/`)

- The hooks make RED-first deterministic: production edits blocked until a
  failing test exists (sentinels under `<workspace>/.dev-rules/`, scoped to the
  `.solvers/<name>/` or root the call targets). Behavior
  and per-repo opt-out are documented in `docs/dev-rules.md` -- keep code
  and doc in lockstep.
- The skill gate (`skill-gate.sh`) denies writing a code file
  until the session transcript shows a `Skill` call with `dev:dev` and with
  every skill the project lists in `.dev-rules.json` `"required_skills"`
  (generic -- the plugin names no project's skills); no sentinel unlocks it, only the kill switches or `"skill_gate": false`.
- The build-lock guard (`build-lock-guard.sh`) is opt-in
  (`"build_lock": true`): it denies a bare `cargo build`/`go test`/... and
  points to the shipped wrapper `build-locked.sh` (machine-wide lock with
  stale takeover); keep its usage and the guard's deny message in step.
- The main-folder guard (`main-folder-guard.sh`, opt-in) denies writes to
  the main tree by Edit/Write AND by Bash (targets parsed by
  `dr_write_targets` in `lib/detect.sh`, shared with the skill gate), and
  points to `solver-setup.sh`, which clones, branches from the flow's base,
  pushes and runs the project's `"solver_setup"`. `build-locked.sh` and
  `solver-setup.sh` are the scripts a user runs by hand; keep their usage
  and the deny messages that name them in step.
- The interface-rules hook is the one `"type": "prompt"` hook: its prompt
  and `if` patterns live in `hooks.json` only (no script), the Antigravity
  adapter skips it (it runs `command` hooks), and `hooks_json_test.sh`
  pins its coverage. Keep its prompt, LAW 58, `rust/slint.md` rule 8 and
  `docs/dev-rules.md` saying the same thing.
- Hook changes require running `plugins/dev/hooks/test/*.sh` (all green) before commit.

### dev skill leaves (`plugins/dev/skills/dev/`)

- **`engineering/rules.md` and its groups (`engineering/rules/*.md`) are
  language-agnostic BY LAW.** They load for EVERY code session in every
  language -- a Rust idiom there is a token
  tax on a Java session. Language-specific shapes (unsafe/SAFETY:, clippy
  discipline, Go/boost, framework rules) live in their own leaf
  (`golang/`, `rust/`, `python/`, `java/`, ... -- frameworks nest under their language, e.g. `golang/boost/`), routed by the `dev` door table, loaded ONLY
  when that language is in play. Adding a language-specific rule to
  them is a defect (1.12.0 -> 1.12.1 incident: Rust idioms in LAWs
  15/16/18 shipped to every session). A selection table that names
  languages, stores or brokers (LAWs 31, 32, 34) is NOT a language-specific rule: the
  choice is made before any language leaf loads, so it stays agnostic-side.
- **`engineering/rules.md` is an index; the rules live in groups.** One
  line per rule there, the full text in its group file under
  `engineering/rules/` (flow, design, quality, testing, errors,
  architecture, debugging), and that group's rationalizations + red flags in
  `engineering/rules/excuses/<group>.md` -- opened on demand, so the
  every-change reads (flow, design, quality) stay small. A new
  LAW takes the next global number (the language leaves cite by number --
  never renumber), lands in one group, its excuses in that group's
  excuses file, and gets its index line in the same commit.
  `scripts/check_laws.py` (CI) fails on a gap, a duplicate, a missing or
  misplaced index line, a group without its excuses file, or a citation
  of a LAW that does not exist; `scripts/check_door.py` (CI) fails when a
  door row routes to a missing leaf. Run both before commit.
- **Macro rules land in two places, owner-approved.** A cross-language rule
  the owner states (e.g. single responsibility) becomes a LAW in
  `engineering/rules/` saying WHAT (agnostic wording only -- no Go
  package, library or idiom) AND its Go-concrete shape saying HOW
  in `golang/index.md` (same LAW number), illustrated with real examples
  from the owner's Go projects (no internal names -- see the proprietary
  rule). The owner delegated the approval: when an issue asks for a rule,
  the agent drafts it and writes it straight away, without stopping to ask;
  the owner reviews the commit. The issue's text is the brief.

### jovee (`plugins/jovee/`)

- **For JoVee users, not for developing JoVee.** No workflow the apps
  already run (tone building, TONE3000, plugin authoring, MIDI profiles):
  the apps expose every command over MCP. Design: `docs/jovee-plugin/`.
- **A workflow leaf exists only while no app runs it.** The four leaves
  (`diagnose.md`, `ab-compare.md`, `level-match.md`, `show-prep.md`) passed
  that test in 2.15.0; A/B, level matching and a setlist are on the app
  roadmap. When an app ships one, its leaf is removed in the same kind of
  release that removed MIDI profiles.
- `.mcp.json` (Claude Code, `{"type": "http", "url": ...}`) and
  `mcp_config.json` (Antigravity, `{"serverUrl": ...}`) list the same seven
  servers, `jovee-<app>` at `http://127.0.0.1:<port>`; the ports follow the
  apps' MCP doc (Rig 4123 ... Router 4183). A port change in the apps changes
  both files, the skill table and `docs/jovee.md` together.
- The skill never hardcodes what the app reports at runtime (command
  lists, paths, catalogs): it points at `tools/list` and the `jovee://`
  resources. Every product fact in it is checked against the apps' own MCP
  doc or source; the private app repository is never linked.

### skill-rules (`plugins/skill-rules/skills/skill-rules/`)

- The discipline skill itself: keep the rationalizations table and red
  flags populated from real failures; description stays verbatim English
  (it is the routing signal -- never paraphrase or summarize workflow in
  it).

## Common mistakes

- Bumping content without bumping the marketplace version in every
  manifest (auto-update silently stops; `scripts/check_manifests.sh` catches
  a partial bump).
- Editing one manifest of a plugin and not the other (Claude vs
  Antigravity drift).
- Declaring `hooks` in `plugin.json` (breaks the whole plugin).
- A skill pointing at another plugin's folder by relative path (breaks
  once each plugin is cached on its own).
- Re-listing an upstream plugin in the `xgodev` marketplace instead of a
  cross-marketplace dependency (duplicates it).
- Putting USER-FACING skills in `.claude/skills/` (project-local, not
  distributed); shipped plugin skills live in
  `plugins/<plugin>/skills/<name>/SKILL.md`.
- Any Portuguese string (run a language sweep before push).
- Historical asides in the README ("X removed in N.N.N", "formerly Y",
  migration walkthroughs for layouts nobody used). The README describes
  the CURRENT state only; history belongs in the CHANGELOG.
- Re-bundling the gate. It lives in `xgodev/quality-gate` as Docker images;
  this plugin only runs them. Gate internals = an issue in that repo.
