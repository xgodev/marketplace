# jovee

The `jovee` plugin is for people who play through the JoVee guitar apps
(Rig, Studio, Jam, Live, Tone, Lut, Router) and want their agent to drive the
running app. Every JoVee app already exposes all of its commands, plus
read-only `jovee://` resources, over its own MCP server; the plugin connects
to those servers and adds one skill for using them without damaging the
live rig. It repeats no workflow the apps already run: tone building, Tone
Doctor, the TONE3000 browser, the plugin store and MIDI Learn are all in the
apps and reachable over MCP. The skill's four workflows (below) are the
ones no app runs today.

## Install

`jovee@xgodev` -- see the [repo README](../README.md) for install and
update. In Antigravity, `scripts/install-antigravity.sh jovee`.

## What it provides

- **Seven MCP servers**, one per app, at `http://127.0.0.1:<port>`
  (Streamable HTTP):

  | Server | App | Port |
  |---|---|---|
  | `jovee-rig` | Rig | 4123 |
  | `jovee-studio` | Studio | 4133 |
  | `jovee-jam` | Jam | 4143 |
  | `jovee-live` | Live | 4153 |
  | `jovee-tone` | Tone | 4163 |
  | `jovee-lut` | Lut | 4173 |
  | `jovee-router` | Router | 4183 |

  Claude Code reads them from `plugins/jovee/.mcp.json`, Antigravity from
  `plugins/jovee/mcp_config.json`.
- **The `jovee` skill**: which app owns which request (a command sent to
  another app's server is refused), what to do when a server fails to
  connect, and five steps around every write -- read the value, say what
  changes, write, re-read, restore what was temporary -- plus what to do
  when a write returns an error (re-read before any retry; after "session
  expired", diff against the snapshot). The Router answers no read yet,
  so a Router write always waits for the user's go-ahead.
- **Four workflows**, each a leaf of the skill loaded only when the
  request is one of them. Each measures with the app's own resources and
  changes nothing until the user agrees:

  | Leaf | For |
  |---|---|
  | `diagnose.md` | no sound or wrong level, walked stage by stage (rig running, mute, signal in, through the chain, out of JoVee, heard); crackle from the route counters that grow; latency by its largest stage; noise and hum |
  | `ab-compare.md` | two presets compared at matched level: rendered offline over the same take (`render_chain`), or switched live on one DI loop |
  | `level-match.md` | presets and scenes brought to the same volume from the DI-loop peak, confirmed by ear, written with `set_chain_volume` and saved |
  | `show-prep.md` | a read-only checklist before a show: songs ready, presets there, levels, route counters, latency, footswitch, leftovers, saved |

  The level the apps report live is peak, not loudness: level matching
  says so and asks the ear to confirm.

## Before it works

Each app answers only while it is open and its MCP server is on. The
switch is in the app: Settings -> System / Integrations -> MCP server. It
is off by default, one switch shared by every JoVee app, and it takes
effect on the next launch. A server whose app is closed shows
`Failed to connect` in Claude Code's `/mcp`; once the app is open,
reconnect it there (or `/mcp reconnect all`).

The servers are loopback only. An app started on another address or port
(`--mcp=ADDR:PORT`), or running on another machine, needs its own server
entry in the agent's MCP config.
