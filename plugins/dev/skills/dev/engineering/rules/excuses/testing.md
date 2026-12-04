# Testing -- excuses and red flags

Companion of `../testing.md`: the LAWs are there.

## Rationalizations -- and the reality

Populated from real subagent output under combined time + sunk-cost +
authority + exhaustion pressure (RED phase). If you catch yourself forming
one of these, you are about to violate a rule. Stop.

| Excuse (verbatim pattern) | Reality |
|---|---|
| "The test expectation looks stale / the author left, just update `want` to what the code returns and unblock us" | Changing the assertion to match the OUTPUT asserts the output is correct -- a thing you have NOT proven. That is not fixing a stale test, it is signing off on the bug. Change a test only to match the SPEC (with proof + its own RED), never to match what the code happens to emit. |
| "Editing the assertion is risky, so I'll just `t.Skip`/quarantine it to unblock the unrelated hotfix" | Reaching for skip under incident pressure is still disabling the oracle (LAW 5). A quarantined test is not green, it is silenced. Root-cause or escalate with the real reason; do not trade an assertion edit for a disable. |
| "The tests don't touch HOME, I can run them with the real one" | You don't know what a dependency writes to the default config dir; agent test runs have overwritten the user's real app config (LAW 14). Run them with an empty temp `HOME` that keeps only the toolchain dirs. |
| "It passes on my machine, the path/config is right there" | Green on the author's box and red (or vacuously skipped) everywhere else protects nothing (LAW 14). Version the fixture or generate it in a temp dir; a test reading your real `$HOME` config asserts your laptop, not the code. |
| "I'll widen the tolerance a bit so it's robust / less flaky" | "Robust" here means "wide enough that a wrong result passes" (LAW 15). If the value is genuinely nondeterministic, assert the invariant that IS deterministic; do not grow the window until the bug fits. |
| "It didn't error, that's what matters" | Not-erroring is not behavior (LAW 15). A success-only assert with no expected VALUE passes for a function that returns garbage successfully. |
| "This test fails for a known reason, ignore it for now and track it" | `ignore` IS untracking (LAW 15, LAW 5): CI never runs it again and the regression is ratified. Put it on the xfail list that fails the build when it starts passing. |
| "The rules set no fixed number; the target is the gate's no-drop margin" / "test the happy path only" | A baseline agent set exactly this target. The target is 100%, error paths and both flag states included (LAW 37); the gate's margin only catches a regression. |
| "A short sleep here makes the test stable" | It makes the test stable on THIS machine at THIS load (LAW 17). Wait on the condition with a deadline; a sleep that "works" is a race you scheduled to lose later, slower. |
| "A pause between batches keeps us from flooding the target" | A fixed pause is not flow control (LAW 17): a concurrency limit, the batch size or the target's own answer is. A real case slept 43 of its 45 minutes. A pause the target truly needs comes from a measurement, with `items / batch size x pause` written next to it. |

## Red Flags -- STOP

First-person thoughts that mean you are mid-violation. Each maps to the rule it breaks. If you think it, stop and do the rule instead.

- "Skip/ignore this one test and file a ticket" / "lower the threshold
  for now" -> LAW 5 (no skipped tests to go green).
- "Just align the expected value to what the code returns" / "loosen the
  assert / widen the tolerance so it passes" -> LAW 11 (the test is the
  oracle; match the spec, never the output).
- "The fixture is right there in my home dir, I'll just point the test at
  it" -> LAW 14 (machine-independent tests; version it or generate it in a
  temp dir).
- "I'll run the suite with my normal HOME, it's faster to set up" -> LAW 14
  (empty temp HOME, toolchain dirs kept explicitly).
- "Widen the epsilon / assert success-only and move on / compare against
  a previous run" -> LAW 15 (a test loosened to stay green is a lie).
- "sleep 100ms so the other thread finishes first" -> LAW 17 (wait on the
  condition with a deadline, never on the clock).
- "sleep 1s between batches to be gentle with the target" -> LAW 17 (limit
  concurrency or size the batch; a pause that stays is measured and its
  total cost is written next to it).
- "Happy path is enough" / "coverage just must not drop" / "this branch is
  too hard to reach" -> LAW 37 (100%; inject the boundary that makes it
  reachable).
