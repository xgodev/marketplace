# Rust -- language-specific discipline shapes

Rust-concrete forms of the language-agnostic LAWs in
`../engineering/rules.md` (read that first; the numbers below refer to it).
This leaf exists because rules.md is language-agnostic BY LAW -- the Rust
idioms live here, not there.

Slint UI (`.slint` files and the Rust that feeds them): also read
`slint.md` -- accessibility of custom controls, what macOS reports for
each role, and keeping views in sync with the data they show.

## unsafe (LAW 16 -- every safety escape carries its written invariant)

- Every `unsafe { ... }` block and `unsafe fn` carries a `// SAFETY:`
  comment stating the invariant that makes it sound -- what must hold, and
  why it holds HERE. Without it the proof obligation the compiler handed
  you is silently lost and the next maintainer cannot tell whether a
  change breaks it.
- **No exception for `unsafe impl Send` / `unsafe impl Sync`.** That is an
  unaudited thread-safety promise -- the most dangerous kind, and the
  easiest to write by reflex to silence the compiler. It moves a data race
  from compile error to production heisenbug. Write the invariant (which
  fields, why they are safe to share/move) or do not write the impl.
- A blanket `unsafe impl<T> Send for Wrapper<T>` promises safety for ANY
  `T` -- a defect on its face. Bound it (`T: Send`) or justify per-type.
- Smell: a crate with dozens of `unsafe` sites and a handful of `SAFETY:`
  comments has an unaudited core.

## Swallowed errors (LAW 18)

- `.ok()` and `let _ = ...` on a `Result` require an adjacent
  `// intentional: <reason>`. A bare discard is indistinguishable from a
  swallowed defect in an audit, so the bare form reads as one.
- An empty `if let Err(_) = ... {}` is the same discard wearing a match.
- Library/core crates never `eprintln!`/`println!` as error handling --
  return the typed error (`thiserror`-style), or emit structured
  `tracing`/`log` events; the binary edge decides presentation.

## Test shapes (LAWs 14, 15, 17)

- Fixtures: versioned in the repo or generated under `CARGO_TARGET_TMPDIR`
  / `tempfile` -- never a path under the developer's `$HOME`, never the
  dev's real config as input. Local-only data gates behind an explicit env
  var and skips loudly when absent.
- Tests run with an empty temp `HOME` (LAW 14); rustup and cargo keep
  their real dirs because they are exported first:
  ```sh
  export RUSTUP_HOME="${RUSTUP_HOME:-$HOME/.rustup}" CARGO_HOME="${CARGO_HOME:-$HOME/.cargo}"
  env -u XDG_CONFIG_HOME -u XDG_DATA_HOME -u XDG_CACHE_HOME -u XDG_STATE_HOME \
    HOME="$(mktemp -d)" cargo test
  ```
  Fetch dependencies with the real `HOME` first (`cargo fetch`): git
  credentials live there.
- `assert!(x.is_ok())` with no assertion on the value proves the call
  didn't error and nothing else -- assert the value.
- A golden test that runs the implementation twice and compares the runs
  proves determinism, not correctness.
- `#[ignore]` on a currently-failing test silences a known regression --
  CI never runs it again. Known-failing tests go to an xfail list that
  FAILS the build the day they start passing.
- A fixed `thread::sleep` / `tokio::time::sleep` to "let the other
  task/thread finish" is a scheduled race (LAW 17). Use a real signal:
  `JoinHandle::join`/`.await`, a `Condvar`, a channel, `Notify`, or a
  bounded readiness poll with a deadline.

## Real-time threads (LAW 51)

- On an audio callback or any real-time thread: no `println!`, no `log`
  or `tracing` macro, no `Mutex`, no allocation. Count with an atomic the
  thread only increments, and read it from another thread:

```rust
use std::sync::atomic::{AtomicU64, Ordering};

static XRUNS: AtomicU64 = AtomicU64::new(0);
// in the callback:
XRUNS.fetch_add(1, Ordering::Relaxed);
// in a reporter thread, once a second:
let n = XRUNS.load(Ordering::Relaxed);
```

## Splitting a file (One Responsibility Per File, Safe Refactoring)

- A function `clippy::too_many_lines` or `clippy::cognitive_complexity`
  flags is split into named functions, each with its own test -- never
  moved whole into a new module.
- `mod.rs` and `lib.rs` hold `mod` declarations and re-exports only, and
  stay under 100 lines.
- A module split keeps its paths through the parent: `foo.rs` becomes
  `foo/mod.rs` with `mod bar; pub use bar::Item;`, so `foo::Item` still
  resolves. An item moved to another crate is a different case: every
  caller depends on the new crate in the same commit (no facade crate,
  see "Crate coupling"). Verify with
  `cargo build --workspace --all-targets && cargo test --workspace`, never
  `-p` of the crate you touched alone.
