# Aetherforge — Game design baseline v0.5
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
5×4 node grid, 500 ms base strike, base damage 1, HP ceil(8×1.16^(floor−1)), twenty cleared nodes per floor, one-second respawn. Active targeting bonus capped at 25%. Fixed resource composition per floor; seeded rare discovery rolls and hidden conditions are separate from composition. Refining 5 ore to 1 bar in 3 seconds. Recipes reserve inputs, release unused reservations on cancellation, use unlimited resource inventory. Machines provide straightforward throughput upgrades; heat and power complexity deferred unless playtesting demonstrates value. Material sources, eligibility, discovery and ownership are separate. Every required recipe must have reachable inputs.

## Bastion
Central forge with three defense rings, core/weapon/shield/utility sockets. Seeded waves, 30 seconds spawning plus up to 15 seconds cleanup, elite every tenth wave, boss every 25th. Endless waves until core destruction or optional retirement (retirement rules provisional). Earned permanent resources retained; performance bonus granted once. Core HP 100, shield 20, damage 5, attack interval 0.8 s. Candidate enemy HP 8×1.12^(wave−1)×2.2^(tier−1), damage 2×1.09^(wave−1)×1.8^(tier−1), spawn count min(120,4+floor(wave/3)). Armor factor 100/(100+armor). Stable target tie-breaking, capped proc depth, explicit status stacking. Run charge buys temporary upgrades; alloys and defense tokens buy permanent engineering. Modules have fixed IDs, ranks and affixes with earned rerolls and deterministic alternatives. Milestone rewards idempotent. Offline defense exact simulation only if benchmark feasible; otherwise separately labeled patrol.

## Secondary systems
Research DAG with visible prerequisites, timed queues, typed effects and explicit cancellation. Astronomy separates eligibility, discovery, ownership, rank and bonus; seeded streams, visible pity and capped duplicate conversion. Anomaly harvesting is provisional replacement for aquatic collection: rift/device/catalyst, scan/stabilize/capture/archive; success clamp(0.15+0.7×strength/(strength+instability)+catalyst bonus,0.05,0.98); rare target guarantee after 20 eligible failures proposed. Sigils, artifacts and companions have stable IDs, rank caps, sources and bounded modifiers. Expeditions reserve teams and return deterministic rewards. Spellcraft consumes earned reagents and has cooldowns. Automation uses declarative rules, priority, cooldown and hysteresis, no arbitrary code.

## Economy and prestige
Shared pricing service: cost(level), cumulative cost, max affordable; candidate geometric cost b×r^level, cumulative unrounded geometric sum, linear limit at r=1. Define rounding explicitly and test bulk equivalence. Typed ledger transactions, atomic purchase, no negative balances. Mining feeds refining and defense; defense feeds research; research improves mining and discovery; collections supply bounded modifiers. Prestige preview is pure and returns revision, rewards and explicit retained/reset fields. Apply atomically against revision; default deny unclassified new fields. Auto prestige uses same command, opt-in and bounded. Exact reward curves and retention matrices remain to be designed.

## Content targets
100 ores, 100 bars, 60 alloys, 100 ordinary anomalies, 25 primordial anomalies, 20 rifts, 30 devices, 40 catalysts, 60 stars, 40 constellations, 50 veins, 600 sigils, 120 artifacts, 40 companions, 40 machines, 30 explosives, 60 runes, 60 spells, 100 tower modules, 60 enemy variants, 100 bosses, 500 research, 500 achievements. Total 2835 distinct target entries; not completion denominator. Recipes, ranks and milestones additional. Registry validates stable IDs, prerequisites, sources, costs, effects, visuals and reachability. Completion numerator and denominator use same eligible set; report every missing ID and never round incomplete to 100%.

## Simulation, offline and persistence
Godot 4 typed GDScript proposed; authoritative UI-independent simulation, integer time, fixed combat 20 ticks/s, event-driven production, stable event ordering and serialized domain RNG. Visual RNG independent. Offline production efficiency 50%; duration upgradeable; initial caps and upgrade curves pending balance; batch equivalent intervals only, stop at depletion or unlock boundaries. Clamp clock rollback, atomically consume elapsed time, idempotent resume. Portable versioned save envelope with content version, revision, checksum, simulation cursor, state and RNG. Temp-write/flush/replace, five rotating backups and 30-second autosave proposed. Sequential migration on copy, preserve unsupported saves, optional cloud conflict selection.

