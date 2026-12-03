# Floors to 250

## 2026-11-30: build plan

Status: a plan being built in stages. All numbers for floors past 30 are untested
until a simulation says otherwise. This replaces the floor-30 limit. Floors 1–30
do not change.

### Shape

The regions in [GAME_DESIGN.md](GAME_DESIGN.md) cover floors 1–240, 30 floors
each. Floors 241–250 are the first ten floors of a ninth region, which the draft
in [WORLD_DESIGN_500.md](WORLD_DESIGN_500.md) has not finished. One ore lasts
three floors, as in the Hollow.

### How the new floors scale

- **Rock health steps with the ore.** Past floor 30 the three floors of an ore
  share one health value, and each new ore multiplies it. This starts at 1.56,
  the same average rise as 1.16 a floor.
- **A new region is a bigger step.** Its first ore has an extra multiplier,
  starting at 2 and tuned by simulation.
- **Floors open by clears.** Past floor 30, a floor also needs a total number of
  floor clears that grows with the floor number. It starts at five times the
  floor number. The count must survive a Reforge.
- **Guardians still gate.** One every third floor, with the same health and
  armour rules. Rewards are bars of that floor's ore and Cogs by the current
  formula. No new unlocks are invented.

### Player damage

Rocks grow by multiplying, so damage must too. The pickaxe goes on past level
40, four levels for each new bar. Each of those levels multiplies damage so that
four of them match one ore step, and a region's first levels also match its jump.
Existing bonuses multiply on top, as now.

### Stages

Each stage passes the full check and is committed before the next starts.

1. Record floors 1–30: rock health, guardian health and armour, pickaxe cost and
   damage.
2. Large numbers, as planned in [BIG_NUMBERS.md](BIG_NUMBERS.md), with the new
   save version.
3. One floor table: regions, ore layers, health and clear gates.
4. Ores, bars and names for the new layers, and the screens that list materials.
5. Pickaxe past level 40, then guardians 11–83.
6. Reforge pay past floor 30, checked by simulation.
7. A backdrop for each new region.
8. Pacing runs to floor 250, then tuning.

Names for new ores are placeholders. New alloys, new region mechanics and the
later prestige layers are not part of this.

## 2026-11-30: ores in pairs, and subthemes

This replaces "one ore lasts three floors" past floor 30. It is a plan and is not
built. Floors 1–30 keep one ore per three floors.

### Ores past floor 30

- **Floors work in pairs.** Each floor has two ores. The first floor of a pair is
  80% the ore already known and 20% the new one. The second is 50/50.
- **The next pair moves along by one.** It keeps the newer ore and adds the next.
  Floors 31–32 are Hollowgold and the first new ore, floors 33–34 are the first
  and second new ores, and so on.
- **Rock health belongs to the ore**, not the floor. Each new ore's rocks start
  at 1.35 times the one before, which keeps the planned rise of about 1.16 a
  floor. The average per floor then rises in uneven steps. A new region's first
  ore keeps its extra jump.
- Clear gates and guardians are unchanged.

**Open:** this needs 110 new ores for floors 31–250, one every two floors. The
regions table in [GAME_DESIGN.md](GAME_DESIGN.md) plans fewer. Options are to
make that many ores, or to let later regions reuse earlier ores as marked
variants. This also decides how many bars there are and how the material screens
look, so it must be settled before stage 3.

### Subthemes

Every five floors (1–5, 6–10 and so on) has its own subtheme, drafted in
[WORLD_THEMES.md](WORLD_THEMES.md). The floor table in stage 3 holds the subtheme
of each block. Five-floor blocks do not line up with guardians (every third
floor) or with the Hollow's three-floor ores. They line up with the ore pairs and
regions every ten and thirty floors. A subtheme changes only the look.

## 2026-12-03: the unlock track to floor 250

Status: data and a test only. Nothing reads it yet, and floors past 30 do not
exist in the game, so no unlock can be earned. All numbers are placeholders.

The table is `content/unlock_track.gd`; `tests/unlock_track.gd` checks it.

- **Permanent.** One unlock for each guardian from the 11th to the 83rd
  (floors 33–249). The first ten stay as in `content/ladder.gd`. Each region
  repeats ten slots: ore research, damage research, a skill point, a vein slot,
  a Great Heirloom, refining research, a Bench setting, a Bastion limit, Cogs
  research and a region keystone. The Last Forge's three guardians give ore
  research, a Bastion limit and the final keystone. Research amounts grow with
  the region.
- **Temporary.** A run boon opens at the first floor of each of the 50
  subthemes and lasts until the next Reforge. A run carries one boon for the
  Hollow and one more for each region reached (`boon_slots`). Amounts rise
  inside a region and with the region.
- **Art.** Each subtheme names its backdrop. Only the six Hollow backdrops
  exist (`built`); the rest are planned.

Needed before it works: floors past 30 (stages above), then a rule that reads
the table, a saved list of picked boons, and a screen to pick them.
