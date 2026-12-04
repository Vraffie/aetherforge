# Large numbers

## 2026-11-30: plan on ordinary decimals

Status: a plan. Nothing here is built, and World 1 (floors 1–30) stays the only
playable world.

### Decision

Values that compound with depth become ordinary 64-bit decimals (GDScript
`float`). They reach about 1.8 × 10^308 and keep 15 to 16 significant digits.
Screens show large values in short or scientific form.

No custom mantissa-and-exponent type for now. At 16% a floor, a decimal holds rock
health to about floor 4,769 and guardian health to about floor 4,751 (computed,
not simulated). Update 2026-12-04: rocks now grow 25% a floor, so that limit is
near floor 3,160; see "The cap" below. A custom type becomes worth its cost only if the game gets near
there. This replaces the big-number recommendation in the 2026-11-30 section of
[WORLD_DESIGN_500.md](WORLD_DESIGN_500.md). The test-only integer type in
`core/amount.gd` from [NUMERICS.md](NUMERICS.md) is not needed for this.

### Why a change is needed

Today these values are whole numbers, and limits appear well before the type runs
out (at 16% a floor):

| From about floor | What breaks |
| --- | --- |
| 155 | saved guardian damage passes its 12-digit limit and is silently dropped |
| 174 | rock health passes one million million, the cap some counters use |
| 217 | guardian health is no longer exact as a decimal |
| 263 | guardian health no longer fits a 64-bit whole number |

### What changes type

| Values | Type |
| --- | --- |
| Rock health, and the health left on each rock | decimal |
| Guardian health, armour and damage already dealt | decimal |
| The player's damage chain: pickaxe, automatons, kegs | decimal |
| Bastion enemy health and damage (today capped at 10^15) | decimal |
| Statistics totals that add up damage or health | decimal |
| Floor numbers, ticks, cooldowns, levels, counts of things | whole |
| Cogs from rocks and guardians (grow in a straight line) | whole |

Wallets and stock stay whole. Prices, goals, prestige currency and farm rewards
have not been checked yet. Stage 1 checks each one, and any that compounds with
depth moves to the first group, together with the wallet that pays it.

### Rules

1. **Floors 1–30 must not change.** Before any code changes, record rock health,
   guardian health and armour for floors 1–30, and the outcome of scripted runs.
   Tests compare the new code with that record.
2. **Whole values stay whole.** While a health or damage value is small enough to
   be exact, it is rounded as it is today.
3. **Same input, same result.** Offline catch-up must match live play. Basic
   decimal arithmetic is repeatable, but `pow` may differ in the last digit
   between devices, and rounding up can turn that into a difference of 1. Compare
   with the recorded values, and use a table or repeated multiplication if they
   differ. Other platforms are not yet verified.
4. **Tiny hits.** Past about 15 digits, a hit far smaller than the target's health
   can leave the total unchanged. Such a hit must be shown as no damage, and no
   loop may wait for it to finish a target.
5. **Never infinity or "not a number".** Check both on load and after the largest
   multiplier chains.
6. **Fail loudly.** A saved total that cannot be read must never be replaced by
   zero without saying so. Today guardian damage and statistics both can be.

### Saves

- Large values are saved as text that reads back as the same number. JSON numbers
  lose exactness above about 9 × 10^15, and the current counter reader only
  accepts whole 64-bit values.
- This needs a new save version. Version 6 saves must load, with their values
  unchanged, and the old file is backed up before the first write.
- Tests load saved version 6 files, and a deep test state, then save and load
  again and compare.

### On screen

- A number setting with Standard (suffixes), Scientific (`1.23e24`) and
  Engineering (`123e22`, exponent in steps of three).
- Standard keeps today's suffixes and switches to the scientific form where they
  run out, at 10^21.
- Health bars are drawn from a ratio of two values, so their size does not matter.
- Check that the longest form fits the current chips and rows on a narrow phone.

### Stages

Each stage passes the full check before the next starts.

1. Record floors 1–30 and check every remaining value for compounding growth.
2. Number display and the notation setting.
3. Rock health and the player's damage chain.
4. Guardians, Bastion and statistics.
5. The new save version and migration.
6. Measure offline catch-up and screen cost, on a phone if possible.

### After that: not decided here

Larger numbers do not make deeper floors playable. Today's damage upgrades have
caps, so floors past 30 need a source of damage that grows with depth, and a
growth curve tested by simulation. Two shapes are worth comparing: the same growth
on every floor, as now, or steps at each new ore layer with a larger jump at each
new region. Neither is chosen.

## 2026-11-30: what is built

Rock health, guardian health and armour, and the damage from the pickaxe,
automatons and kegs are now decimals. The save is version 7. Floors past 30 are
still not playable. Where this section differs from the plan above, it replaces it.

### Saves and screens

- Rock health and guardian damage are saved as text. Below 2^53 it is the plain
  digits, so older guardian damage reads as it is. Above, it is
  `<mantissa>p<power>`, meaning mantissa × 2^power.
- Versions 1–6 still load. Before the first write over one, the file is copied to
  `<save>.v<version>-backup`, which is never rotated out or rewritten. If the copy
  fails, nothing is written.
- Version 7 refuses a save whose rock health or guardian damage cannot be read.
  Older versions keep their old handling, where unreadable guardian damage is
  dropped. A version 7 save does not load in older builds.
- Settings has the notation choice, kept on the device. Engineering steps the
  exponent by three: `1.23e24`, `12.3e24`, `123e24`. This replaces the `123e22`
  example above.
- A hit too small to change a total counts as no hit.

### Left as it was

- **Bastion** stays in whole numbers, capped at 10^15. Its enemies do not depend
  on mine floors, and converting it would touch run replays and the run format.
  It needs its own change.
- **Statistics** totals are counts, so they stay whole. Unreadable statistics are
  still dropped without a message, which rule 6 does not allow.
- **Cogs and guardian bar rewards** grow in a straight line and stay whole.
- **Reforge pay and prices** are not fully checked for growth with depth.

### Checked

With Godot 4.7.2: the recorded values for floors 1–30 match, three simulated
campaigns up to floors 15 and 30 gave the same results before and after, and the
new rounding matches the old whole-number rounding in the tested range.

Not checked: Godot 4.4.1, other platforms (including `pow` past floor 30), offline
catch-up and screen cost on a phone.

### The cap

Health and damage stop at `Large.MOST` (10^300). The two roundings, `below`, the
text form and the rock and guardian health curves all go through `Large.bounded`,
which also turns "not a number" into zero. So no value that is saved can be
infinite, and the largest multiplier still gives a finite product. Without the cap,
rock health would have become infinite near floor 3,160. Floors 1–30 are
unchanged. An unreadable saved total is still refused (rule 6).