## UI and art
Procedural CanvasItem polygons, curves, shaders and particles; no imported gameplay art. Dark navy, teal energy, amber heat, violet resonance; semantic silhouettes and labels. Cache geometry and cap particles. Desktop side navigation, mobile portrait tabs, responsive layout, safe areas, accessible touch targets, reduced motion, text scaling and colorblind support. Archive shows missing objectives, source and prerequisites. Upgrade UI supports 1/10/100/max and preview.

## Delivery
M0 Godot bootstrap, numerics, registry, simulation, art primitives; M1 excavation/refinery/guardian/basic Bastion; M2 simple industry and first complete Reforge cycle (first public alpha); M3 collections and expeditions; M4 anomalies and astronomy; M5 spellcraft and automation; M6 Origin and Genesis; M7 content and balance; M8 platform release. Reconcile earlier issues before implementation. Linux and Android smoke builds early; iOS requires macOS/Xcode/signing. Independent review, linked issues, deterministic tests, migration tests, content reachability and device profiling. No implementation or build validation claimed.

## Evidence and open decisions
Research phases 1–19 are documented under docs/research. Static identifiers and instruction observations do not establish exact reference formulas; no runtime parity or decoded player save. Phase 16–19 are registry-level audits, not exhaustive native reconstruction. All numerical design values above are original provisional choices. Approve anomaly replacement, exact monetization effects, numeric representation, prestige retention, region naming, offline feasibility and content scope before locking production design. No raw binaries, extracted proprietary assets or source tables included.

## Owner direction — 2026-11-29
Excavation and automatic Bastion defense are mandatory pillars whose relative importance changes throughout progression. Balanced active/idle play, sessions of 30–60 minutes or several hours, moderate challenge, 500–1000+ hours of long-term progression (aspirational, not validated). Mining supports hold-to-mine, area abilities and automatic excavation; automation unlocks through research and prestige, not free at startup. Crafting stays simple. Hidden areas complement region progression. Collections include artifacts, relics, companions, rare minerals, runes and constellations. Research starts with a small readable branching tree, expands to hundreds of upgrades and repeatable research. Multiple mandatory prestige layers gate progression. Offline duration is upgradeable. Detailed procedural geometric vector art with atmospheric dark fantasy; separate gameplay tabs and integrated overview. Linux, Android and iOS prioritized. Monetization direction approved; see docs/MONETIZATION.md. Sequential milestone acceptance with early thin slices of both core pillars. First alpha must complete one full Reforge cycle, not merely mining. Proposed alpha scope: first 15 floors, basic guardian and Bastion, simple recipes, research unlock for automation, prestige preview/apply and post-reset progression; exact gate and retention matrix require balance and approval. Existing ten-floor prototype and free automation are temporary and must be reconciled. Existing content targets and later region names remain provisional.

## Commercial policy supersession
The owner decisions in docs/MONETIZATION.md v1.0 supersede any earlier undecided commercial policy. No advertising, no pushed purchases, all core content and expansions free; optional permanent upgrades, cosmetics and supporter membership. First alpha free; exact effects and billing implementation require separate approval and validation.

## Genre and positioning
Aetherforge is an incremental strategy game combining excavation, automatic tower defense, extensive research, resource collection and multi-layered prestige progression. Balance active gameplay with idle advancement as you unlock deeper regions and increasingly powerful upgrades.
Primary genres: incremental, idle, tower defense. Secondary: strategy, automation, resource management, collection. Dark fantasy is the setting and visual direction. RPG is not an official genre or marketing tag; progression mechanics alone do not define the game as an RPG.

