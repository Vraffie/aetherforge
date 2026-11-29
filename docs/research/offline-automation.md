# Phase 13 — Offline progression and automation
Reference A: seven exact ELF FUNC symbol ranges inspected with llvm-objdump ARM64 disassembly. Counts are static instruction sites, not execution frequencies.

| Role | Bytes | Direct BL | Indirect BLR |
|---|---:|---:|---:|
| Ore production | 45168 | 1712 | 83 |
| Event rewards | 30312 | 1088 | 112 |
| Explosives and drones | 24404 | 911 | 37 |
| Astronomy | 15056 | 555 | 36 |
| Auto prestige timer | 892 | 18 | 3 |
| Auto refine eligibility | 868 | 27 | 0 |
| Event elapsed time | 676 | 19 | 1 |

Named direct dependencies: ore calculation calls average multiplier, first-floor ore, floor clears, vein zone and spawn rate, partial multiplier. Drone calculation calls equipment, cooldown, active/fueled checks, bomb timers, collectible effects and rounding. Astronomy calls average and combined multipliers, collectible effects, partial multipliers and challenge progress. Event rewards call chance and rounding helpers; elapsed-time function calls server Unix timestamp helper. Auto refine calls automation type and upgrade level helpers. These establish static dependencies only; actual rates, caps, branches, clock trust and online/offline equivalence remain unverified.

## Original Aetherforge proposal
Use a deterministic event-driven scheduler with stable ordering (time, priority, sequence), persisted RNG streams, fractional production carry and explicit input/energy/fuel constraints. Batch only mathematically equivalent intervals; stop at resource depletion, unlock, timer expiry, inventory cap or rule change. Separate mining/refining, astronomy, anomalies, expeditions and defense policies. Provisional caps: production 24–72 hours, defense 2–8 hours; validate via balance tests. Clamp negative elapsed time, detect clock anomalies without assuming cheating, use monotonic time during sessions and persisted UTC across restarts. Commit state and consumed time atomically, idempotent recovery, bounded work per resume, progress UI and categorized reward summary. Auto prestige is opt-in and bounded. Test partition invariance, seeded replay, depletion, simultaneous events, clock rollback, long absence, interrupted save, duplicate resume and cap boundaries. This is original design, not recovered source behavior.

## Phase 20 addendum
Reference A player-facing text describes a different offline rule per system: one replays missed ticks and is called equal to online play, one banks actions at a fixed rate for processing at login, and others derive gains from upgrades and progress. Spending timed buffs and helper fuel offline is optional. Reference B declarations confirm only a timestamp-based research catch-up by name. Neither is runtime-validated. See miner.md and tower.md.

Proposal: each Aetherforge subsystem declares its offline policy (exact replay, reduced rate, banked actions or paused) and which timed resources it consumes. This must fit inside the approved offline efficiency and duration rules in GAME_DESIGN.md and does not change them.
