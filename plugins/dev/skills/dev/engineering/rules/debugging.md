# Debugging -- a bug or fault whose cause is unknown

A group of `../rules.md` (the index -- read it first). LAW numbers are
global; the language leaves cite them. Each rule binds with no
time-pressure, authority, or sunk-cost exception.

## LAWs

44. **Measure after the first wrong hypothesis.** The first hypothesis may
    come from reading the code. Once one is wrong, stop theorizing: the
    next step is a measurement (a log line, a counter, a dump, a probe)
    that shows the value the code actually has at runtime. Never state a
    runtime value -- a level, a count, a size, a timing, a state -- you did
    not observe; say "not measured yet" and go measure it. A second guess
    built on the first wrong one doubles the cost of the bug, and a value
    stated without a reading sends everyone after it in the wrong
    direction.

45. **Capture the broken state before analysis.** When an intermittent
    fault is happening NOW, the first action is to capture its state -- a
    thread or goroutine dump, the logs, a snapshot of the relevant files
    and processes -- before any reading, theorizing or restart. The fault
    may not come back, and a restart destroys the only evidence. Better:
    the first time an intermittent fault is reported, start a rolling
    recorder (a bounded log or ring buffer of the relevant state) so the
    next occurrence is captured by itself.

46. **Hypotheses live on the issue.** Before investigating, search the
    issue tracker for the symptom -- it may already be diagnosed. Record
    each hypothesis on the issue with its state: CONFIRMED, REFUTED, or
    OPEN, and the evidence behind it. Never retest a REFUTED hypothesis
    without new evidence that contradicts the refutation. A diagnosis
    kept only in a session dies with it, and the next session pays for
    the same dead ends again.

47. **Fixed means a test reproduces the measured symptom.** A bug is
    fixed only when a deterministic test reproduces the symptom that was
    MEASURED (LAW 44) -- failing before the change, passing after it.
    Proving that a defect X exists in the code is not proving X causes
    the symptom: a test that proves X and passes after fixing X has fixed
    X, and the symptom may still be there. The test asserts the symptom,
    not the theory.

48. **A cure is not a fix.** A restart, reconnect, rebuild, cache clear
    or reinstall that makes the fault go away is not a fix -- it destroys
    the state that held the cause. Say plainly that the cause is not
    found, keep the issue open, and keep what was captured (LAW 45). If
    the cure is shipped as a stopgap, it is named a stopgap, with the
    issue it waits on.

49. **A test asserts; the human does not.** Never ask the human to
    confirm by ear or by eye what a test can assert. Reduce the defect to
    a property a test can measure -- a level, a frequency, a timing, a
    pixel, a byte, a count -- and assert that. The human's ear and eye are
    for taste, not for regressions: a check that needs a person every
    time is a check that stops being run.

50. **Rule out the other sessions.** A symptom on the user's machine may
    come from another agent session or process -- a test run leaking into
    the real config, a second instance holding a port or a file, a job
    rewriting a file. Before blaming a regression in the code, check the
    running processes (test binaries included) and the modification
    times of the files the symptom touches.

51. **Real-time threads are observed from outside.** A real-time thread
    (audio callback, render loop, interrupt handler) must not allocate,
    lock, make a syscall or do I/O -- see the quality group's Time
    behaviour. So it is never debugged with a log or print inside it,
    which adds exactly that and changes the timing being debugged.
    Instrument it with lock-free atomic counters it only increments;
    another thread reads and reports them.

## Excuses and red flags

The excuses agents use to dodge these LAWs, and the thoughts that mean
you are mid-violation, are in `excuses/debugging.md`. Open it before you
skip, defer or argue with any LAW here, and when anyone pushes you to.