## Owner revision v0.5 (supersedes conflicting earlier text)
Approved: numerical growth, optimization, rare discoveries, challenges and mechanic unlocks; finite completion checklist alongside endless progression; mandatory pillars with changing emphasis and major optimization walls. Replay unlocked floors freely and automate previous-floor farming after research. Fixed floor resource distributions; one upgraded pickaxe, explosives/area abilities and randomized socketable upgradeable equipment. Rare discoveries use chance, clues and hidden requirements. Background mining requires automation; proposed staged 25/50/75/100% while active elsewhere. Offline 50% efficiency, duration upgrades retained. Endless automatic Bastion waves, fixed defense positions, retain earned resources on defeat and performance rewards. Proposed central upgradeable platform with interchangeable projectile/cannon/laser/elemental/summon families; numerical scaling, resistances, abilities and boss mechanics. Crafting seconds to hours, speed upgrades, unlimited inventory. 3–5 major currencies (proposed Credits, Marks, Insight, Essence; crafting materials distinct). Timed research minutes to weeks; all branches eventually obtainable. Prestige resets mining floors and ordinary resources; frequency varies by layer; research-gated configurable auto-prestige. Proposed retain equipment, research, Bastion permanent progression and paid entitlements; exact retention of other fields unresolved. Optional daily rewards, weekly challenges and small streak bonuses; propose no punitive missed-day reset or exclusive power. Server time for online progression and ranked validation; offline local play uses bounded provisional elapsed time, suspicious gains restricted. This reconciliation requires owner confirmation because strict server time for all progression conflicts with offline/account-optional play. Accounts optional for cloud saves, required for online features. Shared ranking, disclose paid advantage. Mobile storefront priority Google Play/App Store; Linux development and earlier platform support retained pending distribution decision. Closed-source commercial direction; repository privacy transition requires separate explicit authorization, audit licensing/forks/history. Multiplayer, lore and code-generated art unanswered; retain prior baseline. All five quality priorities selected; proposed milestone scope gates protect depth, polish, maintainability and early playability. No numerical balance validated.

## Chests (2026-11-29, provisional)
Owner request: item chests and relic chests with original names. Implemented as Salvage Caches and Sigil Coffers. The values below are placeholders, not balance-validated, and need owner confirmation.
- Salvage Cache: one per 20 rocks broken. Contents rotate in fixed order: 5 ore, 1 bar, 5 Marks. Unopened caches stack.
- Sigil Coffer: one per 60 rocks broken, 9 in total. Each raises one sigil in fixed order: Keen (+1 mining damage per rank), Ember (refining 0.5 s faster per rank), Ward (+1 Bastion power per rank). Maximum rank 3.
- No random rolls and no purchases. Rocks broken by automatic and offline mining count.
- Save: optional `chests` block in version 2. Saves without it load with no chest progress; builds without chests ignore the block and drop it when they save.

## Core loop (2026-11-29, provisional)
Owner request: work on the core loop. Owner direction on floors: a cleared floor repeats automatically, the default is to move to the next floor, and the player can go back. All numbers below are placeholders for tuning and need owner confirmation.

Excavation:
- A cleared floor returns after 1 s. With Repeat off it is the next floor; with Repeat on, or on the deepest floor in the game (10), it is the same floor.
- Going back turns Repeat on. Floors already reached can be entered without clearing the current one.
- Ore per rock is 1 + (floor - 1) / 3, rounded down. Rock health keeps the earlier formula, 8 + 2 per floor, rather than the exponential candidate above.

Bastion:
- A run is a series of waves on a chosen tier. It ends when the core falls or the player retires; earnings are kept.
- Enemies are simulated one by one. Every 10th wave ends with an elite and every 25th with a boss.
- Kills pay Charge, spent on upgrades that last for the run. Cleared waves pay Marks, spent on permanent workshop upgrades (20 levels per stat) and automation research.
- Stats: Force and Tempo (Attack); Bulwark, Plating and Mend (Defense); Salvage (Utility).
- Milestones per tier, paid once, amount multiplied by tier: wave 10, 20 Marks; wave 25, 5 bars; wave 50, 100 Marks. Clearing wave 25 unlocks the next tier, up to 10.
- Speed can be set to 1x, 2x or 4x.

Not covered: Reforge (what it resets and keeps is undecided), saving a run in progress, and Bastion progress while the game is closed. Offline mining now moves down floors and keeps the earlier offline rate, not the 50% candidate.

Save: optional `deepest`, `repeat` and `defense` entries in version 2. Older saves load with defaults. Older builds ignore these entries and drop them when they save.

## Excavation upgrades and Workshop (2026-11-29, provisional)
Owner request: fix the core loop, informed by the Upgrades and Workshop menus of Reference A. That research found menu structure and wording only, not formulas or costs, so every number here is an original placeholder that needs tuning and owner confirmation. Where it differs, this section replaces the floor limit, rock health and offline-independent refining described above.

Loop: mine ore, refine bars, buy upgrades, mine deeper. Prestige is not built yet.

Floors and rocks:
- The Hollow has 30 floors. The last one repeats.
- Rock health is ceil(8 × 1.16^(floor − 1)), the candidate formula above.
- Ore bonuses can give fractions of an ore. The remainder carries to the next rock.

