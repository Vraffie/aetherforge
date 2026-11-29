# Phase 11 — Prestige and reset mechanics
Reference A static ARM64 audit. Six symbol ranges were disassembled using llvm-objdump; sizes from native symbol map. Counts are instruction call sites, not runtime frequencies.

| Function role | Bytes | Direct calls | Indirect calls |
|---|---:|---:|---:|
| Standard prestige | 8576 | 276 | 16 |
| Reward calculation | 2236 | 76 | 1 |
| Event prestige | 4548 | 117 | 21 |
| Event requirement | 372 | 11 | 1 |
| Affordable event ranks | 1340 | 50 | 2 |
| Automatic timer | 892 | 18 | 3 |

Standard prestige directly calls reward calculation once, challenge progress seven times, world-specific quest completion three times, collectible rolls twice, task progress, speedrun challenge, variable initialization, bank update and resource regeneration once each. Reward calculation calls challenge progress three times and includes formatting and popup calls; it cannot be assumed pure. Event prestige calls save once. Branch conditions, field identities, actual reward curve and retained state remain unresolved.

## Original Aetherforge contract (proposal)
Four layers: Reforge (floor 15), Ascension (60), Transcendence (120), Genesis (240). These thresholds are original provisional design targets. Implement pure preview returning eligibility, rewards, reset manifest, retained IDs and state revision. Apply atomically only if revision still matches; update challenge and collection progress through idempotent events; persist transaction and recover safely after interruption. Explicit per-layer retention policy for currencies, research, inventory, automation, records and collections; default deny new fields until classified. Auto-prestige uses same command and eligibility rules with user-defined thresholds and cooldown. Event resets have isolated state. Test preview/apply equality, repeated commands, stale preview, failed save, migration, offline auto-prestige bounds, nested reset ordering and completion invariants. No exact reference formula or field-level reset policy is claimed.

## Phase 20 addendum
Reference A text states that its bonus resource survives prestige. A separate reset message lists level and ordinary resources but does not identify its reset layer, so no retention matrix can be derived. For Reference B, a method-name search found no prestige-style reset; see the candidate run-and-tier structure in tower.md. The Aetherforge retention matrix remains an original design task.
