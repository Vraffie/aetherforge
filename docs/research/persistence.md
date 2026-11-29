# Phase 14 — Persistence
Reopened the Reference A candidate key CSV, symbol registry and native ELF symbol table; inspected Reference B decoded method CSV. No actual player save was decoded.

Reference A has 45 consecutive candidate keys (indices 5025–5069), including currencies, ore/bar prefixes, core upgrades, four artifact groups, relics, perks, seeds, items, buffs, pets, quest experience/levels, drone upgrades/suits, bomb charges and workshop upgrades. Prefixes are not proven fields or types.

| Native function role | ELF symbol size (bytes) |
|---|---:|
| Save | 167640 |
| Load | 173324 |
| Legacy load | 64072 |
| Export | 2088 |
| Import | 1568 |
| Cloud safety backup | 3588 |
| Local safety backup | 2944 |
| Save trigger | 732 |
| Save alarm | 360 |

Reference B metadata identifies save revision, version number and data version accessors, scheduled autosave, load/apply-load, failure descriptions, legacy local saves, cloud retries, migration and sanitization methods. Separate migration names concern tutorial progress, research speedups, lifetime statistics and module slot levels. Names establish candidate responsibilities, not implementation behavior.

## Original Aetherforge proposal
Use portable versioned save envelopes with schema version, content version, monotonic revision, UTC timestamp, simulation cursor, RNG streams, state and checksum. Checksum detects accidental corruption, not malicious tampering. Write a temporary file in the same directory, flush where supported, atomically replace, retain rotating validated backups. Migrate sequentially on a copy, validate invariants, preserve original on failure and reject unsupported future versions without overwriting. Imports preview metadata and require confirmation; never execute imported code. Cloud sync is optional future scope: compare revisions and ancestry, preserve divergent copies and ask before choosing; do not use playtime alone as authority. Test truncated writes, disk full, corrupt checksums, interrupted migration, unknown IDs, duplicate offline rewards, divergent cloud state and cross-platform round trips. Actual serialization, encryption, migration semantics and conflict resolution of references remain unverified.

## Phase 20 addendum
Reference B declarations show one very large save type holding many lifetime statistics and loadout presets, plus cloud synchronization modes that include ignoring the cloud copy and forcing a local upload. Reference A has very large single save and load routines (sizes above). Candidate lesson, not a verified defect in either: give each Aetherforge domain its own versioned serializer inside the shared save envelope, and keep statistics and presets as separate sections.
