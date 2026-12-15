# DDD -- excuses and red flags

Companion of `../ddd.md`: the LAWs are there.

## Rationalizations -- and the reality

| Excuse (verbatim pattern) | Reality |
|---|---|
| "DDD is overkill for a CRUD this small" | The building blocks cost a few lines when the model is small; the anemic model they prevent costs a rewrite when the rules arrive. A real CRUD with no rule still names things in the domain's words (LAW 59) and keeps its layers (LAW 20). |
| "A float/string is enough for the price / status, a type is ceremony" | The primitive carries no rule, so every caller re-validates it, differently. A Value Object validates once, at construction (LAW 61). |
| "I'll just set the field from the handler, the entity has a setter" | The invariant now lives in one caller and is missing from the others. Every change goes through the aggregate root, which checks it (LAW 62). |
| "Saving both aggregates in one transaction is simpler" | It couples two consistency boundaries and their locks. One aggregate per transaction; the other follows a Domain Event (LAW 62, LAW 66). |
| "A generic repository `<T>` with `find(query)` saves code" | It leaks the store's query language into the Domain and serves non-roots. One repository per aggregate root, methods in the Ubiquitous Language (LAW 63). |
| "Their DTO already has the fields, I'll use it in the domain" | Their model now shapes ours and every change on their side breaks our core. Translate at an Anticorruption Layer (LAW 68). |
| "I'll put the logic in a service, entities are just data" | That is the anemic model. A rule that belongs to an entity lives in the entity; a Domain Service is only for an operation that belongs to none (LAW 65). |
| "Folders `models/`, `services/`, `repositories/` keep it organized" | Grouping by technical kind scatters one concept across folders and hides the model. Modules are domain concepts (LAW 70). |
| "The glossary is documentation, I'll update it later" | A term in code and not in the glossary is a second language. Same commit (LAW 59, LAW 2). |
| "It obviously follows DDD, a proof is bureaucracy" | "Obviously" is the claim this group exists to stop. File:line per LAW, or it is not delivered (LAW 71). |

## Red Flags -- STOP

- "I'll call it `XManager` / `XHelper` / `XData`." -> LAW 59; find the domain word.
- "I'll import that context's entity, it's the same thing." -> LAW 60; it is the same word with another meaning; use its contract and translate.
- "`price: f64` is fine." -> LAW 61; a Value Object.
- "I'll reach the child entity directly." -> LAW 62; through the root.
- "The domain can call the DB client here." -> LAW 63; repository interface in Domain, implementation in Infrastructure.
- "I'll return a half-filled object and fill it later." -> LAW 64; a Factory returns valid or fails.
- "This getter also updates a counter." -> LAW 67; queries have no side effect.
- "I'll use the vendor's types in the use case." -> LAW 68; Anticorruption Layer.
- "Done -- follows DDD." with no file:line -> LAW 71.
