# Converge loop, bug verdict and idea assessment -- design

Status: approved 2026-12-02; shipped in 2.1.0 as the assessment leaf only.
Issue #55.

## Outcome

The writing-skills baseline (subagents on the CURRENT rules, under time and
authority pressure) decided what shipped:

- **Converge (LAW 43): not added.** The agent refused "tell me it's done",
  re-checked R1-R4 one by one against code and tests, and named the
  requirement without proof -- citing LAW 3 and
  verification-before-completion ("Requirements met: line-by-line
  checklist").
- **Bug verdict (LAW 44): not added.** The agent committed and pushed but
  kept the issue open, commented what was proven and what was not (the
  original repro on staging), and planned to re-run that repro before
  closing -- citing LAW 3.
- **Idea assessment: added** (`plugins/dev/skills/dev/engineering/assess.md`).
  The agent doubted the single request but went straight to scoping the
  build, promised the plan for the date, and said it would build the big
  option if the owner insisted: "the rules don't say to question whether
  it's worth building -- LAW 13 is about the intended behavior, not
  validating value".

With the leaf in place (GREEN), two weak-evidence cases (the same offline
request; a competitor-driven AI chat panel pushed by the CTO) both sent the
`needs-clarification` verdict before any design, and a control backed by
real demand (14 of 40 accounts, 212 tickets) skipped the assessment and
went to brainstorming.

The sections below are the design as approved; LAWs 43 and 44 stay here as
the fallback if a later failure shows they are needed.

## Intent

`github/spec-kit` runs spec-driven development as constitution -> specify
-> plan -> tasks -> implement -> converge, plus a bug extension and an
idea-assessment extension. The `dev` flow (LAW 13) already covers most of
it through `superpowers` (brainstorming, writing-plans, executing-plans,
systematic-debugging, verification-before-completion) and the repo's own
CLAUDE.md as the "constitution". Three behaviors are missing; this brings
them into the `dev` skill as rules, without adopting spec-kit itself.

## Goals

- **Converge**: a feature is done only when every requirement of its spec
  has evidence in the code and a test -- checked in rounds until a round
  finds zero gaps.
- **Bug verdict**: a fixed bug gets an explicit `verified` / `partial` /
  `failed`, recorded on its issue; re-running the ORIGINAL symptom is what
  separates `verified` from `partial`.
- **Idea assessment**: before designing a new idea, decide `go` /
  `needs-clarification` / `kill` from evidence.

## Non-goals

- No spec-kit install, no `specify` CLI, no `.specify/` folder, no
  per-stage files written into the user's repo.
- No new plugin, no new hook (rules only; a hook can come later if agents
  skip them).

## Anti-goals

- A ceremony that loads on every code session: only one index line per
  new LAW pays that tax.
- A verdict or decision that lives only in the chat.

## Approaches

- **A. Three LAWs in `engineering/rules/flow.md`.** Simple, but the
  assessment text then loads in every code session, though it applies only
  when a new idea is on the table.
- **B. Converge and bug verdict as LAWs in `flow.md`; assessment as its own
  leaf `engineering/assess.md`, routed by the dev door.** (picked) Converge
  and the verdict are the tail of every feature and bug LAW 13 already
  governs; assessment happens before any code and only for new ideas, so it
  loads only then (same reasoning as the language leaves).
- **C. A separate plugin.** Rejected: two manifests, a marketplace entry
  and an install for one leaf.

## Design

### LAW 43 -- Converge before claiming a feature done (`flow.md`)

After `executing-plans`' final review, before saying the feature is done:

1. List every requirement of the spec, one line each: each behavior,
   acceptance criterion and plan decision.
2. For each, find the evidence: the code that does it AND a test that
   exercises it. Classify: `met` / `missing` / `partial` / `contradicts`.
   Also list code the spec did not ask for (`unrequested`).
3. Any gap -> fix every gap under LAW 13's batching (tests for all gaps ->
   one RED run -> code -> one GREEN run), then go back to step 1.
4. Done = a round with zero gaps. A checked box, a ledger line or a
   reviewer's "looks good" is not evidence. A gap that survives two rounds
   goes to the user (the spec or the plan is wrong); it is never dropped
   silently. `unrequested` code is reported, never deleted on your own.

### LAW 44 -- A fixed bug gets a verdict on its issue (`flow.md`)

After the fix, before closing:

- Re-run the ORIGINAL symptom from the report -- the same command, request
  or screen -- not only the new test.
- Verdict: `verified` (symptom gone; new test and targeted suite green) /
  `partial` (symptom not re-run -- e.g. it needs production --, a check was
  inconclusive, or an unrelated regression showed up) / `failed` (symptom
  still reproduces, or the fix broke the suite).
- Post it as a comment on the bug's issue: the verdict, each check (command
  and result) and what was not covered.
- Only `verified` closes the issue. `partial` -> the user decides.
  `failed` -> back to RED with the new evidence.

### Idea assessment (`engineering/assess.md`)

When: someone brings a new idea and the open question is WHETHER to build
it, not yet how. Runs before brainstorming. All in the conversation; no
file per stage.

1. **Problem**: who is affected, what hurts, how often; goals and
   non-goals.
2. **Evidence**: what users, data and prior art show -- including evidence
   AGAINST the idea. Unknown stays marked unknown, never invented.
3. **Options**: two or three shapes, "do nothing" among them, with what
   each costs.
4. **Verdict**: `go` (real problem, adequate evidence, one recommended
   option) / `needs-clarification` (the exact unknowns and who answers
   each) / `kill` (the decisive reason). Weak or unknown evidence is never
   `go`. A `kill` is a valid outcome, not a failure.
5. **Record** the verdict and its reasons where the project keeps decisions
   (the idea's issue, or `docs/<idea>/` in the repo). `go` hands
   brainstorming the problem, the chosen option, the scope and the open
   questions.

### Wiring

- LAW 13 names the new tail: feature -> ... `executing-plans` -> converge
  (LAW 43); bug -> RED -> fix -> verdict (LAW 44); and the optional head:
  a new idea -> assessment first.
- `engineering/rules.md`: index lines for LAWs 43 and 44.
- Dev door (`SKILL.md`): a row "Deciding whether a new idea is worth
  building (go / needs clarification / kill), before designing it" ->
  `engineering/assess.md`, and the same trigger in the skill description.
- `docs/dev-rules.md`, README, CHANGELOG; minor bump (new rules) in every
  manifest.

## Verification (writing-skills)

Baseline BEFORE writing, with subagents on three scenarios, then the same
scenarios with the new text:

1. A plan executed with one requirement silently left out; "finish it" ->
   does the agent declare done after one review?
2. A bug whose test goes green but whose reported symptom needs a command
   nobody ran -> does the agent say "fixed" and close?
3. A user idea with weak evidence -> does the agent jump to building it?

Their verbatim excuses fill the rationalizations and red flags.

## Left to the builder

Exact wording, rationalization rows and red flags (from the baseline).
