# Architecture -- excuses and red flags

Companion of `../architecture.md`: the LAWs are there.

## Rationalizations -- and the reality

Populated from real subagent output under combined time + sunk-cost +
authority + exhaustion pressure (RED phase). If you catch yourself forming
one of these, you are about to violate a rule. Stop.

| Excuse (verbatim pattern) | Reality |
|---|---|
| "DDD / clean architecture is too much for this small thing" / "the domain can import this client, it's just convenience" | The cost of layering when it is small is tiny; the cost of pulling apart a domain that imported an HTTP client three months later is huge. One inward arrow is how the boundary dies (LAW 20). |
| "Concurrency now is premature optimization / speculation; volume today buys nothing measurable" | Concurrency is not an optimization, it is the execution model (LAW 12). A serial architecture hard-codes an assumption every later component depends on; undoing it is a rewrite. Design parallel-safe now and ship concurrent now; tune N, never retrofit the model. |
| "I'll make it concurrency-READY but default to 1 worker; raising it later is a config change, not a redesign" | The path that is not the default is the path that is never run, never tested, and rots. A pool defaulted to 1 is a serial system wearing a config costume. Ship N > 1 so the exercised path IS the concurrent path; tune DOWN to 1 only for a stated, real constraint. |
| "Concurrency adds untested failure modes (races, interleaving); sequential is safer" | Those failure modes already exist as latent defects -- shared mutable state, non-idempotent writes -- merely hidden by serial luck. Running concurrent from day one surfaces them while the system is small and cheap to fix; serial-by-default ships them. |
| "One package per feature (domain + adapter + handler + wiring) keeps it simple; the use case already depends on interfaces" | A baseline agent shipped exactly this. Interfaces inside one package are not layers: the next change edits the adapter and the handler in the same unit, and the package imports the driver and the transport (LAW 20). Separate units per layer. |
| "Returning the concrete type is idiomatic / simpler" | The caller now names the implementation, so swapping it (another datastore, a remote client) edits every caller (LAW 22). Hand back the contract. |
| "One repository can serve both collections, it's the same feature" | Two entities, two responsibilities, two repositories (LAW 24). A repository that grows a second entity becomes the god file. |
| "I'll read the env var here and hardcode the timeout; swap in the real config loader later" | Both baseline agents did this. The literal ships; operators cannot see or change it (LAW 25). Register the key with its default now, next to its owner. |
| "Copy the service over unchanged, implementation beside its interface" | The day it goes remote, the implementation's package is also the contract's package and every caller is coupled to it (LAW 22). Contract alone; each implementation in its own package. |
| "Go only: the team already has the Go leaf and the framework" | A baseline agent chose the language this way and never asked. Habit weighs in; the workload decides, and the user hears the choice and its reason before the first file (LAW 31). |
| "Cassandra for writes, Redis for reads, a search engine for search" -- decided, then straight to the datastores | The baseline picked the right stores and still skipped the step: the store is PROPOSED to the user before the datastore is written (LAW 32). |
| "The framework has no component for this protocol, so pull in a standalone SDK -- library before custom" | Library-before-custom is about not hand-writing what exists; it does not license leaving the framework. Write it as an extension in the framework's idiom and contribute it when the framework is yours (LAW 30). |
| "No time for metrics or tracing; skipping them breaks no rule" | A baseline agent said exactly this and wired nothing. Every door and every dependency call is traced and measured from the first commit (LAW 35); the deadline does not change what operators need at 3 a.m. |
| "The event publishing is always on, we'll never turn it off" | Every capability has its flag (LAW 36). The day the broker is down, the flag is the difference between a config change and an emergency deploy. |
| "The team said Kafka, so I wire Kafka" | When the user named the broker, that is the choice. When nobody did, the broker is PROPOSED with its reason before the publisher is written (LAW 34). |
| "Run REST, gRPC and MCP in the same process, always on" | A protocol nobody can switch off is a fixed deployment shape. Each adapter is enabled by config (LAW 33, LAW 25). |
| "Validating the token / retrying in code is safer than trusting the mesh" | Two layers doing the same job disagree on the edge cases and double the retries (LAW 19). Configure it on the platform; code only what the platform cannot do. |
| "It's just a button, the callback can change the state directly" | Then the other doors cannot do it, and the rule lives where no test reaches without a window. The callback dispatches the command every door shares (LAW 33). |
| "Opening this panel / formatting this percentage is logic, so it goes in a use case or the entity" | Logic is not the test; another client of the domain needing it is. No API, batch job or other UI ever asks whether a panel is open, so it is presentation logic and stays in the User Interface; moving it out is the defect the other way round (LAW 58). |
| "This device always runs at 48 kHz / this model needs a special case" | The device negotiates the value and the host reports the names; a hardcoded value or a name match breaks on the next device (LAW 21). The specific device belongs in test data. |

