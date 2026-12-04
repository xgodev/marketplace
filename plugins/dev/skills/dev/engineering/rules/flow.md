# Flow -- how every change is made

A group of `../rules.md` (the index -- read it first). LAW numbers are
global; the language leaves cite them. Each rule binds with no
time-pressure, authority, or sunk-cost exception.

## LAWs

1. **RED-first TDD.** Before touching production code, write the test that
   proves the bug or validates the feature. Run it. SEE it fail (RED) for
   the right reason. Only then write production code (GREEN). A test
   written after the fix, passing immediately, proves nothing -- it is
   forbidden. An existing failing test is not your RED unless YOU ran it
   and watched it fail for THIS reason. Applies to "trivial" fixes too. For a BUG you understand the problem from the
   spec and the user (brainstorming) and write the test from the INTENDED
   behavior -- you do NOT read the production code first, because anchoring on
   what the buggy code does contaminates the oracle (LAW 11). Read the
   implementation only after the test is RED. This flow is LAW 13.
2. **Docs always synced, same commit.** Any change to behavior, public API,
   structure, or version updates its docs (README, CHANGELOG, skill,
   inline contract) in the SAME commit. "Docs in a follow-up PR" is a
   defect even if a reviewer approves it -- a doc that lies about shipped
   behavior breaks the next reader. A user-facing change is not done until
   every user-facing surface says it -- the README in every language the
   project keeps, the site, the in-app help -- and none of them claims
   what the shipped code does not do. A new screen or string updates every
   translation catalog in the same change.
3. **Verify before claiming done.** Run the verifying command and read its
   output before saying fixed/passing/complete. Confidence from reading
   the code is a hypothesis, not evidence. "I'm sure it passes" is not
   "I ran it and it passed". When verifying means launching a process
   (server, daemon, CLI), tear it down reliably afterwards by PID/port --
   killing the launcher (`go run`, a wrapper script, the parent shell)
   often leaves the spawned child alive, holding the port and breaking the
   next run, which then looks like a fresh bug.
10. **Fix tooling at the source repo, never the cache.** When a skill, plugin,
    or generated dependency is wrong, fix it in the cloned SOURCE repo (and
    contribute upstream), never in the ephemeral plugin cache -- a cache edit
    is overwritten on the next update and never becomes a real contribution.
    Locate the source first; the cache is read-only in practice.
