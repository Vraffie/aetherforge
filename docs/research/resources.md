# Phase 15 — Resource acquisition
Verified locally against Reference A extracted candidate CSV, ELF symbol table and fresh llvm-objdump ARM64 disassembly of seven exact FUNC ranges. The CSV has 87 entries at indices 4919–5005: 85 resource-name candidates and two placeholders. These are not proven obtainable materials.

| Role | Bytes | Direct BL sites |
|---|---:|---:|
| Unlock query | 1312 | 42 |
| Regional selection | 4312 | 128 |
| Unlock update | 1944 | 68 |
| Vein rate | 3364 | 119 |
| First-floor ore | 1044 | 39 |
| Resource spawn | 6172 | 211 |
| Vein zone | 2572 | 66 |

Named direct calls: spawn calls free-tile selection, resource-type lookup and unlocked-index query once each; unlock update calls resource-type lookup and availability check once each; first-floor ore calls vein-zone lookup once. These establish dependencies, not exact branch conditions, probabilities, floor thresholds or drop quantities. No runtime acquisition table recovered.

## Original Aetherforge design proposal
Use independent material definitions with stable IDs, region/floor eligibility, weighted spawn pools, node durability, yield ranges, recipe dependencies and unlock predicates. Separate eligibility from discovery and ownership. Filter eligible entries before weighted sampling; define explicit empty-pool fallback. Keep resource RNG separate from combat and visuals. Validate every material has an obtainable source, every required recipe has reachable inputs, and all mandatory progression paths remain viable without rare random drops. Provisional target: 100 ores, 100 refined bars and 60 alloys across eight regions; these are original targets, not source counts. Add deterministic fixtures for floor boundaries, empty pools, full grids, unlock transitions, seeded distribution and offline production. Do not publish extracted resource names or proprietary tables.