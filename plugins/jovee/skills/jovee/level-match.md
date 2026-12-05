# Level-match presets and scenes

Goal: switching presets or scenes on stage does not jump in volume. The
level lives in the preset (`volume:`, percent: 100 = unity, 200 = +6 dB,
50 = -6 dB) and each scene may carry its own `volume`.

## The limit, said up front

The only live level JoVee reports is peak (`jovee://di` `out_dbfs`,
`jovee://meters`), not loudness. Two presets with equal peaks can still
sound different in level (a compressed lead vs an open clean). The numbers
get you close; the user's ear confirms, then trims in 1 dB steps.

## Steps

1. Snapshot: `jovee://chains/{chain}/presets` (`active_preset`, `slots`),
   the active scene from `jovee://rig-project`, `jovee://di` (`playing`,
   `source`).
2. One DI loop for every preset (`set_chain_di_loop_source`
   `{"chain": ..., "source": {"File": "<path>"}}` or a bundled loop, then
   `set_chain_di_loop_enabled` `{"chain": ..., "enabled": true}`). The same
   loop, the same input level, for all of them.
3. Pick the reference: the preset the user says is right (or the one they
   play most).
4. For each preset (and scene) in the list: switch with `apply_rig_nav`
   `{"Preset": n}` / `{"Scene": n}`, re-read to confirm, then read
   `jovee://di` `out_dbfs` repeatedly across one full pass of the loop and
   keep the highest. Note its current `volume` from `jovee://rig-project`.
5. Gap = reference peak - this peak (dB). New volume =
   current x 10^(gap/20). Show the table (preset, peak, gap, volume from ->
   to) and wait for the go-ahead.
6. Apply each one while THAT preset/scene is active: `set_chain_volume`
   `{"chain": ..., "value": <percent>}` (it writes into the active preset's
   active scene). Re-read `jovee://rig-project` and the peak.
7. Never push a peak to or above 0 dBFS: lower the reference instead.
8. Have the user play through the switches; trim by ear in 1 dB steps
   (x 1.122 or x 0.891), each as a write.
9. `save_project`: a restart drops unsaved edits. Then restore the
   snapshot's preset, scene and DI state and re-read.

## Report

The final table (preset/scene, volume from -> to, peak after), that it was
matched by peak plus ear, and that it is saved.
