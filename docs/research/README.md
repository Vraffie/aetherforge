# Reference research
Reference builds: Reference A 2.2.60 (GameMaker ARM64) and Reference B 29.2.3 (Unity IL2CPP ARM64). Research is static, not runtime-validated. Findings are not source-code recovery.
## Evidence levels
- Observed: package structure, metadata names, instruction counts.
- Candidate: semantic associations, inferred control flow, resource names.
- Proposed: original Aetherforge mechanics, not reference-game facts.
## Archive inventory
Local research archive contains 19 files: miner-symbols.txt, miner-completion-arm64.txt, miner-native-progression-map.csv, miner-prestige-points-arm64.txt, miner-resource-candidates.csv, miner-save-schema-candidates.csv, miner-star-spawn-arm64.txt, tower-gameplay-identifiers.txt, tower-types.csv, tower-methods.csv, tower-priority-methods.csv, tower-native-candidate-map.csv, tower-formula-audit.csv, tower-resolved-callgraph.csv and five Tower ARM64 disassemblies (enemy health, enemy damage, damage reduction, lab upgrade cost, instant completion cost). Raw archive and APKs are excluded from this public repository; keep them separately with appropriate permissions.
See miner.md, tower.md and design-implications.md. No exact reference economy or combat curve has been validated.

## Phase 20 — Systems mapping
Adds two narrower evidence types. Both describe what a package says or declares, not what it does at runtime.
- Stated: player-facing explanatory text in the package. It may be outdated or unused.
- Declared: types, enumeration members, fields and method signatures in recovered metadata. Method bodies are not available.

Findings are summarized in miner.md and tower.md, with consequences in design-implications.md. Detailed maps are kept with the private research archive.
