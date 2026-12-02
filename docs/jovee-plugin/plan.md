# `jovee` plugin -- implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** ship `jovee@xgodev`: the six JoVee apps' MCP servers registered on install, plus one `jovee` skill for safe use.

**Architecture:** a new `plugins/jovee/` with both manifests, a Claude `.mcp.json`, an Antigravity `mcp_config.json` and `skills/jovee/SKILL.md`; marketplace entry and a minor bump of the whole marketplace.

**Tech Stack:** Claude Code plugin manifests, Antigravity plugin manifests, MCP over Streamable HTTP.

**Spec:** `docs/jovee-plugin/README.md`

## Global Constraints

- English only, ASCII identifiers, `--` not em-dash.
- Version 2.2.0 -> 2.3.0 in every plugin's two manifests, README `- Version:` line, CHANGELOG entry, same commit.
- Servers: `jovee-rig` 4123, `jovee-studio` 4133, `jovee-jam` 4143, `jovee-live` 4153, `jovee-tone` 4163, `jovee-lut` 4173; URL `http://127.0.0.1:<port>`.
- Claude form: `{"type": "http", "url": ...}`; Antigravity form: `{"serverUrl": ...}`.
- Skill authoring follows the writing-skills workflow (baseline BEFORE writing) and passes the skill-rules portability grep.
- No private repo URL in anything shipped.

## Review Focus

- App closed: the skill tells the user to open the app and reconnect from `/mcp`, not to debug the plugin.
- MCP switch off in the app (default): the skill names Settings -> Integrations -> MCP server and that it applies on the next launch.
- A command sent to the wrong app is refused: the skill maps each kind of request to its server.
- A write that returned an error may have landed: re-read before retrying.
- A user asking to "just change it": announce what changes, snapshot, write, re-read.

---

### Task 1: Baseline without the skill (RED)

- [ ] Run a fresh subagent on four scenarios (dark tone fix, write error "session expired", server `Failed to connect`, a song-transport request) with only a description of the JoVee MCP tool surface, no skill.
- [ ] Record verbatim what it does wrong (writes without snapshot, blind retry, wrong server, no enable path) in the scratchpad.

### Task 2: The plugin

**Files:**
- Create: `plugins/jovee/.claude-plugin/plugin.json`, `plugins/jovee/.antigravity-plugin/plugin.json`, `plugins/jovee/.mcp.json`, `plugins/jovee/mcp_config.json`, `plugins/jovee/skills/jovee/SKILL.md`
- Modify: `.claude-plugin/marketplace.json` (entry + metadata description), every other plugin manifest (version)

- [ ] Write the manifests (same `name`, `version` 2.3.0, `description` in both) and the two MCP files.
- [ ] Write the skill addressing exactly the baseline failures.
- [ ] Run: `scripts/check_manifests.sh` -> passes; `claude plugin validate plugins/jovee` -> no errors.

### Task 3: Skill retest (GREEN)

- [ ] Same four scenarios, fresh subagent, skill provided. Every baseline failure gone; close any new loophole and rerun.

### Task 4: Docs and release

**Files:** `README.md`, `CHANGELOG.md`, `CLAUDE.md` (plugin list; carve-outs: `jovee` names JoVee and ships the apps' own MCP servers), `docs/marketplace/README.md`, `docs/antigravity.md`, `CONTRIBUTING.md` if it lists plugins, `docs/jovee-plugin/README.md` (status: shipped 2.3.0), new `docs/jovee.md`.

- [ ] Update each; language sweep (no Portuguese) and skill-rules grep over `plugins/*/skills/`.
- [ ] `scripts/test/install_antigravity_test.sh` passes (the installer links every `plugins/*/`).
- [ ] Commit, fetch, push.
