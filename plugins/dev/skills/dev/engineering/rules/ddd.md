# DDD -- the domain model (Domain-Driven Design)

A group of `../rules.md` (the index -- read it first). LAW numbers are
global; the language leaves cite them. Each rule binds with no
time-pressure, authority, or sunk-cost exception.

Source: Eric Evans, *Domain-Driven Design Reference: Definitions and
Pattern Summaries* (Domain Language, Inc., 2015), licensed CC BY 4.0
(https://creativecommons.org/licenses/by/4.0/). The pattern names below
are Evans'; the LAWs are this plugin's reading of them as rules. LAW 20
(layers point inward) and LAW 58 (User Interface and Domain apart) are
Evans' Layered Architecture and stay in `architecture.md`.

Open this group for any change that adds or changes a business rule, a
domain type, a module of the Domain layer, a repository, or an
integration with another system.

## What is checked by a machine and what is reviewed

The quality gate's `architecture` check (`xgodev/quality-gate`,
`docs/architecture/README.md`) fails the change on what a parser can see:
an outward-pointing import between layers (LAW 20), an inner layer
importing an outer layer's package, a framework in the Domain layer, a
technical name (`manager`, `helper`, `processor`) in the Domain (LAW 59).
The `dev` plugin runs it on every `git commit`. The rest of this group is
judgment: LAW 71 makes the delivery prove it.

## LAWs

59. **Ubiquitous Language.** Every name in the Domain layer -- type,
    method, field, event, module -- is the word the domain experts use,
    and the same word is used in speech, docs, tests and code. Each
    bounded context keeps its glossary (`docs/domain/<context>/glossary.md`:
    term, one-line meaning). A new or renamed domain term changes the
    code and the glossary in the same commit (LAW 2). No technical name
    for a business concept (`DataManager`, `Processor`, `Helper`,
    `Info`), no synonym for a term the glossary already has.
60. **Bounded Context is explicit.** Each model lives inside a named
    boundary -- its own module, package or crate per context -- where
    every term means exactly one thing. A context never imports another
    context's Domain types; it talks to it through that context's
    published contract (Open-host Service, Published Language) and
    translates on its own side (LAW 68). The contexts and how they relate
    (Partnership, Shared Kernel, Customer/Supplier, Conformist,
    Anticorruption Layer, Separate Ways) are drawn in one Context Map
    (`docs/domain/context-map.md`), updated in the commit that adds or
    changes a relationship. A Shared Kernel is small, explicit and
    changed only with both teams.
61. **Entity or Value Object, decided on purpose.** A thing tracked
    through time by its identity is an Entity: it carries an id, and
    equality is the id. A thing described only by its attributes is a
    Value Object: immutable, equality by value, no identity, and its
    operations return new values with no side effect. Prefer Value
    Objects. A domain concept is never a bare primitive: money, a
    quantity, an e-mail, a percentage, a range are Value Objects that
    validate themselves at construction (no `float price`, no
    `string status`).
62. **Aggregates guard their invariants.** Entities and Value Objects
    that must stay consistent together form an Aggregate with one root
    Entity. Code outside holds a reference only to the root (and to other
    aggregates only by id); every change enters through the root, which
    enforces every invariant before it returns. One transaction changes
    one aggregate; consistency across aggregates is eventual, through
    Domain Events (LAW 66). An aggregate is as small as its invariants
    allow.
63. **Repositories only for Aggregate roots.** A repository is a
    collection illusion of one aggregate type: its interface lives in
    the Domain layer, speaks the Ubiquitous Language (methods and
    criteria a domain expert recognizes, `overdue_invoices(today)`, not
    `query(sql)`), and returns whole aggregates; its implementation lives
    in Infrastructure (LAW 22). No repository for a non-root Entity or a
    Value Object; no persistence call from the Domain layer.
64. **Factories build valid aggregates.** When creating an aggregate is
    more than a constructor (several parts, rules, a choice of type), a
    Factory does it, atomically: it returns an aggregate that already
    satisfies every invariant, or fails; it never hands out a
    half-built one. Reconstitution from storage goes through the same
    invariants.
65. **Domain Services are stateless and few.** An operation that is a
    domain concept but belongs to no Entity or Value Object (a transfer
    between two accounts) is a Domain Service: stateless, named as an
    activity in the Ubiquitous Language, its parameters and results
    domain objects. A rule that belongs to one entity stays in that
    entity: moving behaviour out to services leaves an anemic model of
    getters and setters, which is the defect. Application services
    orchestrate and hold no business rule (LAW 58).
66. **Domain Events record what happened.** Something domain experts
    care about that happened is a Domain Event: named in the past tense
    (`OrderPlaced`), immutable, carrying when it happened and the ids of
    the entities involved. Events carry consistency across aggregates
    and across contexts; a consumer never reaches into the producer's
    aggregate to find out what changed.
67. **Supple design.** Names say intent and effect, not mechanism
    (Intention-Revealing Interfaces). Queries return results with no
    observable side effect; commands change state and return nothing of
    the model's (Side-Effect-Free Functions, command-query separation).
    Every invariant and every operation's postcondition is a test
    (Assertions, LAW 1). Where it fits, an operation returns the type of
    its arguments (Closure of Operations: `Money + Money -> Money`). A
    domain class depends on as few other concepts as it can (Standalone
    Classes).
68. **Another system's model stops at an Anticorruption Layer.** Any
    integration with a system outside the context -- another context, a
    legacy system, a third-party API -- goes through a translating
    adapter in Infrastructure that maps their model to ours. Their
    types, names and quirks never appear in our Domain layer. Conforming
    to their model (Conformist) is a recorded decision in the Context
    Map, never the default by accident.
69. **Distil the Core Domain.** The project names its Core Domain -- the
    part that makes it worth building -- in a Domain Vision Statement
    (`docs/domain/vision.md`, a page at most). The best design effort
    goes to the core; Generic Subdomains (identity, billing,
    notifications, units, time zones) use an existing library or a
    separate module and never mix into the core's modules (Segregated
    Core). Cohesive Mechanisms (a graph search, a rules engine) are
    pulled out behind an intention-revealing interface.
70. **Modules are domain concepts.** Inside the Domain layer, modules are
    named in the Ubiquitous Language and grouped by domain concept
    (`billing`, `shipping`), each cohesive inside and loosely coupled to
    the rest; never grouped by technical kind (`entities/`, `services/`,
    `utils/`). A module boundary moves when the model's understanding
    moves (Refactoring Toward Deeper Insight) -- rename it with the
    model, never leave a stale name.
71. **Every delivery proves its DDD.** A change that touches the Domain
    layer ends with a DDD proof in the PR body or the issue comment: for
    each of LAWs 59-70 the change touches, one line with the file:line
    that satisfies it (the glossary line, the root that enforces the
    invariant, the test that asserts it, the translator in the
    Anticorruption Layer); a LAW it does not touch is listed as N/A with
    the reason in a few words. The `architecture` metric's run on the
    changed files is pasted with it, passing. "Follows DDD" with no
    file:line is no proof.

## Excuses and red flags

The excuses agents use to dodge these LAWs, and the thoughts that mean
you are mid-violation, are in `excuses/ddd.md`. Open it before you skip,
defer or argue with any LAW here, and when anyone pushes you to.
