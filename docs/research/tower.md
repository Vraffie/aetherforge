# Reference B research
Unity IL2CPP metadata version 39; metadata ~11.1 MB, native library ~77.2 MB. Extracted 14,153 type definitions and 97,958 method records; selected 50 priority methods. Candidate main assembly table has 14,641 slots and 14,440 distinct executable addresses. Mapping uses metadata token indices and ELF relocations; independently validate semantic associations and function boundaries.
## Systems
Enemy categories, workshop, lab queues and speedups, cards and mastery, guardians, modules, perks, vault, milestones and special weapons are represented. Module categories include cannon, armor, generator and core. Some lab speedup costs reference remote configuration.
## Arithmetic
Candidate damage reduction contains multiplicative complements; seven factors were inferred, but source association and complete control flow remain unverified. Candidate lab cost method contains 25*x+25 in a loop; its meaning is unknown. Enemy health/damage functions contain substantial branching and arithmetic. Call graph: 152 direct call sites inspected, 42 named matches, 110 unresolved; 18 unique resolved destinations reported previously. Named dependencies include perks, vault benefits, module benefits and defensive effects.
## Phase 8: wave scaling
Mapped candidate Main.GetWaveBaseDamage (token 0x060011ac) to 0x1efd898, estimated span 1904 bytes, 27 floating multiplications, 10 additions, 45 direct calls; immediate floats 1 and 2.375. Main.GetWaveBaseHealth (0x060011ad) maps to 0x1efd070, estimated span 2088 bytes, 36 floating multiplications, 17 additions, 49 direct calls; immediate floats 1 and 1.5. These are static observations, not scaling formulas. Boundaries estimated from adjacent mapped pointers.
## Next
Resolve fields, helper calls, lookup tables, branches and validate against observed gameplay. Exact curves remain unknown.

## Phase 20 — Systems map (declarations)
A recovered type and signature listing has empty method bodies, so this section adds structure, not formulas. The main game assembly declares 155 enumerations.

### Declared structure
- Upgrades have three layers (in-run, persistent, enhancement), each split into attack, defense and utility. Timed research, grouped key-purchased trees and a further tech tree sit alongside.
- Excluding empty values: 11 currency types, 13 enemy types plus a separate mini-boss list, 9 ultimate abilities, 4 module slot types with 15 rarity steps, and 7 tournament leagues. Enumeration sizes are not verified content counts.
- Perks support automatic selection with ordering, bans and trade-off choices. Several systems have loadout presets. Many lifetime and per-run statistics are stored.
- Candidate structure: runs end and restart, with long-term progress through selectable difficulty tiers and per-tier milestones. A name search found no prestige-style reset method; one prestige-named reward selector has unknown purpose. A name search cannot prove absence.
- Research progress can be applied from a timestamp after absence, and idle-time fields and an offline panel exist. Whether other rewards accrue offline, and any cap, are unknown.

### Live configuration and trust
Method names indicate that remote configuration can update some research speed-up costs and mini-boss chances and drops, so values read from a package may differ from live values. Server time, cheat-suspicion flags and several cloud synchronization modes are also declared. Their behavior is unverified.

### Monetization signals
An advertising currency, an ad-watching mission type, purchase-based unlocks and a purchasable milestone track are declared.
