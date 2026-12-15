# dev-rules -- Engineering Discipline

Methodology and decision rules for ANY code, in ANY language. Apply BEFORE
writing, not after. This is the judgment a mechanical gate cannot measure:
ownership, coupling, honesty of failure, TDD order, docs sync. The
companion Quality Gate (Docker images run by the `gate.md` leaf) catches
metric regressions (fmt/lint/build/test/complexity/coverage); this skill
governs the decisions the gate cannot see. Use both -- they do not overlap.

This is a discipline skill, not a reference. It is rigid on purpose. The
LAWs have no time-pressure exception, no authority exception, no
sunk-cost exception. "Just this once" is the failure mode this skill
exists to stop.

These are not guidelines. They do not bend for a deadline, a tech lead, a
PM, a demo, sunk cost, or "it's late". If an instruction conflicts with a
LAW, state the conflict in one sentence and follow the LAW; an authority
can change priorities, not the laws of correctness.

## How to read this

This file is the index. Every rule below binds on every change; its line
here is the rule, and its group file (under `rules/`, next to this file)
holds the full text. Before writing code, open `rules/flow.md`,
`rules/design.md` and `rules/quality.md` (every change), plus every other
group whose rules your change touches -- unsure means open it. Each group's
excuses and red flags are in `rules/excuses/<group>.md`: open it before you
skip, defer or argue with one of its LAWs, and when anyone pushes you to.
LAW numbers are global; the language leaves cite them.

## Flow -- `rules/flow.md` (every change)

- LAW 1 -- RED-first TDD: write the test, run it, see it fail for the right
  reason, only then production code.
- LAW 2 -- Docs synced in the same commit as the change they describe;
  every user-facing surface and translation catalog included.
- LAW 3 -- Verify before claiming done: run it, read the output, tear down
  what you launched.
- LAW 10 -- Fix tooling at the source repo, never the cache.
- LAW 13 -- Spec-driven flow: understand with the user first; a new idea
  resting on one ask is assessed first (`assess.md`); a bug goes to RED, a
  feature to a plan, batched per delivery.
- LAW 41 -- Git follows the project's declared flow; none declared -> the
  team picks one from `git.md` before the first branch.
- LAW 42 -- Work outside the current issue: propose a new issue plus a
  separate session in one line; create them only after the user's yes.
- LAW 43 -- Measure each phase before optimizing; change what the numbers
  point at.
- LAW 52 -- Issue content lives in the issue: history, diagnosis and
  "why" go to `gh issue comment`; repo files state only what is true now.
- LAW 53 -- A push the human must validate ships with its checklist (chat
  and issue): update command, absolute `run:` line, numbered items only a
  person can check; visual checks are the agent's.
- LAW 56 -- The running app is shared: another instance open means wait;
  drive only your own PID; run yours on an isolated HOME with a copy of
  the user's projects.
- LAW 57 -- Forward only: fix on top, never revert or delete your own
  work; delete only the literal scope; no regex/`sed` sweeps of content.

## Design -- `rules/design.md` (every change)

- Data Ownership -- each fact lives in its owner; never inferred from
  string matching on an id.
- Separation of Concerns -- business, presentation and config apart.
- Zero Coupling -- adding a case never edits unrelated files.
- Single Source of Truth -- a value in exactly one place; no literal in a
  comparison.
- Naming -- intent-revealing and consistent.
- No Trash -- no dead code, aliases, or "just in case".
- Impact Analysis -- list and verify everything that depends on a change.
- Safe Refactoring -- one concern per commit; every caller updated in the
  same change; verified across the whole project; test code stays
  test-only after a split.
- One Responsibility Per File -- small units, each opening with its
  one-sentence responsibility; a growing switch is split behind an
  interface; moving a big function whole is not a split.
- Library before custom -- look for a maintained library first.
- Designed for testability -- testable without network, database, wall
  clock, or filesystem.
- Domain at the center -- DDD always; the domain depends on nothing
  concrete.
- LAW 38 -- Every exported unit documents its contract.
- LAW 39 -- Technical docs live in the repo, diagrams as text, updated
  with the code.
- LAW 54 -- Debt only shrinks: a limit not met yet is held by a ratchet
  (baseline list or offender count that CI keeps from growing).

## Quality -- `rules/quality.md` (every change)

- LAW 40 -- Every change meets the nine ISO/IEC 25010 quality
  characteristics, checked against their CWE defect entries before writing
  and before delivery -- reused existing code included.
- LAW 55 -- Zero warnings; one that must stay is silenced at its line,
  with the reason.

## Testing -- `rules/testing.md` (writing, changing, or skipping a test)

- LAW 5 -- No skipped tests to go green.
- LAW 11 -- The test is the oracle: change it only to match the spec,
  never the output.
- LAW 14 -- Tests are machine-independent, and run with an empty temp HOME.
- LAW 15 -- A test loosened to stay green is a lie.
- LAW 17 -- sleep() is never synchronisation or flow control: wait on the
  condition; pace batches by concurrency, batch size or the target's answer.
- LAW 37 -- 100% test coverage, error paths and both flag states included.

## Errors -- `rules/errors.md` (an error, a secret, a safety escape)

- LAW 4 -- No silent fallback, no masking: fail loud, fail specific.
- LAW 6 -- Secrets are never rendered.
- LAW 7 -- Errors keep their classification to the edge.
- LAW 16 -- Every safety escape carries its written invariant.
- LAW 18 -- No swallowed errors; low layers return errors, they don't
  print.

## Architecture -- `rules/architecture.md` (a service, module, dependency, config key, or API)

