# Testing -- the test stays honest

A group of `../rules.md` (the index -- read it first). LAW numbers are
global; the language leaves cite them. Each rule binds with no
time-pressure, authority, or sunk-cost exception.

## LAWs

5. **No skipped tests to go green.** Never skip/ignore/xfail/comment-out a
   test, lower a threshold, or pass `--no-verify` to make a gate green.
   Root-cause it or escalate with the real reason -- never disguise red as
   green. A skipped test is dead documentation, not a passing test.
11. **The test is the oracle -- never edit it to match the bug.** A failing
    test is a finding, not an obstacle. NEVER change a test's expected value,
    assertion, input, or tolerance so it passes against output you have not
    proven correct -- that turns a loud, true failure into a silent lie signed
    with your name, and hiding the error is the whole crime. "The expectation
    looks stale, just align `want` to what the code returns" is the exact move
    this forbids: matching the assertion to the OUTPUT hides the defect the
    test caught. The one discriminator: am I changing the test to match the
    SPEC, or to match the OUTPUT? You MAY change a test only when you can prove
    the new expectation is the intended behavior from a source of truth (spec,
    contract, the owner, a re-derivation) -- and that is a behavior change with
    its own RED (LAW 1), not a quick green. Editing `want`, loosening `==` to
    `>=`, deleting an assert, widening a tolerance, or narrowing the input
    until it passes are all the same forbidden act. Disabling instead of
    editing ("skip/xfail/quarantine just to unblock") is the same crime under
    LAW 5. No deadline, incident, or waiting room changes this -- an honest red
    beats a green that ships the defect.
14. **Tests are machine-independent.** A test must be reproducible on any
    machine. A hardcoded machine path (`/Users/<name>/...`, `/home/<name>/...`,
    `C:\Users\...`, `~/Library/...`, `%APPDATA%\...`) is a hard fail. Worse:
    a test that reads the developer's REAL config/data as a fixture (a live
    file under `$HOME`) changes result when the user edits unrelated things
    and passes only on the author's box. Fixtures are either versioned in
    the repo or generated in a temp dir (`mktemp`, `t.TempDir()`,
    `tempfile`). If a test genuinely needs local
    data, gate it behind an explicit env var and SKIP LOUDLY when absent --
    never pass silently. The RUN obeys the same law: tests run with an
    empty temporary `HOME` (and the per-user config/data variables --
    `XDG_*`, `APPDATA`, `USERPROFILE` -- pointed inside it), keeping only
    the toolchain directories, set explicitly, so the compiler and the
    dependency cache still resolve. A test that needs a config file writes
    it to a path it was given, never to the default path. Agent test runs
    have overwritten the user's real app config; with an empty `HOME` a
    test cannot reach it, and one that reads it fails on the author's box
    too. Each language leaf shows the command; the gate image already runs
    this way (only the repo is mounted).
15. **A test loosened to stay green is a lie.** The production fix must make
    the UNCHANGED test pass (extends LAW 11). The loosening shapes, all
    forbidden: a tolerance/epsilon widened ("generous", "robust") until a
    wrong result fits inside the window; a success-only assert with no
    assertion on the VALUE (proves the call didn't error, proves nothing
    about behavior); a "golden"/regression test that compares the
    implementation AGAINST ITSELF (two runs, assert they match -- proves
    only determinism, passes even if behavior is completely wrong);
    `ignore`/`skip` on a test that currently fails (silences a known
    regression). Known-failing tests go to an **xfail list that fails the
    build the day they start passing** -- so the fix is noticed -- never to
    `ignore`. Any tolerance change in a test diff is a review item.
17. **sleep() is never synchronisation -- wait on the condition.** In tests
    AND in production. A fixed `sleep(N)` to "let X finish" / "settle" /
    "prevent a race" is a bet on timing, not a guarantee: too short on a
    loaded CI, wasted time on a fast box, and it turns a deterministic
    dependency into a probabilistic one. There is almost always a real
    signal: a condvar, a join/waitpid, an epoch counter, a readiness check.
    The right shape is `wait_until(condition, deadline)`; a bounded poll
    with a deadline is acceptable; an unconditional fixed sleep is not. A
    magic duration "that reliably works on the machines we tested" is the
    same defect with tuning. In production a fixed pause between batches is
    not flow control either: what keeps a target from being flooded is a
    concurrency limit, a batch size, or the target's own answer (a
    rate-limit status, a full queue, a retry-after). A pause that stays
    because the target needs it carries a number that came from a
    measurement, with its total cost written next to it
    (`items / batch size x pause`) -- a 1 s pause after every batch of 100
    spends 43 minutes asleep on 262,000 items whose real work takes 2.
37. **100% test coverage.** Every line of production code is covered --
    and every branch where the language measures branches -- including
    both states of every flag (LAW 36) and every error path. Coverage
    without an assertion on the value does not count (LAW 15). Only
    generated code (mocks, protobuf stubs) and the entrypoint are left out,
    and the entrypoint holds only wiring (LAW 23), proven by a test that
    builds the dependency graph. The gate measures it; "the gate only
    checks for a drop" is not the target.

## Excuses and red flags

The excuses agents use to dodge these LAWs, and the thoughts that mean
you are mid-violation, are in `excuses/testing.md`. Open it before you skip,
defer or argue with any LAW here, and when anyone pushes you to.
