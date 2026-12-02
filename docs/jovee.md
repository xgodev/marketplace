# jovee

The `jovee` plugin is for people who play through the JoVee guitar apps
(Rig, Studio, Jam, Live, Tone, Lut) and want their agent to drive the
running app. Every JoVee app already exposes all of its commands, plus
read-only `jovee://` resources, over its own MCP server; the plugin connects
to those servers and adds one skill for using them without damaging the
live rig. It adds no workflow of its own: tone building, Tone Doctor, the
TONE3000 browser, the plugin store and MIDI Learn are all in the apps and
reachable over MCP.

## Install

`jovee@xgodev` -- see the [repo README](../README.md) for install and
update. In Antigravity, `scripts/install-antigravity.sh jovee`.

## What it provides

- **Six MCP servers**, one per app, at `http://127.0.0.1:<port>`
  (Streamable HTTP):

  | Server | App | Port |
  |---|---|---|
  | `jovee-rig` | Rig | 4123 |
  | `jovee-studio` | Studio | 4133 |
  | `jovee-jam` | Jam | 4143 |
  | `jovee-live` | Live | 4153 |
  | `jovee-tone` | Tone | 4163 |
  | `jovee-lut` | Lut | 4173 |

  Claude Code reads them from `plugins/jovee/.mcp.json`, Antigravity from
  `plugins/jovee/mcp_config.json`.
- **The `jovee` skill**: which app owns which request (a command sent to
  another app's server is refused), what to do when a server fails to
  connect, and five steps around every write -- read the value, say what
  changes, write, re-read, restore what was temporary -- plus what to do
  when a write returns an error (re-read before any retry; after "session
  expired", diff against the snapshot).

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