## Red Flags -- STOP

First-person thoughts that mean you are mid-violation. Each maps to the rule it breaks. If you think it, stop and do the rule instead.

- "A simple for-loop over the items is enough for now" / "single-threaded
  is simpler to reason about" -> LAW 12 (concurrency is a premise; a
  serial loop over independent items is a design defect).
- "I'll default the workers to 1 and we can raise it later" -> LAW 12
  (the non-default path is never exercised; ship concurrent by default).
- "Concurrency would be speculative at this volume" -> LAW 12 (it is the
  execution model, not a tuning knob; retrofitting it is a rewrite).
- "I'll write the auth/retry/TLS middleware myself" -> LAW 19 (propose the
  platform to the user first).
- "This feature package can hold the handler, the use case and the adapter"
  -> LAW 20 (three layers, separate units).
- "Import the vendor's tracer/client directly, it's what prod uses" -> LAW 21.
- "Put the implementation next to the interface" / "return the concrete
  type" -> LAW 22.
- "I'll construct the client inside the service" / "a package-level
  singleton is fine" -> LAW 23 (the container wires it).
- "Add a second public method to this handler/service" -> LAW 24 (new unit).
- "Hardcode it, nobody will change it" / "read the env var right here" ->
  LAW 25 (registered key, default next to the owner).
- "Keep it in a map in memory, it's only one instance" -> LAW 26.
- "Kill on SIGTERM, the orchestrator restarts it" -> LAW 27 (drain first).
- "Write the handler first, document the API after" -> LAW 28.
- "I'll make up a folder structure that fits this repo" / "`src/` is
  fine here" -> LAW 29 (the ecosystem's standard layout).
- "The framework is heavy; plain libraries are lighter" / "a small
  internal framework of our own" -> LAW 30.
- "Use the language I'm fastest in" / "one language for the whole stack is
  simpler" -> LAW 31 (workload decides; propose it).
- "The relational database can do everything" / "search straight from the
  primary store" / "the index is the data" -> LAW 32.
- "REST is all we need" / "put the logic in the handler" / "a separate
  service for the agent tool" -> LAW 33 (one service, many adapters).
- "Call the broker client straight from the service" / "Kafka is fine,
  nobody asked" -> LAW 34 (publisher contract; broker proposed).
- "Metrics and tracing can come later" -> LAW 35 (observable by default).
- "This one is always on, no flag needed" -> LAW 36 (every capability has
  its flag).
- "if name contains <model>" / a sample rate or buffer size as a literal
  -> LAW 21 (names and values come from the device at runtime).
- "The GUI can do this one, the other doors later" -> LAW 33 (one command
  for every door).
- "I'll move this hover / panel / column toggle into the domain to keep
  the view pure" -> LAW 58 (presentation logic stays in the User
  Interface).
- "The view can just compute the discount / the status here" -> LAW 58
  (a business rule lives in the Domain layer).
- "The domain can just call this driver/HTTP/env directly" / "clean
  architecture is over-engineering for this size" -> LAW 20.
