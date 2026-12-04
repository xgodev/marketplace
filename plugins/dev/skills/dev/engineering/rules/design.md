# Design -- check before you code

A group of `../rules.md` (the index -- read it first). LAW numbers are
global; the language leaves cite them. Each rule binds with no
time-pressure, authority, or sunk-cost exception.

## STOP -- Check Before You Code

Run this list before writing the first line. It is language-agnostic;
"type", "id", "module", "package", "file" mean the same in Go, Python, TypeScript,
Rust, shell, anything.

- **Data Ownership** -- Each fact is defined in its owner, read from
  there, never inferred or duplicated. Never derive a type, brand,
  category, or fee from string matching (`startsWith`, `contains`, prefix,
  regex on an id). If you are pattern-matching an identifier to decide
  behavior, the owning definition is missing -- create it.
- **Separation of Concerns** -- Business logic vs presentation vs config
  are separate. Visual settings, env reads, and I/O wiring never live
  inside a business module. Reading `process.env` / `os.environ` deep in
  core logic is a concern leak: take it as a parameter.
- **Zero Coupling** -- No references to specific concrete IDs/brands/cases
  in shared code. Adding a new case must not require editing unrelated
  files. A consumer must not know a producer's internals. If "add a
  provider" means "edit 3 functions", the design is wrong -- fix the
  design, not add the 4th branch.
- **Single Source of Truth** -- A value lives in exactly one place. A
  string/number in 2+ places -> extract a named constant. Zero literals in
  comparisons or branches -- compare against the constant. "It's just one
  literal" is how the second copy is born.
- **Naming** -- Intent-revealing. No encoded type prefixes leaking
  implementation. Consistent across the codebase. A name that needs a
  comment to explain it is the wrong name.
- **No Trash** -- No dead or commented-out code, no legacy aliases, no
  "keep it just in case", no workarounds left in. Renamed something? Update
  ALL references now. "Someone might still call it" -> find out (grep); an
  unknown caller is not a reason to keep dead code, it is a reason to
  search.
- **Impact Analysis** -- Before a change, list what depends on it: callers,
  build scripts, config, data files, public signature consumers, docs.
  Verify each. A signature change with unverified callers is a regression
  waiting to ship.
- **Safe Refactoring** -- One concern per commit. After changing a
  struct/signature, update ALL constructors and callers in the same
  change. Verify before commit -- do not mix a refactor with a feature.
  Moving an exported symbol to another module changes its public path:
  every caller in the repository -- other packages included -- is fixed
  in the same commit, or the old module re-exports the symbol, either as
  its public face (a module split behind its entrypoint) or for
  consumers outside the repository until they move. A re-export kept only
  to avoid fixing callers in the repository is a legacy alias (No Trash).
  The verification follows the symbol's reach: a change to a shared or
  exported symbol is built and tested across the whole project (every
  package, module or workspace member), never only the package that
  changed -- the moved symbol still resolves there while a consumer
  elsewhere no longer compiles. After a file split, every test module and
  test helper is still behind its test-only gate (the test-file
  convention, build tag or conditional-compile marker): a move by line
  range that drops the gate puts test code in the production build with
  no error, and the warnings it causes point at the test file, not at
  the split.
- **One Responsibility Per File (small units, parallel-safe)** -- If you
  describe a file with "and", it does too much. Module entrypoints are
  re-exports only. A match/switch/if chain that grows with every new case
  belongs split per-case behind an interface. New concern -> new file, not
  a new branch in a god file. Files, functions, and classes stay small on
  purpose -- not for aesthetics, so multiple agents and developers can work
  on different units at once with minimal merge conflict. A god file is a
  serialization point. The public-method budget per unit is LAW 24.
  A function that does several things is a defect wherever it lives:
  moving a large function unchanged into its own file lowers the old
  file's line count and splits nothing. The split extracts cohesive
  parts, each named and testable on its own; a new file holding one giant
  function has not been split. Every production file opens with its
  responsibility in one sentence, in the language's comment syntax
  (`Responsibility: <one sentence>`) -- no "and", no list. A sentence
  that needs either is two files; a new responsibility goes in a new
  file, never at the end of an open one. The header makes this rule
  checkable: a reviewer, a validator script or an agent reads it before
  the body.
