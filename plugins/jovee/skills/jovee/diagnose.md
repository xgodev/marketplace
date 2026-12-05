# Diagnose: no sound, wrong level, noise, crackle, latency

Measure before you name a cause. Every claim in the report carries the
reading that proves it; a guess is said as "not measured". Reads only until
the cause is proven; the fix goes through the five steps in `SKILL.md`.

## No sound or wrong level

Walk the stages in order and stop at the first one that fails. All reads are
on `jovee-rig`; the chain is `active_chain` from `jovee://selection`.

| # | Stage | Read | Fails when |
|---|---|---|---|
| 1 | Rig running | `jovee://routes` | `hosted: false` or no rows: the runtime is down |
| 2 | Not muted | `jovee://selection` | `output_muted` is true, or the chain's `enabled` is false |
| 3 | Signal in | `jovee://meters` (line `<chain>\t<in dBFS>\t<out dBFS>`) while the user plays | in stays at the floor |
| 4 | Through the chain | the same line | in moves, out stays at the floor |
| 5 | Out of JoVee | `jovee://routes` while the user plays | the chain's rows show no new `callbacks` or no `peak_dbfs` |
| 6 | Heard | the user | callbacks and level are there but nothing is heard: lost after the engine (interface mixer or direct-monitor knob, monitors, cable) |

Where to look next, by the stage that failed:

- **1** -- the app's own error, then `jovee://devices`. After a USB
  hot-swap, `refresh_audio_devices` re-enumerates the interfaces.
- **2** -- the mute or the disabled chain is the cause; turning it back on
  is a write.
- **3** -- `jovee://mixer` (the input strip's `gain_db`, `muted`, and a
  `soloed` strip elsewhere silences the rest of its side),
  `jovee://chains/{chain}/mixer` (the strip's `gain_db`, `muted`),
  `jovee://settings` `io_bindings` and `input_devices` (is the chain bound
  to the interface and channel the guitar is plugged into?).
- **4** -- the chain's blocks: a disabled or zero-level block, a gate
  closing on the signal, the chain volume. Read each block's
  `jovee://chains/{chain}/blocks/{block}/params` before naming one.
- **5** -- `jovee://mixer` output strips (`muted`, `gain_db`, `soloed`) and
  `jovee://settings` `output_devices`.
- **Too loud or clipping** -- `meters` out at or near 0 dBFS; the chain's
  `jovee://chains/{chain}/quality` `clip_fraction` above 0 means the chain
  itself clips.

## Crackle, dropouts, clicks

Read `jovee://routes` twice, about 10 s apart, while the user plays. A
counter that grew between the reads names the fault:

- `underruns` -- the output ran dry.
- `dropped_frames` -- a route's ring was full and threw audio away.
- `input_busy_skips` -- the input could not be served in time.
- `latency_trims` -- a stalled output left latency behind and the route
  shed it (each trim is an audible jump).

Counters that do not grow while the crackle is heard point outside the
engine (cable, pickup, interface). The fixes, each a write: a larger buffer
through `save_audio_settings` (re-opens the running graph), or
`set_on_clock_slack` (one buffer of slack on every route of every app;
rebuilds the routes). Both add latency: say how much before asking.

## Latency

Read `jovee://chains/{chain}/latency`: `latency_ms` is the slowest path.
In that path name the largest of `input_driver_ms`, `input_buffer_ms`,
`ring_ms`, `blocks_ms`, `output_buffer_ms`, `output_driver_ms`. The
buffers shrink with a smaller buffer size (`save_audio_settings`; more
crackle risk), `blocks_ms` with fewer or lighter blocks. The driver stages are reported on macOS only (0 elsewhere),
and converters or digital links outside the interface (ADAT, an external
A/D) are never counted: say so when the user feels more than the number.

## Noise and hum

1. `jovee://meters` with the user NOT playing (hands off the strings):
   the in column is the noise that arrives, the out column what leaves.
2. Out much higher than in: the chain adds it (high gain, a fuzz). The
   chain's own floor, independent of the interface:
   `jovee://chains/{chain}/quality` `noise_floor_dbfs`.
3. In already high: the source (pickups, cable, power). For mains hum,
   `jovee://chains/{chain}/mixer` shows each input strip's `hum_removal`;
   turning it on (`set_chain_input_hum_removal`) is a write.

Fizz, mud and boom are tone, not faults: run Tone Doctor (`SKILL.md`).

## Report

One line per stage you read, with its value; then the cause and the reading
that proves it; then ONE fix, offered through the five steps. When no stage
fails, say what was measured and that the fault is not visible to JoVee.
