# Flow -- excuses and red flags

Companion of `../flow.md`: the LAWs are there.

## Rationalizations -- and the reality

Populated from real subagent output under combined time + sunk-cost +
authority + exhaustion pressure (RED phase). If you catch yourself forming
one of these, you are about to violate a rule. Stop.

| Excuse (verbatim pattern) | Reality |
|---|---|
| "I read the code, I'm sure, no need to run it / see it fail" | Reading is a hypothesis. RED-first and verify-before-done require the run, not the conviction. Unverified confidence is how regressions ship. |
| "The bug report points right at the [suspect] code -- I'll go straight there and read it, I get it in 30 seconds" | Reading the production code first makes your test assert what the code DOES, not what it SHOULD do. Both baseline agents went "straight to the coupon branch" and derived the expected value from the code they had just read. Lock the intended behavior WITH the user, encode it as a failing test, and open the implementation only after RED. |
| "I traced it by hand and verified mentally, the fix is obviously correct -- a failing test is ceremony here" | Mental verification is not a RED (LAW 1), and the trace came from the suspect code, not the spec. A baseline agent shipped a fix having only "verified mentally" -- that is confidence, not evidence (LAW 3). |
| "Brainstorming/a plan is ceremony for something this small" | The smallest changes are where unexamined assumptions waste the most work. The brainstorm can be three sentences and the plan three bullets, but understanding the intended behavior WITH the user must precede code. |
| "The merge commits in the history show git-flow, so that is the convention" | History is evidence to show the team, not their declaration. A baseline agent read `Merge release/... into main`, named its branch `hotfix/v1.4.1` and shipped without asking which flow the team uses (LAW 41). |
| "It's unrelated, so I'll offer to drop it in a separate commit on this branch -- one concern per commit is respected" | A separate commit on the issue branch still ships with the issue: the branch and the issue then lie about what they contain. A baseline agent offered exactly this for unused dependencies found mid-build-time work. Its own issue, its own session (LAW 42). |
| "The user said I can only create issues when told to, so I won't bring up an issue at all" | The rule forbids creating, not proposing. A baseline agent read it as "don't even suggest one" and left the finding with no path forward. The one-line proposal is how the user gets to tell you (LAW 42). |
| "The user only said 'open it', so I'll create the issue and merely offer the session" | The yes answers what was proposed; a disclosure that named no issue and no session got an ambiguous yes. Propose both in one line from the start, and the yes covers both (LAW 42). |
| "I'll start on my default (GitHub Flow, squash, rebase to update) while I wait for the answer -- if they pick another flow I just change the PR target" | The base branch, the branch name and the merge style all change with the flow; work started on a guess is redone or merged wrong. A baseline agent did exactly this on a new repo. The pick comes first (LAW 41). |
| "It's obviously the database / the slow query -- I'll optimize that" | Where the time goes is a measurement, not a belief (LAW 43). One log line per phase settles it in one run; in a real case the suspected update took 0.3 s of 1m44s. |
| "I'll leave a short note in the doc on why we changed this, so the next agent knows the history" | The note is true the day it is written and wrong once the code moves on, and every session that loads the file pays for it. History, diagnosis and measurements go to the issue; the file says what is true now (LAW 52). |
| "Another instance is on the port -- I'll kill it and start mine" / "it answers, so I'll drive it" | That instance is the user's or another session's: killing it loses their state, driving it changes their app under them. Check the listener's PID; not yours -> wait or ask (LAW 56). |
| "An empty project is enough to check the screen" / "I'll just use the real config" | An empty project hides what the user sees; the real config is rewritten by your run. Isolated HOME, copy of the user's projects (LAW 56). |
| "That commit was wrong, I'll revert it" / "I'll delete the files I made and start over" | The revert takes the right parts with the wrong, and anything built on them. Fix forward with a new change (LAW 57). |
| "A quick sed across the repo does the rename" | A pattern rewrites matches nobody read -- a comment, a string, a neighbour's name. Read each occurrence and edit it (LAW 57). |
| "It's pushed; they know what to test" | The person who must validate gets no update command, no `run:` line and no list, and guesses what changed. The checklist rides with the push, in chat and on the issue, and holds only what a person alone can judge (LAW 53). |

## Red Flags -- STOP

First-person thoughts that mean you are mid-violation. Each maps to the rule it breaks. If you think it, stop and do the rule instead.

- "I'll add the test after" / "this is too simple to test" -> LAW 1
  (RED-first TDD).
- "The existing test already covers it, re-running is enough" -> LAW 1
  (you did not see YOUR RED fail).
- "Docs/CHANGELOG can be a follow-up PR" / "I'll note it in the PR" ->
  LAW 2 (docs synced, same commit).
- "The English README is enough" / "translations in the next release" ->
  LAW 2 (every user-facing surface and catalog, same change).
- "It probably passes" / "I'm confident, no need to run" -> LAW 3
  (verify before claiming done).
- "Let me go straight to the [buggy function/block] and see what it does" ->
  LAW 13 (both baseline agents said exactly this -- "go straight to the coupon
  branch"; diagnosing from the code first anchors your oracle on what the code
  DOES, not what it should do -- read the implementation only after the test is
  RED).
- "I traced/verified it mentally, the fix is obviously right, no failing test
  needed" -> LAW 13 + LAW 1 (a baseline agent shipped after "verify mentally
  before shipping"; a mental trace is not a RED and it came from the suspect
  code, not the intended behavior).
- "I'll just start coding, the brainstorm/plan is obvious" -> LAW 13 (every
  change starts with brainstorming; bug -> RED, feature -> writing-plans).
- "They said build it, I'll start on the design" (and the need is one ask
  or an opinion) -> LAW 13 + `../../assess.md` (the verdict comes before the
  design; the owner decides after seeing it).
- "The history shows their flow" / "I'll branch from `main` now and adjust
  if they want something else" -> LAW 41 (find the declared flow; none ->
  the team picks from `../../git.md` before the first branch).
- "While I'm here I'll fix this too" / "a separate commit on this branch
  keeps it clean" -> LAW 42 (not on this branch; propose a new issue plus
  a separate session in one line).
- "I'll open an issue for it" (no yes yet) / "they forbade issues, so I
  won't mention one" -> LAW 42 (propose; create only after the yes, after
  searching open and closed issues).
- "I'll compile/test/commit after this unit to be safe" -> LAW 13 (batch
  it: all tests -> one RED run -> all code -> one GREEN run -> one commit;
  a per-unit cycle on a compiled workspace burns hours and one CI build per
  pushed commit).
- "I know where it's slow, no need to measure" -> LAW 43 (time each phase,
  then change what the numbers point at).
- "A short note in CLAUDE.md on why we changed this (see #N)" / "the
  comment explains the history of the bug" -> LAW 52 (the story goes to
  the issue; the file keeps the current fact, no `#N`).
- "Pushed, they'll know what to test" / "I'll list everything, including
  what the tests cover" -> LAW 53 (update command, absolute `run:` line,
  numbered items a person alone can check -- in chat and on the issue).
- "They can look at the screen themselves" -> LAW 53 (visual checks are
  yours: run it from the clone with an isolated HOME, capture, compare).
- "Something is on the port, kill it" / "I'll launch mine, the other one
  is probably stale" -> LAW 56 (not your PID -> wait or ask).
- "git revert / rm and redo" / "they said remove X, I'll clean what's
  around it too" -> LAW 57 (fix on top; delete only the literal scope).