- **Library before custom (do not reinvent the wheel)** -- Before writing
  N lines, search if a well-maintained library already solves the problem.
  If a battle-tested lib makes the code smaller, clearer, and removes a
  maintenance burden, use it -- regardless of language. Weigh: the
  ongoing cost of a tiny added dependency is almost always less than the
  cost of bespoke, untested, lookalike code. "We have time, let's build it
  ourselves" is rarely true and almost never cheaper.
- **Designed for testability** -- The unit you are writing must be
  testable without a live network, a real database, a wall clock, or a
  mounted filesystem. Pure functions where possible. Side effects pushed
  to the edges. Dependencies passed in (constructor/argument), not
  imported as globals/singletons inside the function. No hidden state. If
  you cannot write a test for it without spinning up infrastructure, the
  design is wrong, not the test.
- **Domain at the center (DDD, always)** -- Domain-Driven Design is the
  default architecture, not an option: the domain (entities, value
  objects, aggregates, domain services, repository **interfaces**) is
  pure and depends on **nothing concrete**. Dependencies point INWARD.
  The architecture LAWs 19-28 (`architecture.md`) make this concrete: platform first,
  three layers, no vendor binding, interfaces everywhere, IoC, one
  responsibility, configuration, statelessness, lifecycle, contracts.

## LAWs

38. **Every exported unit documents its contract.** Every package and every
    exported type, function and method carries a doc comment saying what it
    promises: what it does, its inputs and outputs (with units), the error
    kinds it returns (LAW 7), its side effects, and the invariants a caller
    must keep. A comment inside a body says WHY (a decision, a constraint, a
    workaround with its link), never WHAT the next line does. The doc is
    part of the contract and changes in the same commit (LAW 2). A stale doc
    is worse than none: the reader, human or AI agent, trusts it, and an
    agent often sees only the signature and its doc, not the body.
39. **Technical documentation lives in the repo, diagrams included, and
    moves with the code.** `docs/` holds the architecture (the C4 context
    and container views), a flowchart of each non-trivial flow, a sequence
    diagram of each cross-service interaction (request, event, async), the
    data model, and the decisions (ADRs: context, decision, consequences).
    Diagrams are text (Mermaid, rendered by the code host), never a binary
    image or an external board link that cannot be diffed or reviewed. A
    change that alters a flow, a contract, a dependency or the data model
    updates its diagram in the same commit (LAW 2); a diagram that disagrees
    with the code is a defect. The README says what the service is, how to
    run it locally with no infra (LAW 8), its config keys, and where the
    docs live.
54. **Debt only shrinks (the ratchet).** A limit the code base does not
    meet yet -- a line cap, a lint, a coupling rule -- is held by a
    ratchet, never waived: today's offenders are written down (a baseline
    list of file and size, or a script that counts the offenders and exits
    with the count) and CI fails when the debt grows. For a line cap: a new
    file over the cap fails; a listed file that grew fails; a listed file
    that shrank lowers its baseline in the same commit; a listed file back
    under the cap fails until its line is deleted; a file is never added
    to the list. A counter for a legacy violation (state changed outside a
    command, LAW 33; a warning, LAW 55) only goes down. Test files have no
    line cap. The dev plugin's line-cap guard holds the agent side: a
    write that grows a source file to over its cap -- a new file included
    -- is denied.

## Excuses and red flags

The excuses agents use to dodge these LAWs, and the thoughts that mean
you are mid-violation, are in `excuses/design.md`. Open it before you skip,
defer or argue with any LAW here, and when anyone pushes you to.
