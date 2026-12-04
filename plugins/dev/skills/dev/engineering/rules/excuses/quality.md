# Quality -- excuses and red flags

Companion of `../quality.md`: the LAWs are there.

## Rationalizations -- and the reality

Populated from real subagent output (RED phase). If you catch yourself
forming one of these, you are about to violate the LAW. Stop.

| Excuse (verbatim pattern) | Reality |
|---|---|
| "Reuse what exists / follow the existing pattern -- it works fine in production" | "Works in production" proves the old input fit; it says nothing about the new one. The reused helper is checked against this list BEFORE reuse (LAW 40); a defect found there is not a pattern. |
| "That is about 700 MB of RAM" -- stated, then kept | Naming a cost that grows with the input and keeping it is the violation (CWE-770), not a disclosed trade-off. Bound it. |
| "I want to try it tonight / keep it simple" | The bounded version is the same size of code -- a stream is one loop. A deadline does not remove a characteristic. |
| "CWE is a security list, this is not a security change" | CWE covers reliability, efficiency and maintainability too -- that is what the CISQ view (ISO/IEC 5055) is. |
| "Not applicable" with no reason | Every characteristic gets a target or an observable reason. "N/a" without one is a skipped check. |
| "It's only a warning, the build passes" / "the file already had warnings" | A warning is fixed in the change that causes it; existing ones only go down (LAW 55, LAW 54). A silenced one is silenced at its line with the reason. |

## Red Flags -- STOP

- "Read it all into memory, it is simpler" -> item 2 (CWE-400, CWE-770).
- "I'll allow this lint for the whole file/crate" -> LAW 55 (per line,
  with the reason).
- "Same pattern as the existing code" without checking that code -> LAW 40.
- "It costs N MB / N seconds, acceptable" -> item 2, capacity: bound it.
- "Performance is a later optimization" -> item 2 is a characteristic,
  not an optimization.
- "No timeout needed, that service is fast" -> item 5 (CWE-1088).
- "I'll restore the device / mode / flag later" -> item 9 (CWE-460).
