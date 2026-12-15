---
name: dev
description: "Use when writing, editing or refactoring code in any language, before writing: Go and github.com/xgodev/boost; Rust (unsafe, clippy, test shapes); Slint (.slint accessibility, view refresh); Python (uv, typing, pytest); Java (Maven/Gradle, Spring Boot); UI/UX design while coding; git branches, merges, releases, version tags, which git flow; whether a new feature or idea is worth building (\"let's build X\", \"a customer asked for Y\"); quality before a PR -- \"run quality gate\", \"run QG\", \"check quality\", \"validate before PR\", \"qa before push\"."
license: MIT
metadata:
  author: jpfaria
---

The dev door. Read the row that matches, then the leaf it points to.
Paths are relative to this directory (`skills/dev/`).

| Context | Leaf |
|---|---|
| Writing, editing, or refactoring ANY code -- discipline, RED-first TDD, ownership, docs-synced commits | `engineering/rules.md` (an index; it says which `engineering/rules/` groups to open) |
| Deciding WHETHER to build a new feature or idea, before designing it -- the need rests on an opinion or a single request ("let's build X", "a customer asked for Y") | `engineering/assess.md` (before brainstorming) |
| Quality gate before a PR ("run QG", "check quality", "validate before PR") | `engineering/gate.md` |
| Git -- which branch to cut from or merge into, branch names, merge vs rebase vs squash, releases, betas, hotfixes, version tags, milestones, closing an issue; choosing a git flow for a project | `engineering/git.md` (routes on to `engineering/git/<flow>.md`) |
| Go code -- language discipline (architecture layout, errors, tests, //nolint, concurrency) AND github.com/xgodev/boost work | `golang/index.md` (the Go leaf; routes on to `golang/boost/` for the framework) |
| Rust code -- unsafe/SAFETY:, Send/Sync impls, clippy suppression, Rust test shapes, crate layout for fast incremental builds (codegen crates, sccache, one build path for every clone, build slots, build-script mtime trap, affected-package tests), crate coupling (no glob imports or facades, no unused deps, no app depending on another app) | `rust/rules.md` |
| Slint UI -- `.slint` files, accessibility of custom controls (role, label, checked, selected), what macOS reports per role, e2e tests through the accessibility tree (scrolling, clearing fields, click order), popups holding a slider, views that must refresh after a change, what stays in the `.slint` vs what goes to a command/query | `rust/slint.md` (with `rust/rules.md`) |
| Python code -- pyproject/uv toolchain, typing, noqa/type: ignore suppression, pytest shapes | `python/rules.md` |
| Java code -- Maven/Gradle layout, Spring Boot | `java/rules.md` |
| UI/UX design -- palettes, styles, typography, charts, per-framework patterns, heuristics, a11y, design systems | not a dev leaf: invoke the `ux-ui` skill (plugin `ux-ui@xgodev`, owns the design catalog + references). Not installed -> tell the user to run `/plugin install ux-ui@xgodev`; never improvise design guidance |
