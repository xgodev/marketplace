# A/B: compare two presets

The louder side always sounds better, so level comes first: every
comparison reports the level difference before anything about tone. The
verdict on taste is the user's; you bring measurements and matched files.

## Offline (default: touches nothing on the rig)

1. Pick ONE input for both sides: a looper take from `jovee://paths`
   `looper_takes_path`, or a DI WAV the user names. Never two different
   takes.
2. Both preset files are `<name>.yaml` under `jovee://paths`
   `presets_path`; read each file's `volume:` (percent) and note it.
3. `render_chain` each one into a temporary folder: same `input_path`,
   `start_s`, `end_s`, `sample_rate_hz`, `block_size`, `bit_depth`.
   A render that fails, or reports blocks it could not build: stop and say
   which; a half-built chain is not that preset.
4. Measure the loudness of both WAVs with what the machine already has
   (e.g. `ffmpeg -af ebur128`); install nothing for it.
5. The offline render does not apply the preset's `volume`: when the two
   `volume:` values differ, the live level gap is the measured gap plus
   `20*log10(volA/volB)` dB. Say both numbers.
6. Hand the user both file paths, level difference first. To listen fairly,
   they turn the louder one down by that difference (or you render it
   again after the levels are matched, see `level-match.md`).

## Live (writes: the user hears both on the rig)

Snapshot first: the active preset from `jovee://chains/{chain}/presets`
(`active_preset`), the active scene from `jovee://rig-project`, and
`jovee://di` (`playing`, `source`). Then for each side, through the five
steps:

1. Switch: `apply_rig_nav` `{"chain": ..., "kind": {"Preset": n}}` (n is
   the slot position, 0 or more). Re-read `presets` to confirm.
2. Play the same DI loop on both sides (`set_chain_di_loop_source`
   `{"chain": ..., "source": {"File": "<path>"}}`, then
   `set_chain_di_loop_enabled` `{"chain": ..., "enabled": true}`).
3. Read `jovee://di` `out_dbfs` across one full pass of the loop (peak),
   `jovee://chains/{chain}/quality` (`thd_n`, `noise_floor_dbfs`,
   `dynamic_range_db`), and optionally Tone Doctor on the DI.

Restore the snapshot preset and scene and the DI state, then re-read
`presets`, `rig-project` and `di`; say "restored" only when they match.

## Report

A table, A vs B: level (and how it was measured), `volume:`, the quality
fields, the Tone Doctor finding when run. Then the matched pair of files or
the matched live switch. No "B sounds better": that is the user's call.
