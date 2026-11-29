# Aetherforge — Game design baseline v0.4
Status: proposed, not implemented or balance validated. Original design; reference research is static and incomplete. Priority targets: Linux, Android, iOS; Windows and macOS later. All gameplay art drawn by code.

## Vision and player loop
Awaken an underground forge, excavate materials, refine and manufacture, defend infrastructure with the Bastion, research new technologies and unlock deeper regions. Active decisions complement idle production. Monetization: all core content and expansions free, no ads, optional permanent paid upgrades, cosmetics and supporter membership; see docs/MONETIZATION.md. All finite objectives are discoverable; endless records are separate.

## World and progression
| Region | Floors | New focus | Ores/bars each | Alloys |
|---|---|---|---:|---:|
| Hollow | 1–30 | Mining, refining, Bastion | 10 | 4 |
| Emberdeep | 31–60 | Heat, power, factories | 12 | 6 |
| Forgotten Reach | 61–90 | Expeditions, companions | 12 | 6 |
| Resonant Expanse | 91–120 | Anomalies | 12 | 8 |
| Astral Vault | 121–150 | Astronomy | 13 | 8 |
| Aether Rift | 151–180 | Spellcraft | 13 | 8 |
| Clockwork Dominion | 181–210 | Automation | 14 | 10 |
| Origin | 211–240 | Reality engineering | 14 | 10 |

Ten guardian gates per region. First session targets mining, refinery, automation and initial defense. Four provisional prestige gates: Reforge 15, Ascension 60, Transcendence 120, Genesis 240. Prestige unlocks and region access must be reconciled in balance testing; thresholds are not final.

## Mining and industry
5×4 node grid, 500 ms base strike, base damage 1, HP ceil(8×1.16^(floor−1)), twenty cleared nodes per floor, one-second respawn. Active targeting bonus capped at 25%. Node categories common/dense/fractured/resonant/ancient/unstable with proposed weights 65/15/10/5/3/2; filter locked categories. Refining 5 ore to 1 bar in 3 seconds. Recipes reserve inputs, release unused reservations on cancellation, pause at storage limits. Machines provide straightforward throughput upgrades; heat and power complexity deferred unless playtesting demonstrates value. Material sources, eligibility, discovery and ownership are separate. Every required recipe must have reachable inputs.

## Bastion
Central forge with three defense rings, core/weapon/shield/utility sockets. Seeded waves, 30 seconds spawning plus up to 15 seconds cleanup, elite every tenth wave, boss every 25th. Run ends on core destruction or retirement. Core HP 100, shield 20, damage 5, attack interval 0.8 s. Candidate enemy HP 8×1.12^(wave−1)×2.2^(tier−1), damage 2×1.09^(wave−1)×1.8^(tier−1), spawn count min(120,4+floor(wave/3)). Armor factor 100/(100+armor). Stable target tie-breaking, capped proc depth, explicit status stacking. Run charge buys temporary upgrades; alloys and defense tokens buy permanent engineering. Modules have fixed IDs, ranks and affixes with earned rerolls and deterministic alternatives. Milestone rewards idempotent. Offline defense exact simulation only if benchmark feasible; otherwise separately labeled patrol.

## Secondary systems
Research DAG with visible prerequisites, timed queues, typed effects and explicit cancellation. Astronomy separates eligibility, discovery, ownership, rank and bonus; seeded streams, visible pity and capped duplicate conversion. Anomaly harvesting is provisional replacement for aquatic collection: rift/device/catalyst, scan/stabilize/capture/archive; success clamp(0.15+0.7×strength/(strength+instability)+catalyst bonus,0.05,0.98); rare target guarantee after 20 eligible failures proposed. Sigils, artifacts and companions have stable IDs, rank caps, sources and bounded modifiers. Expeditions reserve teams and return deterministic rewards. Spellcraft consumes earned reagents and has cooldowns. Automation uses declarative rules, priority, cooldown and hysteresis, no arbitrary code.

## Economy and prestige
Shared pricing service: cost(level), cumulative cost, max affordable; candidate geometric cost b×r^level, cumulative unrounded geometric sum, linear limit at r=1. Define rounding explicitly and test bulk equivalence. Typed ledger transactions, atomic purchase, no negative balances. Mining feeds refining and defense; defense feeds research; research improves mining and discovery; collections supply bounded modifiers. Prestige preview is pure and returns revision, rewards and explicit retained/reset fields. Apply atomically against revision; default deny unclassified new fields. Auto prestige uses same command, opt-in and bounded. Exact reward curves and retention matrices remain to be designed.

