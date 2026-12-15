# Contributing to the xgodev marketplace

This repo is the `xgodev` plugin marketplace: independent plugins under
`plugins/` (`dev`, `ux-ui`, `skill-rules`, `jovee`), each for Claude Code and Google
Antigravity. It does NOT contain the quality gate -- that lives in
[`xgodev/quality-gate`](https://github.com/xgodev/quality-gate) and ships as
Docker images the `dev` plugin consumes. Marketplace rules:
[`docs/marketplace/README.md`](docs/marketplace/README.md).

## Principles

1. **Docs update in the same change.** Any change to a skill, hook, or
   structure updates every doc it affects (`README.md`, `CHANGELOG.md`,
   `CLAUDE.md`, `docs/**`) in the same commit. A doc that lies is a defect.
2. **One version for the whole marketplace.** Any content change bumps every
   plugin's two manifests (`plugins/<name>/.claude-plugin/plugin.json` and
   `.antigravity-plugin/plugin.json`), the README `- Version:` line, and a
   `CHANGELOG.md` entry, together. `scripts/check_manifests.sh` enforces it.
3. **English only, everywhere.** Docs, manifests, skills, comments, runtime
   output. ASCII identifiers; `--` not em-dash.
4. **Skills are gated on `writing-skills`.** Editing ANY file under `plugins/*/skills/`
   follows the writing-skills workflow (subagent baseline before writing) and
   obeys the `skill-rules` portability law (no absolute paths, no pinned
   versions). A skill never points at another plugin's folder: it names the
   skill (`the ux-ui skill`), since each plugin is cached on its own.
5. **Hook changes run `plugins/dev/hooks/test/*.sh`** (all green) before commit.

## The quality gate lives elsewhere

Anything about the gate's behavior -- a new language, a metric, a Dockerfile,
a ruleset, the contract -- is work in `xgodev/quality-gate`. **Open an issue
there.** That repo is maintained separately; from here we only file issues and
consume its published images. What lives HERE is only how the plugin *runs*
the gate: `plugins/dev/skills/dev/engineering/gate.md` and
`plugins/dev/hooks/quality-gate/pr-gate.sh` and `architecture-gate.sh`
(both `docker run` the pinned image). See [`docs/quality-gate.md`](docs/quality-gate.md).

## Repo structure

```
marketplace/
|-- .claude-plugin/       marketplace.json (one entry per plugin)
|-- plugins/
|   |-- dev/              .claude-plugin/ + .antigravity-plugin/, assets/, hooks.json (Antigravity bridge),
|   |                     hooks/ (hooks.json canonical, antigravity-adapter.sh, quality-gate/, dev-rules/, test/),
|   |                     skills/dev/
|   |-- ux-ui/            manifests + skills/ux-ui/
|   |-- skill-rules/      manifests + skills/skill-rules/
|   `-- jovee/            manifests, .mcp.json + mcp_config.json (JoVee app servers), skills/jovee/
|-- scripts/            check_manifests.sh, install-antigravity.sh, verify_*, test/
|-- tools/token-hygiene/  installation audit (repo tool, not a plugin)
|-- docs/               marketplace/ + per-area docs (quality-gate.md, hooks.md, dev-rules.md, antigravity.md, ...)
|-- README.md  CHANGELOG.md  CLAUDE.md
```

## Tests

```bash
scripts/check_manifests.sh                       # manifest + version rules
scripts/test/*.sh                                # manifest check, Antigravity installer
plugins/dev/hooks/test/*.sh                      # hook behavior (run all before committing a hook change)
tools/token-hygiene/test/hygiene_test.sh
python3 scripts/verify_references.py             # boost skill pointers
```
