# `jovee` plugin -- design

Status: approved 2026-11-30, shipped in 2.3.0. Workflows and the Router
server added 2026-12-04, shipped in 2.15.0 (see "Workflows" below).

## Intent

People who use JoVee (the guitar apps: Rig, Studio, Jam, Live, Tone, Lut,
Router) drive the running app from Claude Code. Every JoVee app already
exposes every one of its commands, plus read-only resources, over its own
MCP server. The plugin therefore repeats no workflow an app already runs:
it connects Claude to those servers and teaches how to use them without
damaging the player's live rig, plus the few workflows no app runs (see
"Workflows").

## Goals

- Installing `jovee@xgodev` registers the seven apps' MCP servers; nothing
  else to configure in Claude Code.
- One skill, `jovee`, that teaches:
  - turning the MCP server on in the app (Settings -> Integrations -> MCP
    server; off by default; takes effect on the next launch), and that the
    app must be open for its server to answer;
  - which app answers on which server, and that each app only accepts its
    own commands (a command of another app is refused);
  - reads are free, writes land on the instrument: diagnose with
    resources first; before a write, say what changes and why; snapshot
    the prior value and restore it; after an error on a write, re-read
    before retrying (the write may have landed); "restored" only after a
    re-read that matches the snapshot.

## Non-goals

- No tone building, TONE3000 fetching, plugin authoring or MIDI profile
  authoring skill. The apps already do each of these, and the MCP exposes
  them (JoVee Tone, Tone Doctor, the TONE3000 browser, the plugin store,
  MIDI Learn + `SaveMidiMapping` / `SaveMidiPreset`). A skill would repeat
  the app and drift from it.
- Nothing for developing JoVee itself.

## Anti-goals

- A skill that hardcodes what the app reports at runtime (command lists,
  paths, catalogs). The skill points at the resource that holds it
  (`tools/list`, `jovee://paths`, `jovee://settings`, ...).

## Constraints

- Transport: Streamable HTTP. `plugins/jovee/.mcp.json` declares each
  server as `{"type": "http", "url": "http://127.0.0.1:<port>"}`
  (Claude Code plugins reference: `.mcp.json` at the plugin root loads
  first; a `url` entry needs `type`). The apps bind `0.0.0.0`, so loopback
  reaches them.
- Ports: Rig 4123, Studio 4133, Jam 4143, Live 4153, Tone 4163, Lut 4173,
  Router 4183.
- A closed app: Claude Code retries the first connection three times,
  then marks that server `Failed to connect` in `/mcp`; reconnect from
  `/mcp` once the app is open. The skill says so.
- Repo rules: two manifests (`.claude-plugin/` and `.antigravity-plugin/`),
  a `marketplace.json` entry, a minor bump of every manifest (new plugin:
  2.2.0 -> 2.3.0), README + CHANGELOG + CLAUDE.md in the same commit.
  CLAUDE.md's "the plugin knows no consumer project" gets a carve-out:
  `jovee` is the product's own plugin, so it names JoVee.
- Antigravity: a plugin adds MCP servers in `<plugin-root>/mcp_config.json`
  (`{"mcpServers": {"<name>": {"serverUrl": "<url>"}}}`; remote servers
  must be Streamable HTTP -- antigravity.google/docs/mcp). So
  `plugins/jovee/mcp_config.json` carries the same seven servers.
- The MCP endpoint is the server root (the app mounts the service as the
  router's fallback); an `initialize` POST to `http://127.0.0.1:4123/`
  answers with server info.

## Approaches

1. Skill only: the user adds the MCP servers by hand. One more install
   step for every user.
2. Skill + bundled MCP connection. Install and it works. **Picked.**
3. Option 2 plus the workflows of an earlier, archived plugin
   (tone-builder, tone3000-fetch, plugin-author, midi-profile-builder).
   Dropped: the apps do all of it over MCP. The owner first kept only
   MIDI profiles, then dropped them once MIDI Learn and MIDI presets were
   confirmed in the app.

## Workflows (2.15.0)

The criterion stays the same: a skill only for what no app does. Four
requests pass it today, each a leaf of the `jovee` skill (`diagnose.md`,
`ab-compare.md`, `level-match.md`, `show-prep.md`), loaded only when the
request is one of them, so the always-on cost is the description alone:

- **Diagnosis of no sound, wrong level, noise, crackle and latency.** The
  apps measure (`jovee://routes`, `meters`, `latency`, `quality`) but no
  app walks the stages; Tone Doctor covers fizz, mud, boom and clipping
  only, and the `diagnose_chain` prompt reads configuration, not
  measurements.
- **A/B of two presets** and **level matching**: not in the apps (both are
  on the app roadmap).
- **Show prep**: no setlist or pre-show check in the apps (a setlist is on
  the app roadmap).

When an app ships one of these, its leaf goes, as MIDI profiles went.

Facts the leaves rely on, checked in the apps' MCP doc and source: the
offline render does not apply the preset `volume`; `set_chain_volume`
writes the active preset's active scene volume (percent, 100 = unity); the
only live level is peak (`jovee://di`, `jovee://meters`); `apply_rig_nav`
selects with n >= 0 and adds (-1) or removes (-2) with a negative n.

The Router (port 4183) joined the servers in the same release. It answers
no read yet, so the skill makes every Router write wait for the user's
go-ahead.

## Left to the builder

- The skill's wording and its baseline/evals (writing-skills workflow).
- Builder's call, unless the owner objects: loopback only, no
  `user_config` for an app running on another machine.
