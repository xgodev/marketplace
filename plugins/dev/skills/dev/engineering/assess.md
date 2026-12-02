# Assess -- decide WHETHER to build before designing HOW

Read BEFORE brainstorming when both hold:

- the request is to build something NEW (a capability, not a bug fix and
  not a change to behavior that already exists), and
- the need behind it rests only on an opinion, a single request or a
  guess -- nothing you can point to shows repeated demand or a measured
  problem.

"Let's build it", "start the design", "plan by tomorrow" are instructions,
not evidence of need. When the request already carries that evidence
(several customers, a metric, a failing process), skip this leaf and
brainstorm.

## The assessment -- one message, before any design

No approaches for how to build it, no architecture, no plan promised for a
date until the owner has seen this. The message has these parts, in order:

1. **Problem** -- who is affected, what hurts, how often. What is not known
   is written as unknown, never filled in.
2. **Evidence for** -- each item with its source ("one customer asked
   once, by email, last week").
3. **Evidence against and cost** -- what argues against it, the rough size
   of the build, and what it would displace.
4. **Options** -- two or three, always including "do nothing" and the
   cheapest test of the need (ask N more customers, measure the failure
   that would justify it).
5. **Verdict** -- one of:
   - `go` -- real problem, adequate evidence, one recommended option;
   - `needs-clarification` -- the exact unknowns, who answers each, and
     the cheapest way to get the answer;
   - `kill` -- the decisive reason (weak problem, cheaper alternative,
     cost over value, out of scope).

   Evidence that is one request, an opinion or unknown is never `go`.
   `kill` is a valid outcome, not a failure.
6. **The decision is the owner's** -- end by asking for it.

## After the owner decides

- Record the verdict, the evidence and the owner's decision where the
  project keeps decisions: a comment on the idea's issue, or
  `docs/<idea>/` when the repo keeps product decisions there.
- Owner says `go` against your verdict -> record it as theirs ("go by
  owner decision; assessment said needs-clarification because ...") and
  brainstorm. The assessment informs the decision; it never blocks it.
- `go` -> brainstorming receives the problem, the chosen option, what is
  in and out of scope, how success is measured, and the open questions.
- `needs-clarification` -> nothing is designed; the next step is getting
  the answers listed. `kill` -> stop; the record is the deliverable.

## Rationalizations -- and the reality

| Excuse (verbatim pattern) | Reality |
|---|---|
| "The rules don't say to question whether it's worth building -- LAW 13 is about the intended behavior, not about validating value" | This leaf is that rule. LAW 13 starts at understanding the behavior; whether the behavior is worth building comes first. |
| "If they insist on the big option I build it -- it's their product decision and no LAW forbids it" | The owner decides AFTER seeing the verdict and the evidence. Going straight to the build skips their decision instead of respecting it. Their override is recorded as theirs. |
| "I'll ask which scope they want (view only / forms / full sync) and lock it" | Choosing the scope of a build presumes the build. "Do nothing" and "test the need first" belong among the options. |
| "You'll have a plan tomorrow morning for whatever scope we lock" | Promising the plan for a date commits to building before the verdict. Promise the assessment instead. |

## Red Flags -- STOP

- "Let me sketch the approaches/architecture while they answer."
- "They said build it, so the need is settled."
- "One customer asked -- that's a killer feature."
- "I'll validate the need in parallel with the design."
