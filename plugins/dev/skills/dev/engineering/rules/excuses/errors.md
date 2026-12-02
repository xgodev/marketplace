# Errors -- excuses and red flags

Companion of `../errors.md`: the LAWs are there.

## Rationalizations -- and the reality

Populated from real subagent output under combined time + sunk-cost +
authority + exhaustion pressure (RED phase). If you catch yourself forming
one of these, you are about to violate a rule. Stop.

| Excuse (verbatim pattern) | Reality |
|---|---|
| "The checker is being conservative, suppressing it here is obviously fine" | "Obviously" is exactly what the missing written invariant was supposed to prove (LAW 16). An unaudited safety promise moves the defect from compile error to production heisenbug. |
| "Logging the error to stderr here IS handling it" | A deep layer printing to stderr is unstructured noise the caller cannot act on (LAW 18). Return the typed error; the edge decides presentation. |
| "Declare `ErrNotFound`/`ErrAlreadyExists` beside the contract, simple like the stdlib" | The baseline agent did exactly this on a framework that already classifies. A parallel error set duplicates the framework's model and drifts from it (LAW 7). Return the framework's kind; callers test it with the framework's predicate. |

## Red Flags -- STOP

First-person thoughts that mean you are mid-violation. Each maps to the rule it breaks. If you think it, stop and do the rule instead.

- "I'll fall back to a default so it doesn't error" -> LAW 4 (no silent
  masking).
- "Suppress the checker, it is just being strict" -> LAW 16 (write the
  invariant or you have an unaudited safety promise).
- "I'll put the errors this contract promises in their own file" ->
  LAW 7 (the framework's kinds are the promise; declare one only when no
  kind fits, and register it).
- "Discard the error and keep going, it can't really happen" -> LAW 18
  (discards carry a written reason; errors that "can't happen" are the
  ones that do).