- `#[cfg(test)]` stays on `mod tests;` after the split
  (`#[cfg(test)] #[path = "x_tests.rs"] mod tests;`). A cut by line range that
  drops it compiles the tests, mocks included, into the library with no
  error -- only dead-code warnings that point at the test file.
- **Splitting code behind `cfg`.** A green build on the dev OS proves
  nothing about the other platform. Each new `mod` carries the same `cfg`
  as the file it came from; a `mod x;` inserted right after a
  `#[cfg(...)]` steals that attribute from the next module; the `use`
  lines of each new file exist under the same `cfg`. Build every target
  OS the crate supports before calling the split done.

## fmt (only the files you changed)

- Before a commit, format and check only the `.rs` files you touched:
  `rustfmt --edition <crate edition> <files>` (`--check` to verify).
  Never `cargo fmt --all` on a big workspace: it walks every crate, takes
  long, and can rewrite files outside your change. **Why:** the owner
  waited on a whole-workspace fmt for a two-file fix.

## clippy suppression (the threshold belongs to the repo config)

- Zero warnings (LAW 55): `cargo clippy --all-targets` ends with none; CI
  runs it with `-- -D warnings`, which turns every warning into an error.

- Suppression is per-item (`#[allow(...)]` on the fn/impl) and carries a
  `// reason:`. A module/crate-wide `#![allow(...)]` erases today's
  warning AND pre-approves every future violation in the file.
- If the lint has a threshold in the repo's own `clippy.toml`, a blanket
  `#![allow]` of it silently defeats the team's configured limit -- the
  quality-gate hygiene scan fails this. If the limit is genuinely wrong,
  raise it in `clippy.toml`, visible in the diff.

## Quality (LAW 40)

- Unsized input is read in chunks: `BufReader` + `read`/`lines`,
  `std::io::copy`, `memmap2` for random access. `std::fs::read`,
  `read_to_end`, `read_to_string` and `collect::<Vec<_>>()` over a stream
  only on input with a checked, small upper bound (CWE-770).
- Media is decoded packet by packet into a reused buffer (`symphonia`
  `next_packet` + `decode`), never into one `Vec` per file. A derived copy
  (resampled, transcoded) is written once to a file and memory-mapped.
- A real-time callback never touches I/O, locks or the allocator: a
  reader thread fills a lock-free ring (`rtrb`) ahead of the callback.
  Preloading the whole file is not the real-time-safe answer.
- A UI timer or callback (Slint, egui, iced, GTK) never processes anything
  (any work that is not drawing): the
  work runs on a named `std::thread` per processing that publishes its
  last result (`Arc<Mutex<Option<R>>>` or a channel) and takes commands
  by `mpsc`; the timer only `take()`s and writes the model. One worker
  per processing, never one loop running several of them.
- Resources are released by ownership (RAII); a handle is never kept in a
  `static` without a release path.
- Every network call has a timeout (`reqwest` `.timeout()`,
  `tokio::time::timeout`) (CWE-1088).
- Arithmetic on sizes, indices and samples is `checked_*`/`saturating_*`,
  conversions are `try_from`, never a silent `as` truncation (CWE-190,
  CWE-197).

## Crate layout -- fast incremental builds from the first crate (One Responsibility Per File, LAW 40)

A crate is the unit of incremental compilation and of build parallelism:
editing one `.rs` file recompiles its whole crate and relinks every crate
above it. The layout is set on day one; a split done later, under
pressure, is a refactor of every import.

- **Small crates, one area each** (`<app>-core-<area>`, `<app>-gui-<area>`).
  Pure logic with no UI or framework dependency lives in its own crates.
  A crate nearing ~5k hand-written lines is split along an area boundary
  in the change that grows it.
- **Generated code gets its own crate, with nothing hand-written in it.**
  `slint_build`, `tonic-build`/`prost-build`, `bindgen`, any `build.rs`
  codegen: the crate holds the codegen source (`.slint`, `.proto`,
  headers), the `build.rs`, and a `lib.rs` that only includes the output
  (`slint::include_modules!()`, `tonic::include_proto!`). Adapters,
  mapping and callbacks live in another crate that depends on it. Editing
  Rust then never recompiles generated code, and editing the codegen
  source never recompiles the logic.
  - Slint: one UI crate per independent window, so editing one window's
    `.slint` does not regenerate the whole app.
  - Test-only UI harnesses live in their own crate, used as a
    dev-dependency -- never compiled into the production UI crate.
  - Slint's translation domain is the `CARGO_PKG_NAME` of the crate that
    compiles the `.slint` (read when `build.rs` runs). Moving `.slint`
    files to another crate changes the domain, and the existing catalog
    (`<lang>/LC_MESSAGES/<old-crate>.po`) is silently no longer found.
    Set the old domain in the new `build.rs` before calling `slint_build`
    (`std::env::set_var("CARGO_PKG_NAME", "<old-crate>")`; edition 2024
    makes it `unsafe`, with a `// SAFETY:` that the build script has no
    other thread yet), and check one translated string after the move.
