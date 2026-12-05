# Region gates: how depth opens the game

Status: **data and rules only**, in `content/region_gates.gd`, checked by
`tests/region_gates.gd`. Only the Effigies screen reads it, to show them. Every number is a
placeholder to be tested. The Hollow (floors 1 to 30) keeps `content/ladder.gd`
and is the first region to wire.

## Map

```mermaid
flowchart LR
  H[Hollow 1-30] -->|Seal| E[Emberdeep 31-60<br/>Furnace Line]
  E -->|Seal| R[Reach 61-90<br/>Expeditions, Crew]
  R -->|Seal| Z[Resonant 91-120<br/>Anomalies]
  Z -->|Seal| A[Astral 121-150<br/>Observatory]
  A -->|Seal| F[Rift 151-180<br/>Spellcraft]
  F -->|Seal| C[Clockwork 181-210<br/>Automation Line]
  C -->|Seal| O[Origin 211-240<br/>Reality Bench]
  O -->|Seal| L[Last Forge 241-250]
  B[Bastion tier record] -.->|needed for| H & E & R & Z & A & F & C & O
  W[Works 6 of 8] -.->|needed for| E & R & Z & A & F & C & O
  R -.->|bars, ore back| E
```

A region: Pressure on entry, relief from guardians 3, 5, 9 and 10, the deep half
from region floor 16 with its Hazard, ward from guardian 6. A picture with the
whole chain is in the private maps folder.

## Why this exists

A flat list (one percentage per guardian) reads as a ladder: depth is the only
axis and every reward feels the same. The aim is a map instead. Depth decides
*when* a region opens; the region then opens whole systems, asks for work in
other systems, and holds a few announced walls. The economy stays earned-only:
nothing here is bought.

## A region (30 floors, 10 guardians)

1. **Pressure.** Entering a region cuts the ore haul there (not speed, so idle
   gains stay honest). Emberdeep 20%, then 25, 30, 35, 40, 45, 50, and 55% in the
   Last Forge. Guardians take it off in four quarters.
2. **The deep half.** From region floor 16, rock health is four times higher and
   one **Hazard** applies, a different one in each region (Scald, Lost trail,
   Echo, Drift, Surge, Jam, Unmake). Each has a ward that a guardian gives.
   Emberdeep's Scald is live: on floors 46-60 every fifth rock broken vents and
   pauses the auto-strike and the automatons for two seconds (40 ticks), until
   guardian 16 (its ward, floor 48) is beaten. Time away keeps the measured rate,
   which already includes the pauses. A Reforge clears a pending vent, and a
   saved vent is never longer than one. The other Hazards are named only.
3. **Ten guardian rewards with fixed roles:** opens the system, a slot, Pressure
   quarter, a method to choose, Pressure quarter, the ward, a reward that needs a
   Bastion tier, a cap raised in another system, Pressure quarter, and the
   keystone (also the last quarter). Each also gives a small step (4% times the
   region number). The Last Forge has three: opens, method, keystone.
4. **Works.** Eight goals, quick and long in turn: haul, clear a floor three
   times, bring bars from the region before, reach a Bastion wave, reach the
   deep half in one run, refine the alloy, bring ore from two regions back,
   Reforge twice from inside. Two send the player back.
5. **The Seal** opens the next region: the last guardian beaten, six of eight
   Works, and the Bastion record for that tier (tier 2 wave 25 for Emberdeep,
   rising a tier per region). Its reward is that region's **Mastery**, live for
   every region: ore from the sealed region's floors pays x1.5 for good (on top of
   the farm bonus; a sealed region has no Pressure left).

## Systems opened, by region

Emberdeep: Furnace Line. The Forgotten Reach: Expeditions and Crew. Resonant
Expanse: Anomalies. Astral Vault: Observatory. Aether Rift: Spellcraft. Clockwork
Dominion: Automation Line. Origin: Reality Bench. The Last Forge: all of them in
one line. Bastion rewards are the cross-system gates, one per region.

## Walls

The deep half of each region, and a bigger guardian health step before regions 2,
4 and 8 (the gates of the later resets). A wall is shown before it is reached.

