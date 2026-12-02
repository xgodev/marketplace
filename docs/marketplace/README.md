# The xgodev marketplace

This repository (`xgodev/marketplace`) is the **`xgodev` marketplace**: one
git repository hosting several independent plugins, each installable on its
own in Claude Code (`<plugin>@xgodev`) and in Google Antigravity (`agy` CLI
and IDE).

## Why

One all-in-one plugin forced every user to load every skill and hook: a
design-only user paid for the Go/boost docs and the RED-first hooks. Splitting
lets each user install only what they use, while one repository, one version
and one CI keep the plugins consistent.

## Layout

```text
.claude-plugin/marketplace.json     the marketplace: one entry per plugin, source ./plugins/<name>
plugins/
  dev/                              engineering discipline, quality gate, Go/boost, Rust, Python, Java, git flows
    .claude-plugin/plugin.json      Claude Code manifest (depends on superpowers)
    .antigravity-plugin/plugin.json Antigravity manifest
    hooks/hooks.json                Claude Code hooks (dev-rules + PR gate)
    hooks.json                      Antigravity hooks, routed through hooks/antigravity-adapter.sh
    skills/dev/
  ux-ui/                            UI/UX design skill (searchable catalog + methodology)
    .claude-plugin/plugin.json
    .antigravity-plugin/plugin.json
    skills/ux-ui/
  skill-rules/                      skill-authoring portability discipline
    .claude-plugin/plugin.json
    .antigravity-plugin/plugin.json
    skills/skill-rules/
  jovee/                            the JoVee apps' MCP servers + the jovee skill
    .claude-plugin/plugin.json
    .antigravity-plugin/plugin.json
    .mcp.json                       Claude Code: six http servers, one per app
    mcp_config.json                 Antigravity: the same six
    skills/jovee/
scripts/                            repo tooling: manifest check, Antigravity installer, boost verifiers
tools/token-hygiene/                standalone audit tool for a Claude Code install (not a plugin)
docs/                               per-area docs
```

## Rules

- **Two manifests per plugin, kept in sync.** Every `plugins/<name>/` holds
  `.claude-plugin/plugin.json` and `.antigravity-plugin/plugin.json` with the
  same `name`, `version` and `description`; `name` equals the folder name.
  `scripts/check_manifests.sh` fails on any drift and on a plugin missing
  from `marketplace.json`.
- **One version for the whole marketplace.** Every manifest, the README
  `- Version:` line and the CHANGELOG move together; any content change bumps
  it, or auto-update does not pick it up.
- **A plugin never reaches into another plugin's folder.** Each plugin is
  copied to its own cache directory on install, so a relative path to a
  sibling plugin breaks. Cross-plugin pointers name the skill
  (`the ux-ui skill`), never a path.
- **Hooks belong to the plugin that needs them.** Only `dev` ships hooks;
  `hooks/hooks.json` is auto-discovered by Claude Code and never declared in
  `plugin.json`.
- **MCP servers belong to the plugin that needs them.** Only `jovee` ships
  them, and only the JoVee apps' own (no third-party server): `.mcp.json`
  for Claude Code and `mcp_config.json` for Antigravity, same servers.
- **Dependencies are declared per plugin.** `dev` depends on `superpowers`
  (`claude-plugins-official`); Antigravity manifests declare none, since
  Antigravity does not install them.

## Antigravity

Antigravity installs a plugin from a folder, so a clone of this repository is
the source. `scripts/install-antigravity.sh [plugin ...]` links each chosen
plugin folder into `~/.gemini/config/plugins/<plugin>` (or, with
`--project <dir>`, into `<dir>/.agents/plugins/<plugin>`); with no plugin
named it links all of them. Skills load as-is; the `dev` hooks run through
`hooks/antigravity-adapter.sh`, which replays the canonical
`hooks/hooks.json`.

## Migration from `claude-plugin`

- `marketplace.json` maps `"renames": {"claude-plugin": "dev"}`: once the
  marketplace updates, Claude Code rewrites `claude-plugin@xgodev` to
  `dev@xgodev` in user, project and local settings (managed settings are
  not rewritten). A git-added marketplace then reports `Plugin "dev" not
  cached` until `claude plugin install dev@xgodev` runs once.
- A rename maps one name to one name, so `ux-ui` and `skill-rules` are
  installed by hand: `claude plugin install ux-ui@xgodev`,
  `claude plugin install skill-rules@xgodev`.
- A plugin that declares a dependency on `claude-plugin@xgodev` switches it to
  `dev@xgodev` (plus `ux-ui` / `skill-rules` if it uses them).
- The GitHub repository moved from `xgodev/claude-plugin` to
  `xgodev/marketplace`; the marketplace name stays `xgodev`.
- Skills are now namespaced by their own plugin: `dev:dev`, `ux-ui:ux-ui`,
  `skill-rules:skill-rules`.