Refining:
- "Refine all" turns every bar the ore stock covers into one batch. The whole batch finishes together after 3 s (less with Bellows), however large it is. One batch runs at a time. Auto-feed starts batches the same way.

Upgrades (paid in bars; buy one level or as many as affordable):
| Name | Effect per level | Max | Cost of the next level, L = current level |
|---|---|---|---|
| Pickaxe (starts at level 1) | +1 damage | 40 | L |
| Drill speed (needs automatic mining) | automatic hit interval −0.05 s, from 0.5 s | 8 | 3 + 3L |
| Prospecting | +10% ore | 20 | 2 + 2L |

Workshop (paid in bars; intended to survive a future prestige, which is unconfirmed):
| Name | Effect per level | Max | Base cost, ×1.35 per level, rounded up |
|---|---|---|---|
| Tempered edge | +10% damage | 20 | 3 |
| Rich seams | +10% ore | 20 | 4 |
| Bellows | 0.1 s faster refining per batch | 10 | 3 |
| Auto-feed (from floor 3) | starts bars automatically; can be switched off | 1 | 8 |

- Except for Auto-feed, Workshop level caps start at 3 and rise by 1 for every 2 floors of depth reached, up to the maximum.
- Bonuses from different sources multiply: Prospecting × Rich seams, and Pickaxe plus sigil damage × Tempered edge.

Known gap: a simulated player who refines and buys instantly reaches floor 30 in about 18 minutes. After that, spare bars pile up. Later content, new materials and prestige are needed.

Save: version 3 in a new save file. If there is none yet, the version 2 file is read once and never overwritten, so older builds keep their own save. Progress then diverges between the two. Versions 1 and 2 load.

Owner direction (2026-11-29): the game is locked to world 1 for the time being. In this build, world 1 is the Hollow, floors 1–30. The game cannot go past floor 30, and saves that claim a deeper floor are rejected. Later regions stay in this document as plans and are not built.

Owner direction (2026-11-29): the existing totals of 100 ores, 100 bars and 60 alloys are fine. Interpretation, to be confirmed: each alloy is the requested bar made from two ores. For the Hollow that means 10 ores, 10 bars and 4 alloys. These materials are not built yet.

## Hollow materials (2026-11-29, provisional)

Owner direction: "create the hollow, add the new ores/bars, go, also incorporate the new bars". The Hollow's materials in the note above are now built. Names, colours, recipes and numbers are placeholders. This section replaces the single ore and bar, and the rising ore per rock, in the section before it.

**Ores and bars.** Each ore covers three floors and refines into its own bar, five ore per bar. A rock pays one base ore of its floor's material, before bonuses. Deeper floors give better material, not more of it.

| Floors | Material | Floors | Material |
|---|---|---|---|
| 1–3 | Cinderite | 16–18 | Duskcobalt |
| 4–6 | Mossiron | 19–21 | Boneglass |
| 7–9 | Palecopper | 22–24 | Emberquartz |
| 10–12 | Gloomsilver | 25–27 | Voidtin |
| 13–15 | Rustvein | 28–30 | Hollowgold |

**Alloys.** One bar of each of two materials makes one alloy, at once, on the Forge tab. This keeps a busy Auto-feed from blocking them. Kilnsteel is Cinderite and Mossiron. Gravebrass is Gloomsilver and Rustvein. Wyrmglass is Boneglass and Emberquartz. Crownmetal is Voidtin and Hollowgold. Palecopper and Duskcobalt are in no alloy.

**Refining.** One action queues every ore that can make a bar. The whole batch finishes together, in the time of one bar.

**Costs.** Pickaxe uses a new bar every four levels. Drill speed and Prospecting also move to later bars as they rise. Tempered edge, Rich seams and Bellows are paid in the four alloys, in order. Auto-feed costs Cinderite bars. Pickaxe, Drill speed and Prospecting have no depth cap; their material is the gate. Workshop caps still rise with depth, and the alloy must also be obtainable. The first alloy therefore needs floor 4.

**Other uses.** Cache ore and bars are the material of the deepest floor reached. Bastion bar rewards and the core defence upgrade use Cinderite bars.

**Saves.** Version 4. In older saves, ore and bars become Cinderite, and levels are kept. The new file is separate, so the older file is not overwritten.

**Open.** Confirm that alloys are the intended two-ore bars. Palecopper and Duskcobalt are only used by Upgrades. Players with an older save keep their levels without having paid in the new materials.