- **Thin binary crate.** The bin only wires the crates together.
- **Build scripts read paths at run time.** `build.rs` reads
  `CARGO_MANIFEST_DIR` with `std::env::var`, never `env!`; a
  build-dependency helper takes its paths from the caller. Under a shared
  target dir cargo reuses a compiled build script or build-dependency
  across clones, and `env!` keeps the path of the clone that compiled it.

### Build machine -- one build path, one build at a time

- `sccache` as `rustc-wrapper` in `~/.cargo/config.toml`, its cache
  (`SCCACHE_DIR`, `SCCACHE_CACHE_SIZE`) on a disk with room for every
  clone.
- sccache puts the target dir's absolute path, and every `OUT_DIR` under
  it, in its key. A per-clone `CARGO_TARGET_DIR` therefore means no clone
  reuses another clone's cache (measured: 2.5% hits, ~14 min first
  builds). Every clone compiles from ONE fixed path, and one cargo build
  runs at a time per machine: a wrapper script takes a machine-wide lock
  around cargo, and an agent hook denies a bare `cargo build`/`test`/
  `check` so every build goes through it. The dev plugin ships both (the
  `build-locked.sh` wrapper and the build-lock guard), turned on per repo
  with `"build_lock": true` in `.dev-rules.json`; the guard's deny message
  gives the wrapper's path. A project wrapper that also copies into the
  fixed path calls it around its own cargo run.
- **The fixed path.** Before cargo runs, the wrapper copies the clone's
  files into one build folder (e.g. `.solvers/.build`): a changed file
  gets a new mtime, an unchanged file keeps its old one. Cargo then never
  builds another clone's code, and sccache sees the same paths for every
  clone. The binary that `run` starts is copied out to the clone's own
  `target/`, so the next build cannot overwrite an app that is open.
- **One build folder per clone, swapped in.** A single shared folder
  still recompiles every crate where two branches differ, plus build
  scripts and the link, on every switch (measured: 76 s to go back to a
  branch nothing changed in, with 100% cache hits). Each clone keeps its
  own folder, parked in `.build-slots/<clone>` and renamed into the fixed
  path under the lock. A new clone starts from a copy-on-write copy of the
  last build -- `cp -c -R` on APFS, `cp -a --reflink=always` on Linux --
  which costs no disk until they differ. Folders of removed clones are
  deleted, and the least recently used go while free disk is under a
  floor. Measured: back to a built branch in 3-4 s.
- If two builds ever ran at once on the same path, a workspace crate's
  `lib<crate>-<hash>.rlib` (same hash in every clone) is overwritten:
  E0432/E0425 on symbols that exist. Recover with `cargo clean -p
  <broken-crate> -p <crate-using-it>`; touching the sources is not enough.
- **A build script never writes into a folder another crate watches.**
  `rerun-if-changed` on a DIRECTORY takes the newest mtime of everything
  inside, the directory entries included. A tool that replaces a file
  (`msgfmt -o` writes a new inode) bumps the folder's mtime, and every
  crate watching it rebuilds next time (measured: a `.mo` written into
  `translations/` rebuilt 120 crates, 47 s; fixed, 6 s). Generated files
  go to `OUT_DIR`. One that must live in the source tree is written over
  in place, only when the bytes differ, with its mtime set to its
  source's. Find the culprit with
  `CARGO_LOG=cargo::core::compiler::fingerprint=info cargo build` and
  look for "stale".
- **Git dependencies on a branch are followed cheaply.** Before each
  build, `git ls-remote` each `branch =` dependency once and run
  `cargo update -p <name>` only for those whose tip moved. When the
  remote is unreachable, warn and build with the pinned commit.
- **Unused dependencies are checked, and the check fails the build.** A
  declared dependency rebuilds the crate, and every crate above it,
  whenever it changes, used or not. The check flags a dependency no
  source names, a `[dependencies]` entry only tests use (it moves to
  `[dev-dependencies]`), and a `[build-dependencies]` entry `build.rs`
  never names; it exits 1 on any finding.
