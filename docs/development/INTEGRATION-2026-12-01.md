# World 1 integration checkpoint — 2026-12-01

This branch combines the latest local gameplay and presentation with distinct
ore art, saved automaton walking and direct guardian access from the mine.
The setting sample is [SETTING-SAMPLE.md](../SETTING-SAMPLE.md). It is a creative
proposal, not implemented lore or sound.

## Delivered behavior

- Named ore silhouettes and mineral structures are shared by the mine and Forge.
  New identities do not repeat ten designs. A 120-design future review sheet
  remains art only. No additional material, floor or reward is unlocked.
- Automata choose random live destinations, walk before mining, retain their
  target while it survives, and retarget continuously when it is destroyed.
  Crew prefers unreserved rocks. Reach hits the destination and nearby rocks.
- Destinations, travel, wind-up and independent RNG survive save/reload.
  Movement is optional save data; envelope content rises from 14 to 15.
  Existing ownership and the Reforge retention rules are preserved.
- Guardian is reachable directly from the mine, with previews and active fights
  using the existing encounter screen. The control does not challenge by itself.

## Verification actually run

Godot 4.7.2 on Linux: 54/54 workflow suites passed after the ore and travel
changes. The complete 54-suite run also passed under official Godot 4.4.1 after
replacing a newer-only constant-array expression with a compatible literal. After direct guardian access was added, workshop design, actual canvas
scaling, guardian encounter and screen actions were rerun successfully.
Additional identity checks cover 256 future ore keys and 600 mine hit targets.
Colour/grayscale review sheets, ten phone mine captures, ten desktop captures
and a Forge phone capture rendered through native Godot drawing.

This is local evidence. CI uses 4.4.1; the current CI result is on the pull
request. Physical phone performance, an
independent save-code review and a human playthrough remain to be done.

## Eight-cycle pacing pass

Real game actions and ticks, three seeds (77, 1, 5), floor-30 target. These are
automated campaigns, not human playtimes. Logs are in `evidence/`.

| Policy | Run | Before travel, min | With travel, min |
| --- | --- | --- | --- |
| Active | 1 | 9.0 | 9.6 |
| Active | 2 | 4.6 | 5.9 |
| Active | 3 | 4.6 | 4.9 |
| Active | 4 | 3.4 | 5.0 |
| Active | 5 | 2.9 | 3.6 |
| Active | 6 | 2.2 | 3.5 |
| Active | 7 | 1.9 | 3.5 |
| Active | 8 | 1.6 | 2.8 |
| Handoff | 1 | 17.3 | 17.9 |
| Handoff | 2 | 7.4 | 10.4 |
| Handoff | 3 | 6.4 | 8.4 |
| Handoff | 4 | 4.1 | 5.1 |
| Handoff | 5 | 2.3 | 4.7 |
| Handoff | 6 | 2.0 | 3.5 |
| Handoff | 7 | 1.8 | 3.6 |
| Handoff | 8 | 1.2 | 3.4 |

All three seeds complete all eight cycles at floor 30. Travel reduces the late
collapse, but the first runs still miss the 10–15 minute targets, and successive
handoff ratios are uneven. The current benchmark does not make the collection,
cultivation or Bastion loadout decisions a human can make. It is a repeatable
baseline for its policy, not coverage of every build.

Scalar experiments with rock health and automaton damage did not consistently
meet the targets and were not applied. Prices, prestige payout and the crew
retention switch are unchanged. A further pacing change needs a controlled
comparison of permanent crew, retained guardians and opening purchases, followed
by playtesting. No claim of completed balance is made.
