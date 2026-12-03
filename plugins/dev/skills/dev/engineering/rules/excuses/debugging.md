# Debugging -- excuses and red flags

Companion of `../debugging.md`: the LAWs are there.

## Rationalizations -- and the reality

Populated from real debugging sessions that burned hours on guesses. If
you catch yourself forming one of these, you are about to violate a rule.
Stop.

| Excuse (verbatim pattern) | Reality |
|---|---|
| "The first idea was wrong, but now I'm sure it's this other thing" | LAW 44. A second guess after a wrong one is still a guess. Measure the value at runtime before the next theory. |
| "The level/count/timing is probably around X" | LAW 44. A runtime value you did not read is not a fact. Say "not measured yet" and measure it. |
| "Let me read the code a bit more before grabbing anything" | LAW 45. The fault is happening now and may not come back. Capture the dump, logs and files first; read afterwards. |
| "Restarting will at least unblock the user" | LAW 45 + LAW 48. Capture first. Then the restart is a stopgap, not a fix, and the issue stays open. |
| "I'll just check the obvious causes again quickly" | LAW 46. Check the issue first: a cause marked REFUTED is not retested without new evidence. |
| "I found a real defect in this code, that must be it" | LAW 47. A real defect is not proof it causes the symptom. Only a test that reproduces the measured symptom proves the fix. |
| "After the rebuild it works, so it's fixed" | LAW 48. A rebuild that cures the fault erased its cause. Say the cause is not found. |
| "Can you listen/look and tell me if it's better now?" | LAW 49. Reduce it to a property a test asserts. The human checks taste, not regressions. |
| "It broke right after my change, so my change broke it" | LAW 50. Timing is not evidence. Check the other running sessions, test binaries and file mtimes first. |
| "One print in the callback, just to see the value" | LAW 51. A print on a real-time thread allocates, locks and does I/O -- it changes the timing you are debugging. Use an atomic counter read from outside. |

## Red Flags -- STOP

First-person thoughts that mean you are mid-violation. Each maps to the
rule it breaks. If you think it, stop and do the rule instead.

- "It's probably X -- no, then it's probably Y" -> LAW 44 (measure
  after the first wrong hypothesis).
- "The value should be about..." -> LAW 44 (state only what you read).
- "It's happening right now, let me look at the code" -> LAW 45 (capture
  the state first).
- "This intermittent thing again; I'll wait for it to show up" -> LAW 45
  (start a rolling recorder).
- "Let me re-check that cause from yesterday" -> LAW 46 (REFUTED stays
  refuted without new evidence).
- "I'll keep the findings in my head / this session" -> LAW 46 (record
  each hypothesis on the issue).
- "The test proves the defect exists, so the bug is fixed" -> LAW 47 (the
  test must reproduce the measured symptom).
- "A restart fixed it, closing" -> LAW 48 (a cure is not a fix).
- "Ask the user to listen to it / look at it" -> LAW 49 (a test asserts).
- "It worked yesterday, so my last change broke it" -> LAW 50 (rule out
  other sessions and processes first).
- "Just a quick log inside the audio callback" -> LAW 51 (atomic
  counters, read from outside).