## Content targets
100 ores, 100 bars, 60 alloys, 100 ordinary anomalies, 25 primordial anomalies, 20 rifts, 30 devices, 40 catalysts, 60 stars, 40 constellations, 50 veins, 600 sigils, 120 artifacts, 40 companions, 40 machines, 30 explosives, 60 runes, 60 spells, 100 tower modules, 60 enemy variants, 100 bosses, 500 research, 500 achievements. Total 2835 distinct target entries; not completion denominator. Recipes, ranks and milestones additional. Registry validates stable IDs, prerequisites, sources, costs, effects, visuals and reachability. Completion numerator and denominator use same eligible set; report every missing ID and never round incomplete to 100%.

## Simulation, offline and persistence
Godot 4 typed GDScript proposed; authoritative UI-independent simulation, integer time, fixed combat 20 ticks/s, event-driven production, stable event ordering and serialized domain RNG. Visual RNG independent. Offline duration upgradeable; initial caps and upgrade curves pending balance; batch equivalent intervals only, stop at depletion or unlock boundaries. Clamp clock rollback, atomically consume elapsed time, idempotent resume. Portable versioned save envelope with content version, revision, checksum, simulation cursor, state and RNG. Temp-write/flush/replace, five rotating backups and 30-second autosave proposed. Sequential migration on copy, preserve unsupported saves, optional cloud conflict selection.

## UI and art
Procedural CanvasItem polygons, curves, shaders and particles; no imported gameplay art. Dark navy, teal energy, amber heat, violet resonance; semantic silhouettes and labels. Cache geometry and cap particles. Desktop side navigation, mobile portrait tabs, responsive layout, safe areas, accessible touch targets, reduced motion, text scaling and colorblind support. Archive shows missing objectives, source and prerequisites. Upgrade UI supports 1/10/100/max and preview.

## Delivery
M0 Godot bootstrap, numerics, registry, simulation, art primitives; M1 excavation/refinery/guardian/basic Bastion; M2 simple industry and first complete Reforge cycle (first public alpha); M3 collections and expeditions; M4 anomalies and astronomy; M5 spellcraft and automation; M6 Origin and Genesis; M7 content and balance; M8 platform release. Reconcile earlier issues before implementation. Linux and Android smoke builds early; iOS requires macOS/Xcode/signing. Independent review, linked issues, deterministic tests, migration tests, content reachability and device profiling. No implementation or build validation claimed.

## Evidence and open decisions
Research phases 1–19 are documented under docs/research. Static identifiers and instruction observations do not establish exact reference formulas; no runtime parity or decoded player save. Phase 16–19 are registry-level audits, not exhaustive native reconstruction. All numerical design values above are original provisional choices. Approve anomaly replacement, monetization policy, numeric representation, prestige retention, region naming, offline feasibility and content scope before locking production design. No raw binaries, extracted proprietary assets or source tables included.

## Owner direction — 2026-11-29
Excavation and automatic Bastion defense are equal pillars. Balanced active/idle play, sessions of 30–60 minutes or several hours, moderate challenge, 500–1000+ hours of long-term progression (aspirational, not validated). Mining supports hold-to-mine, area abilities and automatic excavation; automation unlocks through research and prestige, not free at startup. Crafting stays simple. Hidden areas complement region progression. Collections include artifacts, relics, companions, rare minerals, runes and constellations. Research starts with a small readable branching tree, expands to hundreds of upgrades and repeatable research. Multiple mandatory prestige layers gate progression. Offline duration is upgradeable. Detailed procedural geometric vector art with atmospheric dark fantasy; separate gameplay tabs and integrated overview. Linux, Android and iOS prioritized. Monetization direction approved; see docs/MONETIZATION.md. Sequential milestone acceptance with early thin slices of both core pillars. First alpha must complete one full Reforge cycle, not merely mining. Proposed alpha scope: first 15 floors, basic guardian and Bastion, simple recipes, research unlock for automation, prestige preview/apply and post-reset progression; exact gate and retention matrix require balance and approval. Existing ten-floor prototype and free automation are temporary and must be reconciled. Existing content targets and later region names remain provisional.

## Commercial policy supersession
The owner decisions in docs/MONETIZATION.md v1.0 supersede any earlier undecided commercial policy. No advertising, no pushed purchases, all core content and expansions free; optional permanent upgrades, cosmetics and supporter membership. First alpha free; exact effects and billing implementation require separate approval and validation.

## Genre and positioning
Aetherforge is an incremental strategy game combining excavation, automatic tower defense, extensive research, resource collection and multi-layered prestige progression. Balance active gameplay with idle advancement as you unlock deeper regions and increasingly powerful upgrades.
Primary genres: incremental, idle, tower defense. Secondary: strategy, automation, resource management, collection. Dark fantasy is the setting and visual direction. RPG is not an official genre or marketing tag; progression mechanics alone do not define the game as an RPG.
