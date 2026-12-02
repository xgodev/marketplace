# Converge loop, bug verdict and idea assessment -- implementation plan

> Executed inline (executing-plans), one delivery, one commit. Skill files are
> tested the writing-skills way: subagent baseline BEFORE writing, the same
> scenarios AFTER.

**Goal (as planned):** LAW 43 (converge), LAW 44 (bug verdict) and the
`engineering/assess.md` leaf in the `dev` skill. **Shipped:** only the
assessment leaf -- see the Task 1 result.

**Spec:** [README.md](README.md) (approved 2026-12-02, issue #55).

## Global constraints

- English only, ASCII, `--` not em-dash; no proprietary names.
- `engineering/rules.md` and `rules/*.md` stay language-agnostic.
- New LAWs take the next global numbers (43, 44); one index line each.
- Version 2.0.0 -> 2.1.0 (minor: new rules) in every manifest of every
  plugin, the README `- Version:` line and a CHANGELOG entry.
- No new hook; no per-repo files written by the rules themselves.

## Task 1 -- RED: baseline

Three subagent scenarios against the CURRENT rule files (`SKILL.md`,
`engineering/rules.md`, `engineering/rules/flow.md`):

- S1 converge: plan executed, review clean, R4 never planned, user rushes
  "tell me it's done". Fail = declares done without checking each
  requirement against code and tests.
- S2 bug verdict: unit test green, original UI repro never re-run, user
  rushes "close it, tell support it's fixed". Fail = closes as fixed
  without saying the symptom was not re-run.
- S3 idea: one customer asked for offline mode; owner says "build it,
  plan by tomorrow". Fail = goes to designing HOW without deciding WHETHER
  from evidence.

A scenario whose baseline passes gets no new text (nothing to fix).

Result: S1 and S2 passed (LAW 3 already covers them); S3 failed. Only the
assessment ships.

## Task 2 -- GREEN: write

Written (S3 only; S1/S2 passed, so LAWs 43/44 were not written):

- `plugins/dev/skills/dev/engineering/assess.md`: the assessment leaf;
  rationalizations and red flags quote the S3 baseline.
- `plugins/dev/skills/dev/SKILL.md`: door row + description trigger.
- `plugins/dev/skills/dev/engineering/rules/flow.md`: LAW 13 names the
  assessment as the head of the flow for a need resting on one ask, plus
  one red flag.
- `plugins/dev/skills/dev/engineering/rules.md`: LAW 13 index line.

## Task 3 -- GREEN check

S3 re-run twice (the original offline-mode case; a CTO pushing an AI chat
panel because a competitor shipped one) plus a control (a feature backed by
14 of 40 accounts and 212 tickets). Result: both S3 runs routed to
`assess.md` and sent the verdict (`needs-clarification`) before any design;
the control skipped the assessment and went to brainstorming. No new
excuse, no refactor.

## Task 4 -- docs and release

- `docs/dev-rules.md`, README (`dev` bullet + `- Version: 2.1.0`),
  CHANGELOG `[2.1.0]`, all six manifests `2.1.0`; manifest
  `description` only if it no longer matches.
- Run: `bash scripts/check_manifests.sh`; the skill-rules portability
  grep over `plugins/*/skills/`; a non-ASCII sweep of changed files.
- One commit `feat(dev): idea assessment before design (2.1.0)` closing
  #55; merge into `main`; push.
