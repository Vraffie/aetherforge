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