13. **Spec-driven flow: understand before you encode.** Every change starts
    with `brainstorming` -- lock the problem and the intended behavior WITH the
    user before touching production code. A request for something NEW whose
    need rests only on an opinion or a single ask first goes through
    `../assess.md` (WHETHER to build it); brainstorming (HOW) starts only
    after the owner decides. Then the path forks. A **bug** goes
    brainstorming -> RED (write the failing test from the intended behavior,
    run it, see it fail) -> only THEN read the implementation and fix. A
    **feature/improvement** goes brainstorming -> `writing-plans` ->
    `executing-plans`, batched PER DELIVERY, never per plan unit: (1) write
    ALL the tests of the change, no build; (2) ONE run -- compile + run them,
    see them all fail (RED); (3) implement every unit, no build in between;
    (4) ONE run of the same targeted tests, see them pass (GREEN); (5) ONE
    commit at the end (a long plan may split into phases -- one commit per
    phase, still never per unit). A plan unit is not a build point or a
    commit point, even when the plan template lists a per-task test/commit
    step: on a compiled workspace every extra run costs minutes and tokens of
    build output, and every pushed commit a full CI build. Locally run only
    the change's targeted tests; the full suite stays in CI. "I'll
    just code it, it's small" is the failure mode this LAW stops -- no
    triviality exception, same as LAW 1; the brainstorm can be three sentences
    and the plan three bullets, but understanding must precede code. The plugin
    ships a hook that enforces the ORDER deterministically for the BUG flow:
    production code is read- AND edit-locked until a failing test exists
    (`.dev-rules/.red-first-unlocked`). Declaring the feature flow
    (`.dev-rules/.mode-feature`) lifts that lock -- red-first is the bug gate;
    features are governed by the plan (LAW), not by RED. A cycle-closing commit
    (`fix(`/`feat(`/`bugfix(`/`Fix #`/`Fixes #`) re-arms both -- one more
    reason the commit closes the delivery, not a unit. The gates prove
    order and existence, never quality -- a sound plan and a meaningful test
    stay your job (and the reviewer's).
41. **Git follows the project's declared flow.** Before a change's first
    branch, merge, tag or issue close, find the project's git flow
    (`../git.md`, section 1). None declared -> show the team the flow table
    there, recommended first, and wait for their pick before any branch
    exists; the pick is recorded in the repo in the first change that uses
    it. A flow inferred from the history, or a default started now "to
    adjust later", is a choice the team did not make.
42. **Work outside the current issue gets its own issue and its own
    session -- proposed, never started unasked.** Related means the current
    issue's done criteria need it; "it would also help", "it's two lines"
    or "I'm already in this file" is not related. When a fix or subject
    outside the issue turns up (a bug seen in passing, a cleanup, a problem
    in another area), nothing of it lands on the current issue's branch --
    not even as its own commit -- and nothing is created yet. Propose it to
    the user in one line that names both: a new issue plus a separate
    session for it (if it blocks the current issue, say so in the same
    line). A user rule against creating issues unasked forbids the
    creating, not the proposal. Only after their yes, in order:
    (1) search open AND closed issues for one that already covers it
    (`gh issue list --state all --search "<terms>"` on GitHub) -- found ->
    use it, reopened if the problem is back; (2) otherwise create it: what
    was seen, the evidence, and that it is outside the current issue;
    (3) start the separate session with a self-contained brief -- issue
    link, scope, what done looks like, where the evidence is -- titled
    `TYPE - #N title` (`FEAT`, `FIX`, `DOCS`, `CHORE`, ...); a harness that
    cannot start sessions -> hand the user the brief and the title. This
    session goes back to its own issue. No yes -> it stays out of the
    branch and is named once in the delivery. The plugin injects this LAW
    at every session start in a git repo.
43. **Measure each phase before optimizing.** Before changing anything for
    performance, time every phase of the slow path -- one log line per run
    with each phase's duration (`query=1.0s publish=1m42s mark=0.3s`) --
    and change what the numbers point at. A belief about where the time
    goes is a hypothesis (LAW 3), and optimizing it first spends the work on
    a guess: in a real case the suspected slow database update took 0.3 s
    of a 1m44s run. The same line, after the change, is the proof of the
    gain.
52. **Issue content lives in the issue.** The story of a change -- its
    history, diagnosis, hypotheses, measurements, the "why we tried X" --
    goes to the issue as a comment (`gh issue comment <n>`). Repo files
    (`CLAUDE.md`, skills, docs, code comments, hooks) state only what is
    true now, and carry no `#N`: a file that tells a story ages into a lie
    the moment the code moves, and every reader of the file pays for it on
    every load. The changelog and commit messages are the exception -- they
    are history by design. Touching a file that tells a story or cites
    `#N` -> move the story to its issue and keep the current fact.
53. **A push the human must validate ships with its checklist.** When a
    push carries a change only a person can confirm, the same message --
    in the chat AND as a comment on the issue -- gives: the command to
    update the main folder, the absolute `run:` line that starts the
    change from its clone, then numbered `1. [ ]` items, each one thing to
    check and what right looks like. The items cover only what a person
    can judge (how it sounds, physical hardware, taste); everything the
    agent can check itself is done before the push and not handed over.
    Visual checks are the agent's: open the app from the clone with an
    isolated HOME and a copy of the project, click through, capture, and
    compare against the expected screen. No checklist -> the person is
    left to guess what changed and how to see it.
56. **The running app is shared: another instance open means wait.**
    Before launching the app, or a probe that opens a shared resource (an
    audio or video device, a serial port, a fixed network port), check
    that no other instance runs -- `pgrep -f` on the build output paths.
    Before driving a running app through its port (MCP, HTTP, gRPC),
    confirm the listener is your own process (`lsof -iTCP:<port>
    -sTCP:LISTEN` shows the PID you started). Another instance belongs to
    the user or to another session: never kill it, never drive it -- wait,
    or ask. Close your own when the round ends (LAW 3). The app you launch
    runs with an isolated HOME holding a COPY of the user's projects --
    never an empty project, which hides what the user sees, and never the
    user's real config, which your run would rewrite.
57. **Forward only, and only what was asked.** A wrong change of yours is
    fixed by a new change on top -- never by reverting the commit or
    deleting the files you made: the revert erases what was right along
    with what was wrong, and work others built on it. A delete removes the
    literal scope the user named, nothing around it. A change across many
    files (a rename, a format migration) is done by reading each
    occurrence and editing it -- never by a regex or `sed` sweep, which
    rewrites what nobody read.

## Known limitations

- This skill enforces order and ownership; it cannot judge whether a test
  asserts the right behavior. Pair it with the mechanical gate and with
  reviewer judgment on test semantics.
- Under extreme combined pressure an agent may still comply in letter
  (writes a trivially-passing test, syncs a one-line doc) while missing
  intent. The Red Flags target the letter; semantic adequacy of the test
  and the doc remains a review responsibility.
- It does not cover language- or tool-specific idioms by design (no Cargo,
  no Slint, no framework rules). Those belong in a language-specific skill,
  not here.
- The flow gates (LAW 13) prove a plan/test exists and that you unlocked in
  order; they cannot judge whether the plan is sound or the test asserts the
  right behavior. They also cannot tell a feature from a bug -- you declare the
  flow by creating `.dev-rules/.mode-feature` (feature) or going straight to
  RED (bug). Reviewer judgment still required.

## Excuses and red flags

The excuses agents use to dodge these LAWs, and the thoughts that mean
you are mid-violation, are in `excuses/flow.md`. Open it before you skip,
defer or argue with any LAW here, and when anyone pushes you to.