## Run boons

A run is offered three boons at the first floor of each of the 50 subthemes. Each
is a rule change, not a percentage of everything, from three families per region
(27 families, six tiers, amounts linear in the tier). A run holds one slot per
region reached and keeps them until the next Reforge.

## Effigies and Colossi

Buffs only: no Work, Seal or guardian reward asks for one, so they never gate progress.
They are gated by world instead. Entering a region opens its Effigies and its Colossus.

- **Count:** nine in the Hollow; worlds after it add six of their own, so fifteen each.
- **Upgrades:** each Effigy is cast, then tempered, then hallowed. Tempered pays twice the
  cast buff and hallowed three times, and hallowed adds a third effect (a cap raise or a new
  option).
- **Per world, not per Effigy:** you buy a step for the world, not for a chosen Effigy. The Effigy
  that gets it is picked at random among those still at the world's current tier. Every Effigy of
  the world must be cast before any is tempered, and every one tempered before any is hallowed.
- **Steps:** the Hollow has 9 Effigies x 3 tiers = 27 steps; each later world has 6 x 3 = 18
  (171 in all). The nth purchase of a tier costs more (`effigy_cost`).
- **Counting:** a tempered Effigy counts as an extran Effigy for "per Effigy owned" bonuses.
- **Effects:** most Effigies give two effects: a multiplier and a cap or system effect.
- **Price:** ore, growing 1.4 times per purchase; tempered costs 30 times and hallowed 1000 times
  the cast price. A cast Effigy at the Hollow is +40%, up to +200% in the Last Forge.

No Effigy is repeated. The Hollow has nine; each later world has six of its own (57 in all), each with
its own name and effects. A world opens its Effigies when you enter it, but every Effigy's effect applies in
all worlds. Each has a main effect (a percent), a second effect (a count) and, once hallowed, a third
(an option). All of them are in `content/region_effigies.gd`.

Data: `EFFIGY_KINDS`, `WORLD_EFFIGIES`, `EFFIGY_TIERS` and `MARKS` in `content/region_gates.gd`.

## Numbers and pacing

Works amounts grow by about 15 times per region (`ore_scale`): thousands in the
first region, billions in the middle and trillions in the Last Forge. Income has
to grow the same way, so the amounts only make sense with a matching income curve.
Going back to an earlier region pays a fifth of the current rate.

`tools/region_pacing.gd` is a paper model of the whole run, checked by
`tests/region_pacing.gd`. With the current placeholders it gives about 234 active
hours (planned band 160 to 260), by region: 8, 11, 23, 18, 36, 26, 30, 35, 48.
The dips and peaks are the walls before regions 2, 4 and 8. It is a guess to keep
the tables honest, to be replaced by a measured run once floors exist.
Bastion wave records for the Seal run from 20 (Hollow) to 65 (Last Forge).

## Next

Wire the Hollow as the pilot: read `ROLES` for guardians 1 to 10, offer boons at
its six subthemes, show Pressure and the Seal on a region screen.

### Colossus price

One per world, built once for ore: `colossus_cost(region)` is as much as the world's whole Effigy set
(`effigy_set_cost`: every step of every tier). It opens when the world is entered and gates nothing.
The Hollow shares the first ore scale with world 2, so its Effigies are priced a fifteenth lower (`effigy_scale`); every world is dearer than the one before. Its percent is in `MARKS` (`colossus_percent`, 60 to 300).

### Art

`art/effigy_art.gd` draws every Effigy and Colossus in code, like the rest of the game's art. Each Effigy is
one monument on a named plinth, with a silhouette no other Effigy of its region has
(`tests/region_gates.gd` checks it). A tier changes that same figure: cast is plain iron, tempered adds the
world's colour and studs, hallowed adds a halo and sparks. The Effigy screen shows one grid per region, three
across; pressing a card shows its costs under that row. Buying an Effigy is not built yet, so the game only
shows them cast.

Each world's Colossus has its own
silhouette (arch, tower or standing stones) in the world's colour.