- **The gate tests only the affected packages.** From `git diff
  --name-only BASE...HEAD` and `cargo metadata`: the packages that own a
  changed file plus every workspace package that depends on them,
  dev-dependencies included. A change to the root `Cargo.toml`, the
  `Cargo.lock` or the cargo config means ALL packages; docs, CI or script
  changes alone mean none.
- **Measure a round trip, not one build.** Before saying builds are fast,
  time A -> B -> A with real branches and count the crates recompiled at
  each step (`cargo build 2>&1 | grep -c Compiling`). One build after
  touching a leaf `.rs` hides the cost of switching branches. Both
  numbers, before and after, go in the PR; a build change without them is
  a guess.

### Review flags (block the change)

- A crate with a codegen `build.rs` that also holds hand-written modules.
- A crate past ~5k hand-written lines, or a change that pushes one past.
- Logic in the bin crate.
- `env!` for a path in `build.rs` or in a build-dependency.
- A per-clone `CARGO_TARGET_DIR`, or a cargo call that bypasses the
  build wrapper and its lock.
- A build script that writes into a source folder another crate watches.
- A test-only window or harness inside a production UI crate.
- Any break of "Crate coupling" below.

## Crate coupling -- every crate depends only on what it uses

Small crates buy nothing if they are wired into one ball: a crate that
pulls a whole facade recompiles, and drags into every binary, everything
behind it. Coupling is decided by the dependency list and the imports,
so both are written by hand and checked by a machine.

- **No glob imports of another crate.** No `use other_crate::*`, no
  `pub use other_crate::*`. Import the names you use
  (`use other_crate::{A, b};`). Set it in the workspace manifest so it
  cannot compile:
  `[workspace.lints.clippy] wildcard_imports = "deny"`, and every member
  `[lints] workspace = true`. A `prelude` the crate itself owns is the
  only exception, and it re-exports only its own items.
- **No facade crates.** A crate that only re-exports other crates hides
  what its users really depend on; each user depends on the crate that
  defines the item.
- **Every declared dependency is used.** A `[dependencies]` entry with
  no use in `src/` or `build.rs` is deleted in the change that stopped
  using it. A check in CI fails on an unused dependency.
- **A binary never depends on another binary's crates.** When two apps
  in one workspace share code, it moves to a neutral crate named after
  what it does, never after an app, and both depend on it. Building one
  app compiles only that app's crates and the shared ones.
- **Shared code never reaches an app's window or shell type.** A shared
  crate that needs a window takes it as a trait or a generic, defined in
  the shared crate.
- **Enforced by a test, not by a rule.** A workspace test reads
  `cargo metadata` and fails when a binary's dependency closure holds a
  crate owned by another binary, or a crate declares a dependency it
  never uses. A written rule alone gets broken; the failing build is
  what holds it.

### Red flags (first-person)

- "`use other_crate::*` is shorter" -> it couples the crate to
  everything the other one exposes; name the imports.
- "The app B already has this widget, I'll depend on its crate" -> move
  the widget to a neutral crate first, then both depend on it.
- "I'll re-export it from here so callers need one import" -> that is a
  facade; callers depend on the defining crate.
- "The dependency is unused now, it costs nothing to leave it" -> it
  rebuilds and links into every binary above it; delete it now.

## Red flags (first-person; stop and do the rule)

- "unsafe impl Send, the compiler is just being strict" -> write the
  SAFETY invariant or you have an unaudited thread-safety promise.
- ".ok() and keep going, that error can't really happen" -> the errors
  that "can't happen" are the ones that do; discard with a written reason
  or handle it.
- "#[ignore] it for now and file a ticket" -> ignore IS untracking; xfail
  list that alarms on pass, or fix it.
- "A short sleep makes the test stable" -> stable on this machine at this
  load; join/await/Notify with a deadline instead.
- "`decode_file` returns a `Vec<f32>`, I'll reuse it for the new player"
  -> LAW 40: a reused helper that holds the whole input is the defect,
  not the pattern; stream it.
- "One crate to start, we split later" -> later is when one edit costs
  minutes and the split touches every import; split by area now.
- "The adapter is tiny, it can sit next to `include_modules!`" -> then
  every adapter edit recompiles the whole generated window; it goes in
  its own crate.
- "sccache already caches the deps across clones" -> only when every
  clone builds at the same path; a per-clone target dir misses the cache
  on every crate.
- "A per-clone `CARGO_TARGET_DIR` lets the clones build in parallel" ->
  2.5% cache hits; one fixed path, one build at a time, one parked folder
  per clone.
- "I timed one build after touching a file, builds are fast" -> time the
  round trip A -> B -> A between real branches.
- "The build script can drop the generated file next to its source" ->
  `OUT_DIR`; a file replaced in a watched folder rebuilds every crate
  watching it.
