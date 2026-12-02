# `jovee` plugin -- design

Status: approved 2026-11-30, shipped in 2.3.0.

## Intent

People who use JoVee (the guitar apps: Rig, Studio, Jam, Live, Tone, Lut)
drive the running app from Claude Code. Every JoVee app already exposes
every one of its commands, plus read-only resources, over its own MCP
server. The plugin therefore adds no workflow of its own: it connects
Claude to those servers and teaches how to use them without damaging the
player's live rig.

## Goals

- Installing `jovee@xgodev` registers the six apps' MCP servers; nothing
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
- Ports: Rig 4123, Studio 4133, Jam 4143, Live 4153, Tone 4163, Lut 4173.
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
  `plugins/jovee/mcp_config.json` carries the same six servers.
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

## Left to the builder

- The skill's wording and its baseline/evals (writing-skills workflow).
- Builder's call, unless the owner objects: loopback only, no
  `user_config` for an app running on another machine.
