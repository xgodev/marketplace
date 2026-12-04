# Design -- excuses and red flags

Companion of `../design.md`: the LAWs are there.

## Rationalizations -- and the reality

Populated from real subagent output under combined time + sunk-cost +
authority + exhaustion pressure (RED phase). If you catch yourself forming
one of these, you are about to violate a rule. Stop.

| Excuse (verbatim pattern) | Reality |
|---|---|
| "An unknown external caller might break, so keep the alias / commented code" | An unknown caller is a reason to grep, not to keep trash. Find the callers or confirm none; do not preserve dead code on a guess. |
| "It's just one literal / one duplicate, DRY can wait" | The second copy is born exactly here. One place now, before the third copy makes it expensive. |
| "Building it ourselves is faster than learning the lib" | "Faster" here means today, alone. The lib has tests, docs, maintenance; the bespoke copy has none of those. Adopt the lib, or write down a real reason it cannot be used. |
| "Adding a dependency is bloat / scope creep" | A small, well-maintained dep that removes N lines of bespoke logic is the opposite of bloat. Treat the choice as a trade-off (size, surface, maintenance), not a reflex. |
| "I'll add tests later, the design is fine" | Untestable design is a defect surfacing now. If you cannot test it without infra, the structure is wrong -- fix the structure, not the test plan. |
| "The code is self-documenting, skip comments" / "a name that needs a comment is the wrong name" | A baseline agent found the Naming line read as backing exactly this. Naming governs names; a contract doc says what no name can -- error kinds, side effects, partial failure, invariants (LAW 38). |
| "Docs and diagrams are a follow-up, nobody reads them anyway" / "no rule names diagrams, so the new flow needs none" | The next reader is an agent that codes against the doc and the diagram as written. A new flow gets its diagram, a changed flow its updated one, in the same commit (LAWs 2, 39). |
| "Splitting into more files is over-engineering for this size" | Small units are not for aesthetics; they are how multiple agents/devs work in parallel without stepping on each other. A god file is a serialization point. |
| "I split the god file by moving the big function into its own module" | Relocating a monolith does not decompose it -- the line count moved, the complexity did not (One Responsibility Per File). Extract cohesive named parts, each testable on its own. |
| "The package I changed builds, so the split is done" | A moved shared symbol still resolves locally while a consumer in another package breaks (Safe Refactoring). Build and test the whole project. |
| "I moved it; callers can update their imports later" | A changed public path is a breaking change now (Safe Refactoring). Fix every caller in the repository in this commit; a re-export stays only as the module's public face or for consumers outside the repository. |
| "Tests pass and it builds, so the split is fine" | A move by line range can drop the test-only gate and ship test code in the production build with no error (Safe Refactoring). Check that every test module is still gated. |
| "It's related, I'll add it at the end of this file and widen the header to 'X and Y'" | A header that needs "and" is two files (One Responsibility Per File). The new responsibility gets its own file with its own one-sentence header. |
| "This file is already over the cap, a few more lines won't matter -- I'll raise its baseline" | The baseline only goes down (LAW 54). Growth of a debt file fails; split it first, then add. |

## Red Flags -- STOP

First-person thoughts that mean you are mid-violation. Each maps to the rule it breaks. If you think it, stop and do the rule instead.

- "I'll just infer it from the name/prefix/id" -> Data Ownership.
- "Adding this case means editing those other files too, fine" -> Zero
  Coupling.
- "It's only one literal in the comparison" -> Single Source of Truth.
- "Leave the old alias / commented block just in case" -> No Trash.
- "I'll just code it, the lib is overkill" -> Library before custom.
- "I'll add the dependency once it grows" -> "once it grows" is a session
  that ends with bespoke code; choose now.
- "I'll write the test once I get it working" -> Testable design (and LAW
  1). If you cannot test it without infra, the design is wrong.
- "One big file is fine for now" -> Small units / parallel-safe. A god
  file is a merge-conflict serialization point.
- "The name says it all, no doc comment" -> LAW 38 (the contract: kinds,
  side effects, invariants).
- "I'll draw the diagram after the PR" / "the old diagram is close
  enough" -> LAW 39 (the diagram moves with the code).
- "I'll move this function to its own file, that fixes the size" -> One
  Responsibility Per File (extract named parts; relocating splits
  nothing).
- "Build just the package I touched, it's faster" -> Safe Refactoring (a
  shared or exported symbol is verified across the whole project).
- "I'll cut the end of the file by line range" -> Safe Refactoring (check
  that the test-only gate came along and test code stays out of the
  production build).
- "I'll add this file to the baseline list" / "bump its baseline, it grew
  for a good reason" -> LAW 54 (nothing joins the list; baselines only
  go down).
