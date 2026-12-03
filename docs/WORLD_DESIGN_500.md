# Aetherforge — a design for 500 floors (draft)

Status: **draft for the owner, 2026-11-30. Nothing here is approved or built.** The
game stays in World 1 (floors 1–30), and scaling to 500 is a possibility, not a
commitment. This sets no stats, rewards or balance and gives no playtime estimate.
Floors 1–240 are the existing plan ([GAME_DESIGN.md](GAME_DESIGN.md#world-and-progression),
[themes draft](WORLD_THEMES.md)). Everything past 240 is a new proposal.

## Shape

Sixteen regions of 30 floors, then a 20-floor finale, in three acts.

| Act | Floors | Regions | What it is about |
| --- | --- | --- | --- |
| I. The Descent | 1–240 | 8 (planned) | Finding the source of Aether. Ends at Origin and Genesis. |
| II. Beneath the Source | 241–390 | 5 | What lies under the first forge, and what it was built to hold down. |
| III. The Heart | 391–480 | 3 | The world turns inside out towards its centre. |
| Finale | 481–500 | — | The last descent. |

Each act should stand as an ending, so the game can ship and stop after any of them.

## Regions

Floors 1–240 are described in the themes draft.

| # | Region | Floors | Accent |
| --- | --- | --- | --- |
| 1 | The Hollow (built) | 1–30 | one per ore |
| 2 | Emberdeep | 31–60 | furnace orange |
| 3 | The Forgotten Reach | 61–90 | bone and faded ochre |
| 4 | Resonant Expanse | 91–120 | resonance violet |
| 5 | Astral Vault | 121–150 | starlight pale gold |
| 6 | Aether Rift | 151–180 | aether teal with violet |
| 7 | Clockwork Dominion | 181–210 | brass |
| 8 | Origin | 211–240 | white, one teal core |
| 9 | The Last Forge | 241–270 | white-hot, with each earlier accent in turn |
| 10 | The Stillwater Deeps | 271–300 | deep water blue-green |
| 11 | The Rimebound Silence | 301–330 | pale ice blue |
| 12 | The Rootworld | 331–360 | leaf and blossom |
| 13 | The Blightmarrow | 361–390 | sick yellow-green |
| 14 | The Inverted Sky | 391–420 | dusk rose |
| 15 | The Unmade Archive | 421–450 | ink and parchment |
| 16 | The Worldheart | 451–480 | deep crimson |
| — | The First Strike | 481–500 | white and ember, the opening colours |

Accents stay accents over the neutral palette: shapes shaded by the one light
(UI_DESIGN.md, "Lighting"), with a still frame under Reduced motion. The final colours need a contrast
and colour-vision check, because 17 accents cannot all be told apart by hue. Shape
and motion must identify a region as well.

### Act II

| Region | Premise | Mine | On the guardians | In motion |
| --- | --- | --- | --- | --- |
| The Last Forge | After Genesis, one forge is still lit under the first. | Anvil plateaus; channels carrying metal from every region. | One motif from each earlier region in turn | each region's motion returns; the finale carries all |
| The Stillwater Deeps | The water used to quench the first forge has never moved since. | Flooded shelves, still pools, drowned stairs. | water lines and shells (**tide** art) | rising bubbles, slow swells |
| The Rimebound Silence | Past the water, heat itself runs out. | Ice vaults with old things held inside. | ice crystals (**frost** art) | drifting flakes, creeping rime |
| The Rootworld | Something living grew down here to reach the warmth above. | Root halls, hollow trunks, spore beds. | growths and blossoms (**bloom** art) | falling petals, drifting spores |
| The Blightmarrow | The roots are dying from below. This is what they were holding back. | Split stone, seeping seams, husks. | sacs and seeps (**venom** art) | bubbling, slow drips |

The four art themes that the themes draft would drop (tide, frost, bloom and venom)
all get a home here.

### Act III and the finale

| Region | Premise | Mine | On the guardians | In motion |
| --- | --- | --- | --- | --- |
| The Inverted Sky | A sky under the rock, with its ground overhead. | Hanging ledges, cloud below, stone rain. | tethers and floating weights (new) | slow rising, tethers swaying |
| The Unmade Archive | Everything the makers knew was thrown down here to be forgotten. | Stacked tablets, broken indexes, loose pages. | inscribed slabs and loose leaves (new) | pages turning; marks appearing and fading |
| The Worldheart | The world has a pulse, and the digging has reached it. | Dense, veined walls that move together. | exposed veins and a second core (new) | one shared heartbeat, faster on lower floors |
| The First Strike | The first blow ever struck is still falling. The player finishes it. | The Hollow's first floor again, at an impossible size. | all sixteen motifs, a few at a time | slows as the floors deepen, still at floor 500 |

## Guardians

- One every third floor, as now: floors 3 to 498.
- Floor 500 is not a multiple of three. Proposal: the last guardian stands on floor
  500 instead of 498, as the one exception. That gives **166 guardians**: 160 down
  to floor 480, then six on floors 483, 486, 489, 492, 495 and 500.
- Each region's last guardian is its finale and carries all of the region's motifs.
- 90 have names and art today. **76 are not named or drawn.**
- The title "Aetherforge, the Last Titan" is on floor 270 now. With 500 floors it
  reads as the final boss. Proposal: move it to floor 500 and give floor 270 a new
  name. Floor 270 is not playable, so no save is affected. All other names stay.
- "Each one more imposing" cannot rest on size alone. Over 166 steps the present
  size ramp would grow less than 1% of its smallest size per guardian, too little to
  see. Proposal: let size grow within each act, and add one lasting feature at each
  region (a limb pair, a crown tier, a second core). The 15 body families would
  each repeat about 11 times, so Acts II and III need new families, or new
  variations on the old ones.

## Ores, bars and alloys

The plan's 100 ores and 60 alloys are used up by floor 240. At the planned rate,
500 floors would roughly double them. Proposal: slow down after Genesis and make
each new material matter more.

| Floors | Ores | Alloys |
| --- | --- | --- |
| 1–240 (planned) | 100 | 60 |
| 241–480, 8 regions with 4 ores and 2 alloys each | 32 | 16 |
| 481–500 | 2 | 1 |
| **Total** | **134** | **77** |

Between new ores, deeper floors would use richer seams of known ones, and recipes
would reach back to earlier materials. The content targets in GAME_DESIGN.md (2835
entries) cover 240 floors. No new targets are proposed for the other systems yet.

## Prestige and completion

The plan has four layers (Reforge 15, Ascension 60, Transcendence 120, Genesis 240,
provisional), with Genesis as the final completion goal. Proposal: add **no new
layer**. Genesis stays at 240 as the end of Act I and becomes the layer that Acts II
and III are played through, with deeper floors paying more. Final completion moves
to floor 500, and each act keeps its own completion total, so that adding an act
never lowers a total already reached. What Genesis keeps and resets is still open.

## Numbers: the first thing to fix

Rock health is `ceil(8 × 1.16^(floor−1))`, and a guardian has 15 rocks of health.
Carried downward unchanged:

| From about floor | What breaks |
| --- | --- |
| 155 | guardian damage no longer fits the save's 12-digit limit |
| 174 | rock health passes one million million, the cap some counters use |
| 217 | guardian health is no longer exact as a decimal (floating point) number |
| 263 | guardian health no longer fits a 64-bit whole number |
| 500 | a rock would have about 10^33 health |

So this limits the **existing 240-floor plan too**, not only 500 floors.

| Option | Effect |
| --- | --- |
| A. Gentler growth below floor 30 (recommended) | Floors 1–30 do not change. At 7% a floor from floor 31, a floor-500 rock has about 3.8 × 10^16 health and the last guardian about 5.7 × 10^17. Both fit a 64-bit whole number, with about 16 times to spare. |
| B. Keep 16% and add a big-number type | Keeps the planned curve. Every health, damage, price, stock and save value that grows with depth must change type, along with how numbers are shown. |
| C. Restart the scale in each act | Numbers stay small, but each act needs its own conversion of damage and materials, which players may feel as lost progress. |

With option A, values still pass 12 digits near floor 305 for guardians, so save
checks and counter caps must be raised. Values past about 9 × 10^15 must be saved
as text, because JSON numbers lose exactness there. Damage multipliers and prices
must also fit under the same ceiling. 7% is a size check, **not a balance result**:
pacing would need its own simulation. GAME_DESIGN.md lists number representation
as not yet approved.

## What to build first, if this goes ahead

1. Choose the number approach, before anything below floor 30.
2. Make floors, regions, guardians and ores come from one data table, so that adding
   a region does not mean editing fixed limits in code (30 floors, 10 playable
   guardians, 90 in the roster).
3. Build and balance one region at a time, starting with Emberdeep. Do not draw
   art for Acts II and III until Act I plays well.
4. Replace the guardian drop-down with a list grouped by region before the roster
   passes 90.

## Decisions for the owner

1. Number approach: A (recommended), B or C.
2. Move the Last Titan to floor 500, and move the 498 guardian to 500?
3. Genesis as the end of Act I, with no fifth prestige layer?
4. About 134 ores and 77 alloys, or keep the planned rate?
5. Region names and themes: keep, change or reorder.

## Not covered

Names for the 76 new guardians, ore names, mine art, sound, Bastion enemies, new
systems for Acts II and III, rewards and pacing.

## 2026-11-30: expansion past 500

The owner may want to go further still. So 500 should be a milestone and not a
wall, and no floor count should be built in. Where this section differs from the
text above, it replaces it. It is a draft too.

### Numbers

Option A is no longer the recommendation. It only moves the wall: at 7% a floor,
guardian health stops fitting a 64-bit whole number at floor 542. At 5% it lasts
to floor 739, and at 3% to floor 1200. Any growth that compounds on every floor
reaches such a limit.

**Recommended: option B, a big-number type** (a mantissa and an exponent) for
health, damage, prices, stocks and anything else that grows with depth, saved as
text, with short forms on screen. It removes the depth limit. How fast values grow
then becomes a balance choice, and 16% or 7% can be decided by simulation. Floors
1–30 keep their formula and should give the same results, which tests must show.
The type changes saves and much of the simulation, so it is cheapest to do first,
while only 30 floors depend on the old one. Its cost on phones, above all in
offline catch-up, has to be measured.

### Shape

- Every region is 30 floors with 10 guardians, and every act ends a story but
  never the game.
- Drop the 20-floor finale and the exception at floor 500. In its place, region 17,
  **The First Strike**, covers floors 481–510 as an ordinary region. That gives
  **170 guardians**, one every third floor with no exception (80 not yet named or
  drawn), and passes 500. The alternative is to stop at 480.
- At 4 ores and 2 alloys for each region after 240, the totals at floor 510 are
  **136 ores and 78 alloys**.
- Later acts are added after the last one. Existing floors, guardians and saves are
  never renumbered.

### What must not be final

- **Names and titles:** keep "last" and "final" off anything that may be followed.
  Leave "Aetherforge, the Last Titan" unassigned until there is a true ending, and
  give floor 270 a new name. Existing names such as "The Final Sentinel" can stay.
- **Completion:** each act has its own total. There is no single "100% of the game"
  that a later act would lower.
- **Genesis:** it closes Act I and does not claim to end the game.

### Adding a region

A region should be data and art, with no change to the rules: its floor range,
names, ores, accent, motif, motion and ten guardians. Ids come from the region and
a place within it, not from a position in one long list. Tests should build a made-up
region far down and check that the game, saves and screens still work. Past about
17 regions, accent colours will repeat, so a region's identity has to rest on
shape and motion. Hand-made content is the real limit: each region needs new art,
materials and balance.

### Decisions, replacing 1 and 2 above

1. Number approach: big-number type (recommended) or a capped depth.
2. End the current plan at floor 510 (recommended) or 480, with no finale exception.

## 2026-11-30: number type

[BIG_NUMBERS.md](BIG_NUMBERS.md) replaces the big-number type recommended above.
Compounding values will use ordinary 64-bit decimals, which hold 16% a floor to
about floor 4,750. The rest of the section above still stands as a draft.
