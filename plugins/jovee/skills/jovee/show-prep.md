# Prepare a show or rehearsal

A read-only pass first: run every check, then show the checklist. Fix
nothing during the pass; each fix afterwards is one write through the five
steps in `SKILL.md`, in the order the user picks.

Ask once for what the show needs, if not given: the songs, the presets
(and scenes) in play, and which chain.

## Checklist

| Check | Read | Passes when |
|---|---|---|
| Songs ready | `jovee://stems/songs` / `jovee://player` `library` | each song is `ready` in stems, or present in the library; `failed` comes with its `reason` |
| Presets there | `jovee://chains/{chain}/presets` | every preset the user named is in `slots` |
| Levels matched | `level-match.md` | the switches the user will make do not jump (peak table + ear) |
| Rig healthy | `jovee://routes` twice, a minute apart, while the user plays | `underruns`, `dropped_frames`, `input_busy_skips`, `latency_trims` do not grow |
| Latency | `jovee://chains/{chain}/latency` | `latency_ms` is what the user accepts (see `diagnose.md`) |
| Footswitch | `jovee://settings` | `midi_enabled` is on and `midi_devices` lists the controller |
| No leftovers | `jovee://selection` | tuner, spectrum, metronome and `output_muted` are as the user wants them for the show |
| Saved | `jovee://settings` `auto_save_enabled`; the user's last save | the project is saved after the last change (`save_project`) |

Read each resource from a server whose `resources/list` holds it. A check
no connected server can read is "not checked -- open <app>", never a pass.

## Report

The table with one line per check: pass, fail (with the reading), or not
checked (and why). Then the fixes, one per line, for the user to pick.
