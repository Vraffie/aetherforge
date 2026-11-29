# Original design implications
Related issues: #17 tower integration, #18 cross-platform architecture, #19 code-generated art, #20 content scope.
Use Godot 4 typed GDScript with UI-independent deterministic simulation, versioned saves, stable content IDs and procedural vector graphics. Combine excavation, refining, modular defense, research, astronomy, anomaly harvesting and four prestige layers.
Use an explicit completion registry listing missing IDs and requirements. Regional modifiers should alter mechanics, not merely increase values. Define independent astronomy and defense progression with clear cross-system dependencies. Use original cost curves, bounded offline simulation, independently designed multiplicative modifiers with caps, and deterministic tests. Keep reset manifests explicit.
Provisional content targets: 100 ores, 100 bars, 60 alloys, 125 anomalies, 60 stars, 40 constellations, 120 artifacts, 100 tower modules, 500 research upgrades, 500 achievements. Additional astronomy, drones and companion quests are proposals, not approved scope or reference-game counts.
No reference assets, executable code or extracted content tables should be used in production. Validate balance through simulation and playtesting. Reconcile earlier architecture issues before implementation. The canonical GDD has not been replaced by this research note.

## Phase 20 implications (proposals, not approved)
These proposals do not change any owner decision.
- Unlocks: one visible registry with typed requirements.
- Offline: a declared policy per subsystem, inside the approved efficiency and duration rules.
- Modifiers: named groups with a stated stacking rule, and caps where groups multiply.
- Drops: roll on units produced, with bulk-equivalence tests.
- Loadouts: one shared preset format, decided before several systems need it.
- Statistics: one registry fed by simulation events, covering lifetime and per-run values.
- Saves: per-domain serializers in one versioned envelope.
- Bastion tiers: the candidate enemy formula already has a tier term. The decision on tier selection and per-tier milestones is recorded in GAME_DESIGN.md. Unlock rules there are a proposed detail, not a research result.

The research recovered no formulas or tuning values that would support changing Aetherforge's provisional numbers.
