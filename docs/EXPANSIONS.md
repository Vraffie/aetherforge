# Aetherforge — expansion roadmap

Owner correction, 2026-11-30: world 1 is floors 1-30 and missing systems are not deferred. See [the correction](IMPLEMENTATION.md#2026-11-30-owner-corrections-to-this-roadmap).


## Release strategy
Deliver a standalone base game followed by seven free expansions. The Hollow is the only active product scope; later expansions are backlog, not commitments. Preserve the existing architecture and design vision, but defer implementation until the preceding release is playable, tested and reviewed. Each expansion introduces a distinct environment, gameplay mechanic and progression goal. Player feedback may change future scope.

| Release | Cumulative floors | Prestige layers | AI-assisted planning window | Additional gameplay target |
|---|---:|---:|---|---|
| Base: The Hollow | 15 | 1 | 4–8 weeks | 3–10 hours |
| I: Emberdeep | 60 | 1 | 3–5 weeks | 10–25 hours |
| II: The Forgotten Reach | 90 | 1 | 3–5 weeks | 20–50 hours |
| III: Resonant Expanse | 120 | 2 | 4–6 weeks | 30–75 hours |
| IV: Astral Vault | 150 | 2 | 3–5 weeks | 40–100 hours |
| V: Aether Rift | 180 | 3 | 4–6 weeks | 50–150 hours |
| VI: Clockwork Dominion | 210 | 3 | 4–6 weeks | 75–200 hours |
| VII: Origin | 240 | 4 | 4–8 weeks | 100–400+ hours |

All quantities, durations and windows are planning targets, not validated balance or delivery forecasts. Emberdeep's cumulative 60 includes expansion of Hollow from 15 to 30 floors plus 30 Emberdeep floors; this is a proposed interpretation of the existing 30-floor regional design. Exact prestige gates remain subject to design review.

## Base game — The Hollow
An ancient underground forge awakens. Excavation, refining, pickaxe upgrades, automatic Bastion defense, basic research and automation, first guardian and Reforge.

### Acceptance checklist
- [ ] 15 playable mining floors, fixed composition, replay and first-clear reward integrity.
- [ ] 5 ores and corresponding refined materials.
- [ ] Satisfying procedural graphics and animations.
- [ ] Responsive desktop and mobile interface.
- [ ] Meaningful mining upgrades.
- [ ] Automatic Bastion combat.
- [ ] 5 enemy types and 2 bosses.
- [ ] 20 research upgrades.
- [ ] Unlockable automation.
- [ ] Reliable saves and offline progression.
- [ ] Complete Reforge cycle, including meaningful post-reset gameplay.
- [ ] Balanced and independently playtested progression.

Retain existing M0–M2 technical acceptance gates, including deterministic simulation, explicit prestige retention, atomic resets, save migration and recovery, and both mandatory gameplay pillars. No accounts or online gameplay dependency in the base game. Commerce is required for the first commercial release, not private alpha. No public alpha before the first complete Reforge cycle. Mobile build/signing prerequisites remain applicable. Checklist entries are targets, not claims about current implementation.

## Expansion I — Emberdeep
Volcanic chambers and ancient machinery. Alloys, advanced refining, industrial machines, explosives and area mining, cannons and advanced weapons, expanded automation.

## Expansion II — The Forgotten Reach
Remains of a lost civilization. Relics, artifacts, randomized equipment, sockets, companions, expeditions and hidden discoveries.

## Expansion III — Resonant Expanse
Harness subterranean energy. Crystal energy systems, anomalies, sigils, energy weapons, advanced research trees and Ascension prestige.

## Expansion IV — Astral Vault
Celestial engineering and forgotten astronomical knowledge. Astronomy, stars, constellations, celestial artifacts, long-duration research, global progression bonuses and celestial guardians.

## Expansion V — Aether Rift
Break the boundaries of physical reality. Dimensional resources, spellcraft, runes and elemental effects, rift expeditions and Transcendence prestige.

## Expansion VI — Clockwork Dominion
Self-sustaining industrial empire. Advanced production chains, configurable automation, automatic prestige, programmable production priorities, mechanical guardians and autonomous defenses.

## Expansion VII — Origin
Discover the source of Aether. Primordial resources, reality-altering upgrades, ultimate guardians, Genesis prestige, final completion objective and endless endgame progression.

## Delivery and commercial policy
All expansions free; optional permanent upgrades and cosmetics may support development later. No ads or forced purchases. Preserve existing purchases and player progression across expansions, subject to verified migration and entitlement rules. Monetization is a commercial release gate, not a private alpha prerequisite; see COMMERCE.md. Existing commercial policy remains authoritative for details.

Use existing specialized agents and CI. Prioritize small integrated playable increments, independent review, manual playtesting and verified saves. Do not build speculative expansion systems or new orchestration infrastructure on the base-game critical path. Keep future content in the backlog; reconcile issue scope before implementation. Each release requires its own acceptance, compatibility and balance review. No protected branch merge or publishing without applicable approval.

## System allocation (planning IDs)
R0: AF-FND-01–11,14,18,20; AF-MIN-01,02,04,06; AF-IND-01–03; AF-PRS-01; AF-LNK-01,02; AF-DEF-01–03,06; AF-DMT-06.
R1: AF-FND-12,13,17; AF-MIN-03,05; AF-LNK-03,04; AF-DEF-04,07; AF-DMT-01; AF-EVT-03.
R2: AF-SID-02,04,07,08; AF-DMT-02,03,05; AF-EVT-01,02.
R3: AF-MIN-07,08; AF-IND-04; AF-PRS-02; AF-SID-01; AF-DEF-05; AF-DMT-04.
R4: AF-SID-06; AF-EVT-05.
R5: AF-PRS-03; AF-SID-03,05; AF-LNK-05.
R6: AF-FND-15,16; AF-EVT-04.
R7: AF-EVT-06; Genesis extension of AF-PRS-03. Basic anomalies begin R3. AF-FND-19 Charterhouse is parallel R0 commerce. All 67 assignments retained; later extensions not initial scope.
