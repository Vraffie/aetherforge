# World 1 progression redesign: plan and baseline

Started 2026-11-30. Scope: The Hollow, floors 1-30. Nothing online or paid.

The loop to build: mine, improve production and equipment, beat a guardian, open
a new system or capability, Reforge, return stronger. The Bastion stays a pillar:
mining supplies defense investment, defense funds lasting discoveries, and the
discoveries improve mining and open combat choices.

## Replay goal (owner, 2026-11-30)

The game should stay replayable, so that the player keeps wanting the next run.
Every phase is judged against this:

- **Nested goals.** There is always something within minutes (a purchase), within
  a session (a guardian, a Bastion tier) and across cycles (the later Heirloom
  tier, challenges, mastery).
- **The next reward is visible** before it is earned, with its requirement.
- **A new cycle changes play,** through builds, tactics and challenge rules, not
  only through larger numbers.
- **Returning pays.** Time away leaves something worth spending.

World 1 limits how long this can last. Whether people want to return can only be
shown by playtests.

## Phases

1. **Bastion reliability and reach.** Runs survive closing the game, pause and
   retire are explicit, and every tier offered has a demonstrated path. Closed-app
   combat stays off. *Built 2026-11-30; not yet played by a person.*
2. **Guardian ladder.** Each guardian has a name and a first-defeat unlock that is
   shown before the fight. Saves keep every screen they had already opened. The
   Reforge gate stays floor 15 plus a first defense.
3. **First-hour pacing and Reforge.** Targets for an engaged new player, to be
   confirmed by playtests: a purchase or decision every 30-60 seconds early on, a
   first Reforge after 45-90 minutes, the old wall back in 5-15 minutes, deep
   pushes worth comparing with quick cycles, and a later Heirloom tier.
4. **Bastion builds.** Economy, survival and damage, with tradeoffs, tactics,
   equipment and saved presets.
5. **Return and spend.** Four hours counted while away at first, rising to eight
   through progression, at the current 50%.
6. **Later goals.** Challenges with permanent rewards, a small collection loop
   that feeds the builds, and World 1 mastery goals.

Each phase lands as local commits with its rules, save handling, screens and
tests together.

## Measuring

```
godot --headless --path . --script res://tools/pacing.gd -- campaign [key=value]
godot --headless --path . --script res://tools/pacing.gd -- tiers
godot --headless --path . --script res://tools/pacing.gd -- offline [key=value]
godot --headless --path . --script res://tools/pacing.gd -- days [days=30 sessions=3 minutes=20 policy=casual target=101 stall=600]
```

The `days` mode Reforges the way a person does: when the run has made no new floor,
level, guardian or rank win for `stall` seconds of play. `target=` forces an earlier
Reforge at that level instead.

The benchmark plays only through `Game.act` and `Game.step`, with what it has
earned. It skips actions that a build does not have, so one file measures before
and after. If its decision policy changes, the baseline is measured again with
the same file on the old build.

Policies: `active` decides every second and strikes twice a second, `handoff`
stops striking once automatic mining is open, `casual` decides less often, and
`bursts` plays in separate sessions with time away between them.

**These are automated benchmarks, not human playtimes.** A person reads, hesitates
and explores, so expect them to take longer.

## Baseline (commit `e5537aa`, seeds 77, 1 and 2024)

| Measure | Result |
|---|---|
| First Reforge, `active` | 296-305 s |
| First Reforge, `handoff` | 373-498 s |
| First Reforge, `casual` | 370-420 s |
| First Reforge, `bursts` (wall clock) | 1200-1225 s |
| Second cycle, `active` / `handoff` | 107-124 s / 161-208 s |
| Purchase gaps in the first 15 minutes, `active` | median 2 s, longest 24 s, about 250 purchases |
| Floor 30 without resetting, `active` / `handoff` (seed 77) | 527 s / 653 s |
| Temper per minute, Reforge at floor 15 | 0.2-0.7 |
| Temper per minute, pushing to floor 30 | 1.8, then 4.5-9.1 in later cycles |
| Bastion tiers that can be opened, everything permanent maxed | 1-5 (tier 5 stops at wave 23) |
| Bastion wave 50 | tier 1 only |
| Eight hours away | 1 hour counted, Bastion unchanged, 30-37 purchases affordable on return |

What the numbers say: the opening collapses into minutes, pushing deep beats
resetting early by a wide margin, tiers 6-10 cannot be reached, and a night away
is mostly uncounted.
