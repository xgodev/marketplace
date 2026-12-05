# Google Antigravity Integration

Every plugin of the `xgodev` marketplace is also a Google Antigravity plugin
(both the Antigravity CLI `agy` and the Antigravity IDE). Each
`plugins/<name>/` carries an `.antigravity-plugin/plugin.json` beside its
`.claude-plugin/plugin.json` (same name, version and description, checked by
`scripts/check_manifests.sh`), so one clone is the source for both harnesses:

- **Skills** (`dev`, `ux-ui`, `skill-rules`, `jovee`) are loaded directly by Antigravity
  with native progressive disclosure.
- **Hooks** -- only `dev` ships them. `plugins/dev/hooks.json` routes
  lifecycle events through `plugins/dev/hooks/antigravity-adapter.sh`, which
  dynamically executes the canonical definitions in
  `plugins/dev/hooks/hooks.json`.
- **Project discipline state** (`.dev-rules/`, `.dev-rules.json`, `.qg.yaml`,
  `.qg-hook.json`) is 100% shared between Claude Code and Antigravity:
  sentinels unlocked in one harness are recognized in the other, and commits in
  either re-arm the guards.
- **MCP servers** -- only `jovee` ships them, in
  `plugins/jovee/mcp_config.json` (the plugin-root file Antigravity reads;
  `{"serverUrl": ...}`, Streamable HTTP), the same seven servers as its
  Claude Code `.mcp.json`.
- **Dependencies** are a Claude Code feature: Antigravity manifests declare
  none, so `superpowers` is not pulled in there.

---

## Installation

`scripts/install-antigravity.sh` links each plugin folder of the clone on its
own. With no plugin named it links every plugin; name plugins to pick a
subset. Any `git pull` in the clone updates the plugins live for both Claude
Code and Antigravity.

### Global (All Projects)

```bash
./scripts/install-antigravity.sh              # dev, jovee, skill-rules, ux-ui
./scripts/install-antigravity.sh dev ux-ui    # only these
```

This creates one symlink per plugin:
`~/.gemini/config/plugins/<plugin> -> /path/to/marketplace/plugins/<plugin>`

Restart Antigravity or the `agy` CLI to discover the plugins.

### Project-Specific

```bash
./scripts/install-antigravity.sh --project /path/to/project dev
```

This installs into `<project>/.agents/plugins/<plugin>` without touching
global configuration.

### Upgrading from the all-in-one link

An install made before the split has a single
`<plugins-dir>/claude-plugin` link to the repository root. Running the
installer removes that link (only when it points to this clone) and links the
plugins one by one.

### Uninstall

```bash
./scripts/install-antigravity.sh --uninstall            # every plugin link it owns
./scripts/install-antigravity.sh --uninstall dev        # one plugin
./scripts/install-antigravity.sh --uninstall --project /path/to/project
```

It removes only symlinks pointing to this clone; anything else is left intact
(and installing over it needs `--force`).

---

## Architecture & Event Mapping

`plugins/dev/hooks.json` registers Antigravity lifecycle events and delegates
to `hooks/antigravity-adapter.sh` (paths below are relative to `plugins/dev/`):

```text
Antigravity Runtime (protojson stdin)
       │
       ▼
   hooks.json (plugin root)
       │
       ▼
hooks/antigravity-adapter.sh
  ├── Reads canonical hooks/hooks.json
  ├── Translates tool names and arguments
  ├── Runs canonical hook scripts in hooks/dev-rules/ and hooks/quality-gate/
  └── Formats stdout to Antigravity decision / injection contracts
```

### Event Contracts

| Antigravity Event | Canonical Claude Hook | Translation & Behavior |
| :--- | :--- | :--- |
| **`PreToolUse`** | `PreToolUse` (`Bash`, `Read`, `Edit`, `Write`, `Grep`, `Glob`) | Maps `toolCall.name` and arguments to Claude tools. If any guard denies, outputs `{"decision":"deny","reason":"..."}`. Otherwise outputs `{"decision":"allow"}`. |
| **`PostToolUse`** | `PostToolUse` (`Bash`) | Maps `run_command` exit status. Runs `clear-after-commit.sh`, `issue-comment-reminder.sh`, and `push-after-commit-reminder.sh`. Returns `{}` and buffers notices in `.dev-rules/.agy-pending-notices`. |
| **`PostInvocation`** | N/A (deferred queue) | Runs immediately after tool execution. Drains buffered notices and injects them as `ephemeralMessage`. |
| **`SessionStart`** | `SessionStart` | Injects LAW 42 (unrelated work) into git repo sessions via `systemMessage`. |
| **`PreInvocation`** | `UserPromptSubmit` | Injects LAW 13 (spec-driven flow / mode announcement) via `ephemeralMessage` when no cycle mode is selected. |

### Tool Mappings

| Antigravity Tool (`toolCall.name`) | Claude Code Tool (`tool_name`) | Arguments Mapped |
| :--- | :--- | :--- |
| `run_command` | `Bash` | `.toolCall.args.CommandLine` -> `command` |
| `read_file` / `view_file` | `Read` | `.toolCall.args.Path` -> `file_path` |
| `write_file` | `Write` | `.toolCall.args.Path` -> `file_path`, `.toolCall.args.Content` -> `content` |
| `edit_file` / `replace_file_content` | `Edit` | `.toolCall.args.Path` -> `file_path`, `.Target` -> `old_string`, `.Replacement` -> `new_string` |
| `multi_replace_file_content` | `Edit` | `.TargetFile` -> `file_path`, joined chunks -> `old_string` / `new_string` |
| `grep_search` | `Grep` | `.SearchPath` -> `path`, `.Pattern` -> `glob` |
| `find_by_name` | `Glob` | `.SearchDirectory` -> `path`, `.Pattern` -> `glob` |

---

## Validation

Verify a plugin's integrity anytime using the Antigravity CLI validator:

```bash
agy plugin validate plugins/dev
```
