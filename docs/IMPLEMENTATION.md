# Implementation plan — release-driven delivery
Canonical active roadmap: [EXPANSIONS.md](EXPANSIONS.md), [ACCELERATED_PLAN.md](ACCELERATED_PLAN.md), [R0 checklist](releases/R0-THE-HOLLOW.md). Commerce from first commercial release: [COMMERCE.md](COMMERCE.md). Private alpha needs no real billing. Earlier milestone sequencing is superseded; technical gates retained below.

M0: #18 engine/numerics, #1 bootstrap/CI, #2 Amount/RNG, #3 registry, #4 simulation/replay, #19 art. Verify baseline and privacy/licensing. M1: #5 mining, #6 refinery/guardian, #7 saves, #17 Bastion. Fixed composition, replay, first-clear integrity, retained defense rewards, research-gated automation, unlimited inventory, bounded 50% offline progression and clock tests. M2: complete first Reforge, explicit retention, atomic reset, both pillars, timed research, repeatable farming, recovery, Linux/Android tests; iOS signing when available. No public alpha before full Reforge. M3–M8 are historical technical scope, redistributed into R1–R7 and parallel commerce; no future expansion implementation before its release is active. Preserve existing issue details and reconcile before assignment. Independent review and release gates required. Open decisions in development/DECISIONS.md.

## Hollow compatibility

Use the [current build](../README.md) as the baseline for release planning. Floor 15 is the first prestige milestone. Floors 16–30, their materials, crafted alloys and existing upgrades already ship in the repository. A release scoped to the first 15 floors for new content must still load a floor-24 save with its inventory, upgrades and unlocked floors intact. Include that case in release acceptance.

## 2026-11-30: owner corrections to this roadmap

The owner confirmed that two earlier decisions stand. Where this file,
`EXPANSIONS.md`, `ACCELERATED_PLAN.md`, the release checklists or the roadmap line
in `AGENTS.md` say otherwise, this section applies.

1. **World 1 is The Hollow, floors 1-30.** This replaces the budget of 15 floors
   and five ores/bars. Floors 16-30 and their materials belong to The Hollow, not
   to Emberdeep. The game stays in world 1 for now, so no Emberdeep floors are to
   be built.
2. **Every missing system is to be added.** The stages in
   [HANDOFF.md](HANDOFF.md) are in scope now, including systems that the release
   plan puts in a later release (relics, random equipment, companions,
   expeditions and others). Deferral of expansions does not hold those stages
   back. It does not lift the world 1 limit.

Release gates, independent review and the commerce rules still apply. Nothing
online or paid is connected without the owner's approval, and the proposed paid
gameplay boosts remain unapproved.
