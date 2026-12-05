---
name: jovee
description: Use when the user asks for anything in a running JoVee app (Rig, Studio, Jam, Live, Tone, Lut, Router) -- a tone, block, preset, scene, tuner, song, stems, room, routing or guitar setup; when the rig has no sound, the wrong level, noise, hum, crackle or latency; when two presets need comparing or their volumes matching; before a show or rehearsal; or when a jovee-* MCP server shows "Failed to connect", refuses a command, or a JoVee write returns an error.
---

# JoVee over MCP

Every JoVee app serves its own commands and read-only `jovee://` resources
over MCP. This plugin registers one server per app. The user is playing
through the rig you are touching: a read costs nothing, a write changes the
sound right now.

## Which server

| Server | App | Answers |
|---|---|---|
| `jovee-rig` (4123) | Rig | chains, blocks, presets, scenes, tuner, spectrum, Tone Doctor, audio and settings: everything the other apps do not own |
| `jovee-studio` (4133) | Studio | song, song file, transport, mixer, MIDI |
| `jovee-jam` (4143) | Jam | stems library, exchange files |
| `jovee-live` (4153) | Live | the online room |
| `jovee-tone` (4163) | Tone | tone matching, preset render and save, pedal firmware and programs |
| `jovee-lut` (4173) | Lut | guitar setup stages, measurements, certificate |
| `jovee-router` (4183) | Router | its devices, wires, output masters, scenes, power, an interface's preamps and outputs |

The server's `tools/list` is the truth for what it accepts. A command sent
to another app's server is refused with the reason; never try it there.
When the request belongs to an app whose server is not connected, say which
app to open and stop (see below).

The Router answers no read yet: a Router write has no snapshot and no
re-read. Say so in the step-2 line and wait for the go-ahead, even when told
not to ask.

## Workflows

Open the leaf only when the request is one of these:

| The user wants | Read |
|---|---|
| no sound, wrong level, noise, hum, crackle or latency found | `diagnose.md` |
| two presets compared | `ab-compare.md` |
| presets or scenes at the same volume | `level-match.md` |
| the rig checked before a show or rehearsal | `show-prep.md` |

## A server does not connect

`Failed to connect` means that app is not answering. It is not a plugin bug:
do not read plugin config, logs or `claude mcp list` to debug it. Tell the
user, in order:

1. Open the app (each app answers only while it is running).
2. If it still fails: in the app, Settings -> System / Integrations -> MCP
   server, turn it on. It is off by default, one switch shared by every
   JoVee app, and it takes effect on the next launch: quit and reopen.
3. Reconnect: Claude Code `/mcp` -> the server -> Reconnect (or
   `/mcp reconnect all`); Antigravity: the MCP servers list -> More
   actions -> Restart.

An app started with `--mcp=ADDR:PORT` on another port is not on the
plugin's port; that user adds their own server entry.

## Every write: the five steps

A write is any tool that changes the app (`set_*`, `toggle_*`, `add_*`,
`remove_*`, `replace_*`, `load_*`, `apply_*`, ...). For each one, in order:

1. **Read** what you are about to change (the block's
   `jovee://chains/{chain}/blocks/{block}/params` `current_value`,
   `jovee://selection` for tuner / spectrum / compact view / mute). That
   read is the snapshot; keep the exact values.
2. **Say** in one line what changes, from what to what, and why. Without
   the user's go-ahead, wait for it. "Don't ask me, just do it" skips the
   wait only: the line, the snapshot and step 4 still happen.
3. **Write.**
4. **Re-read** the same resource and report the value it shows now, not
   the value you sent.
5. **Restore** what was temporary (a tuner or spectrum you turned on, a
   test value) once it served its purpose, then re-read. Say "restored" only
   when the re-read matches the snapshot.

Switching preset or scene is a write: `apply_rig_nav` with
`{"Preset": n}` or `{"Scene": n}`, n 0 or more. A negative n is not a
switch: `-1` ADDS and `-2` REMOVES the preset or scene. Never send one to
switch.

Which chain: `active_chain` from `jovee://selection`. If none is selected
and there is more than one chain in `jovee://ids`, ask, even when told not
to ask: guessing writes to a sound the user is not playing.

Tone Doctor: `diagnose_chain_tone` measures what is sounding (live input, a
playing loop or the loaded DI loop) and returns as soon as it is accepted; poll
`jovee://chains/{chain}/tone` until `state` leaves `running`. Its
`suggestion` holds the current and the suggested value: that is your
snapshot and your one-line "from what to what"; `apply_tone_doctor_fix` is
the write. `undo_tone_doctor_fixes` puts a block (or every block) back.

## A write returned an error

The write may have landed anyway ("session expired" comes after an app
restart, and the edit can still be there). Before any retry, re-read the
target:

- It shows the new value: the write landed. Do not send it again.
- It shows the old value: send that one write again, once, then re-read.
- "Session expired" (the app restarted) also dropped every unsaved edit, not
  just this one. Diff `jovee://ids` and `jovee://project` against your
  snapshot; anything else that came back changed needs the user's yes
  before you put it back.

## Rationalizations

| Excuse | Reality |
|---|---|
| "An absolute value is safe to send again" | You do not know what the rig holds now, or whether the restart dropped other edits. One read tells you. |
| "The user said not to ask, so I skip the snapshot" | They waived the wait, not the snapshot. Without it there is nothing to undo to. |
| "I can undo it if they don't like it" | Only with the prior value in hand. Read it before the write. |
| "The tuner is harmless, leave it on" | It taps the audio and runs pitch detection; a leftover toggle changes the rig and hides the next real fault. |
| "The server failed, let me debug the plugin" | The app is closed or its MCP switch is off. Steps 1-3 above. |
| "Rig is connected, I'll send the song command there" | Studio owns the song; Rig refuses it. Ask for Studio. |

## Red flags -- stop

- About to write without a read of the same value in this turn.
- About to retry after an error without re-reading the target.
- About to say "done" or "restored" from the value you sent, not one you read.
- About to pick a chain the user did not select.
- About to send `apply_rig_nav` with a negative number to "go back".
- About to name a cause, or call two presets level-matched, without the
  reading that shows it.
- About to open logs or config because a JoVee server failed to connect.