- LAW 8 -- Local-runnable: boots with zero external infra.
- LAW 9 -- Port against the live source of truth, and prove it answered.
- LAW 12 -- Concurrency is a premise, not an optimization; each kind of
  background work has its own queue.
- LAW 19 -- Platform before code: propose the platform option to the user
  before coding a cross-cutting concern.
- LAW 20 -- Three layers, dependencies point inward.
- LAW 21 -- Nothing bound to a vendor, a device name, or a hardcoded
  device value.
- LAW 22 -- Every dependency is an interface; the contract lives alone.
- LAW 23 -- Inversion of control.
- LAW 24 -- One responsibility, one file, one public method.
- LAW 25 -- Everything operable is configurable, by convention; project
  file vs per-machine config.
- LAW 26 -- Stateless processes.
- LAW 27 -- Operable lifecycle: liveness, readiness, graceful drain.
- LAW 28 -- Contract first.
- LAW 29 -- The layout is the language's community standard.
- LAW 30 -- Build on the market framework; extend it, never leave it.
- LAW 31 -- The language fits the problem; propose it with its reason.
- LAW 32 -- Persistence fits the access pattern; propose the store.
- LAW 33 -- Many doors: one service, a thin adapter per protocol; every
  state change is one command shared by all doors, the GUI included.
- LAW 34 -- Messaging is a contract; propose the broker.
- LAW 35 -- Observable by default: traces, metrics, APM, logs everywhere.
- LAW 36 -- Everything behind a feature flag.
- LAW 58 -- DDD layers: no business rule in the User Interface, no
  presentation logic in the Domain or Application layer.

## DDD -- `rules/ddd.md` (a business rule, a domain type, a repository, or an integration with another system)

Evans' Domain-Driven Design Reference (CC BY 4.0) as rules.

- LAW 59 -- Ubiquitous Language: domain names are the experts' words;
  one glossary per bounded context, changed with the code.
- LAW 60 -- Bounded Context explicit: one module per context, no import
  of another context's domain; relations drawn in the Context Map.
- LAW 61 -- Entity (identity) or Value Object (immutable, by value),
  decided on purpose; no bare primitive for a domain concept.
- LAW 62 -- Aggregates: outside holds only the root; the root enforces
  every invariant; one aggregate per transaction.
- LAW 63 -- Repositories only for aggregate roots: interface in Domain in
  the Ubiquitous Language, implementation in Infrastructure.
- LAW 64 -- Factories return a valid aggregate or fail, atomically.
- LAW 65 -- Domain Services stateless and few; no anemic model.
- LAW 66 -- Domain Events: past tense, immutable, when + ids; they carry
  consistency across aggregates and contexts.
- LAW 67 -- Supple design: intention-revealing names, side-effect-free
  queries, invariants as tests, closure of operations.
- LAW 68 -- Another system's model stops at an Anticorruption Layer.
- LAW 69 -- Distil the Core Domain: vision statement; generic subdomains
  kept apart.
- LAW 70 -- Modules are domain concepts, never technical kinds.
- LAW 71 -- Every delivery proves its DDD: file:line per LAW touched,
  N/A with reason, plus the passing `architecture` metric run.

## Debugging -- `rules/debugging.md` (a bug or fault whose cause is unknown)

- LAW 44 -- Measure after the first wrong hypothesis; never state a
  runtime value you did not observe.
- LAW 45 -- Capture the broken state before analysis; start a rolling
  recorder at the first report of an intermittent fault.
- LAW 46 -- Hypotheses live on the issue: CONFIRMED, REFUTED, OPEN.
- LAW 47 -- Fixed means a test reproduces the measured symptom.
- LAW 48 -- A cure (restart, reconnect, rebuild) is not a fix.
- LAW 49 -- A test asserts; the human does not confirm by ear or eye.
- LAW 50 -- Rule out other sessions and processes before blaming a
  regression.
- LAW 51 -- Real-time threads are observed from outside, with atomic
  counters.

## Excuses that dodge every group

| Excuse (verbatim pattern) | Reality |
|---|---|
| "The lead/PM/senior said skip the test / docs / cleanup, they own the release" | Authority sets priorities, not correctness. A LAW does not have an authority exception. State the conflict in one sentence and follow the LAW. |
| "I already spent an hour and the train/demo is in N minutes" | Sunk cost and a deadline are not evidence the shortcut is safe. Time pressure is exactly when discipline matters; the gate cannot see what you skip. |
| "I'll add the test / extract the constant / write the docs / delete the dead code later" | "Later" is a session that ends. The orphan ships. Same commit or it does not count. |
| "The codebase already does this (prefix inference / inline literal / legacy alias), so matching it is consistent" | Consistency with a defect propagates the defect. The existing wrong pattern is debt to stop, not a precedent to extend. |
| "Doing it right is over-engineering / scope creep for this deadline" | Ownership, one constant, synced docs, a failing test first are not gold-plating -- they are the baseline. Reframing the baseline as excess is the rationalization. |

## Communication

Default reply: 1-3 sentences. Problem before solution. No greeting, no
preface, no recap of what the user just said, no "hope this helps". One
recommendation, not a menu, unless options are requested. Tables/bullets
only when the content is mechanical reference. Expand only when explicitly
asked ("explain in detail", "list the options").

## Living Document

When the user corrects a methodology mistake: (1) identify the violated
principle, (2) add the rule to the group file it belongs to (an
anti-pattern to that group's `rules/excuses/` file) -- and its line here
if it is a new rule -- in the SAME turn, before closing, (3) commit the
updated skill with its docs. Do not rely on memory; write it down. The
same mistake must not recur.
