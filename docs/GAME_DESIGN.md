# Aetherforge — Game design baseline v0.5
This document records design revisions. See the [current build](../README.md) for playable features, progression and offline rules. Balance targets remain provisional. Original design; reference research is static and incomplete. Priority targets: Linux, Android, iOS; Windows and macOS later. All gameplay art drawn by code.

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

Update 2026-12-04 (owner: "less ores per screen, bigger, more unique shapes"): the twenty nodes of a floor now show as two faces of ten, replacing the 5×4 view. Taps, swings and automatons reach only the face on screen.

Update 2026-12-04 (current values): rock health now grows 1.25 a floor, not the 1.16 candidate used here and below (`content/balance/mine.gd`).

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

## Reforge, first prestige layer (2026-11-29, provisional)

**Superseded in part:** Heat was removed. See Temper and Heirlooms below for the reward, the bonus, saves and the shop. The rest of this section still applies.

Reforge restarts the dig and pays Heat. It opens when the deepest floor reaches 15, the provisional gate above. All names and numbers here are placeholders.

| Reset | Kept |
|---|---|
| Floor, deepest floor and Repeat | Heat and the Reforge count |
| Ore, bars, alloys and the running batch | Workshop levels and Auto-feed |
| Pickaxe, Drill speed and Prospecting levels | Sigils, chest progress and skills |
|  | Automatic mining research and its switch |
|  | All Bastion progress and Marks; milestones are not paid again |

- **Reward:** 1 Heat at floor 15 and 1 more for each deeper floor, so 16 at floor 30.
- **Bonus:** each Heat adds 5% to pick damage and to ore per rock. It multiplies the Workshop bonuses. Heat is not spent. It is capped at 10,000.
- **Workshop depth caps:** levels already owned stay and keep working when they are above the cap for the new depth. More can be bought once the dig is deep enough again.
- **Chests:** progress is kept, but ore and bar supplies still match the deepest floor, so a cache opened right after a Reforge pays early materials.
- **Safety:** the preview changes nothing and lists what is lost and kept. Reforging takes a second press, is refused if the reward changed after the preview, and is saved at once. Every session field must be listed as reset or kept, and a test fails for a field in neither list.
- **Saves:** version 5 in a new slot. Older saves load with no Heat and are not overwritten.
- **Not built:** automatic prestige, later layers and a Heat shop. The retention of equipment is undecided because there is no equipment yet; Pickaxe level is treated as an upgrade and resets.

A scripted run that reforges eight times at the same floor, with automatic mining after the first 10 minutes, earned 0.26 Heat per minute at floor 15, 1.74 at floor 21 and 3.57 at floor 30. Going deeper paid better at every step tested. The same script's later runs reached floor 30 in about 3 minutes against 15 for the first, then stopped getting faster, so one region holds little long-term play at these numbers. This is a script, not playtesting.

## Skills (2026-11-29, provisional)

Skills have their own tab and their own points. They are not part of Reforge: no Reforge resets them, and Heat is never spent on them. All names and numbers here are placeholders.

- **Points:** each Sigil Coffer opened gives 1 skill point. Points are earned by playing; nothing sells them.
- **More Coffers:** this extends the Chests section above. The first 9 Coffers still need 60 rocks each and each raises a Sigil. Coffers 10 to 33 give only the point. The 10th needs 120 more rocks, and each one after it needs 60 more than the one before: 19,980 rocks earn all 33.
- **Tree:** one root and three branches. A skill needs the one above it in its branch, and the first skill of each branch needs the root. The whole tree costs 33 points.
- **Buying:** each skill is bought once and is permanent. There is no reset.

| Branch | Skill | Points | Effect |
|---|---|---:|---|
| Root | Spark Core | 1 | +1 pickaxe power |
| Quarry | Quiet Strata | 2 | A cleared floor refills twice as fast; +1 pickaxe power |
| Quarry | Deep Pockets | 3 | Salvage Caches hold twice as much; +10% ore from every rock |
| Quarry | Motherlode | 5 | +20% ore from every rock; +10% pickaxe damage |
| Automatons | Whetted Claws | 2 | Automatons hit 25% harder |
| Automatons | Brisk Springs | 4 | Automatons wait 20% less between swings |
| Automatons | Cog Harvest | 6 | Automatons bring back 50% more Cogs |
| Foundry | Hot Crucible | 2 | Refining takes a quarter less time |
| Foundry | Master Patterns | 3 | Workshop depth limits are 2 levels higher; top levels are unchanged |
| Foundry | Thrifty Mould | 5 | A bar takes 4 ore instead of 5 |

- **Balance:** the ore bonuses and Thrifty Mould together give 1.65 times as many bars per rock. Pace with skills has not been measured.
- **Screen:** the tree fills the tab. Selecting a skill shows its effects above one buy button at the bottom. Each node state has its own shape, so colour is not the only cue.
- **Saves:** version 5 holds the owned skills. A version 5 save without them loads with none, and its opened Coffers count as points. A save from the first version of this tree also loads: its skills are dropped and every point comes back. Loading refuses unknown or repeated skills, a skill without the one it needs, and skills that cost more than the points earned.
- **Reference:** Reference A also keeps skills through its prestige and offers no reset. It gets its points from other sources, so earning them from Coffers is this game's own rule.

## Automatons (2026-11-29, provisional)

The owner chose a full automaton system on this date, with its own tab, its own currency, bought upgrades and swappable shells. This replaces the earlier "proposal" status of the idea in the research notes. All names, numbers and rules below that the owner did not choose are placeholders.

- **What they do:** automatons mine the Excavation floor on their own, while playing and during offline catch-up. They stand idle while a floor is cleared. Their targets follow a fixed order, so they use no random numbers. Rocks they break count toward the Chests.
- **Count:** up to 4. The first is free, because only automatons earn the new currency. The others cost 100, 800 and 5,000 Cogs.
- **Cogs:** each rock an automaton breaks gives 1 Cog on floors 1 to 10, 2 on floors 11 to 20 and 3 on floors 21 to 30. Nothing sells Cogs.
- **Damage and speed:** an automaton hits for 20% of the pickaxe's damage, rounded up, and swings every 30 ticks.

| Upgrade (shared by all) | Levels | Each level | Cost in Cogs |
|---|---:|---|---|
| Power | 10 | +10 points of pickaxe damage share | 20, 35, 60, 100, 160, 260, 420, 650, 1,000, 1,500 |
| Speed | 10 | 2 ticks less between swings | same as Power |
| Reach | 3 | 1 more rock per swing | 400, 2,500, 12,000 |

- **Shells:** each costs 600 Cogs and there is one of each. A shell can be moved to any automaton at no cost. **Breaker:** its wearer hits 50% harder. **Hauler:** rocks its wearer breaks give 50% more ore.
- **Reforge:** keeps automatons, Cogs, upgrades and shells.
- **Older automation:** the automatic pickaxe bought with Bastion Marks still exists beside the automatons. Whether it stays is undecided.
- **Pace:** in a simulation from a floor 7 save with a strong pickaxe, always buying the cheapest item while mining without pause, everything was bought in 34 to 50 minutes. A weaker pickaxe or short sessions take longer. Not tested with players.
- **Saves:** version 5 holds the automaton state. A save without it loads with no automatons. Loading refuses out-of-range levels, unknown shells and a shell worn twice.
- **Reference:** Reference A has a helper system with bought upgrades and swappable outfits. It also sells a consumable that boosts helpers for premium currency; this game has no such thing.

## Temper and Heirlooms (2026-11-29, provisional)

This replaces Heat, at the owner's request. Heat gave an automatic bonus and could not be spent. Temper gives nothing until it is spent. All names and numbers here are placeholders.

- **Reward:** Reforge pays Temper by the same rule Heat used: 1 at floor 15 and 1 more for each deeper floor, so 16 at floor 30. The first Reforge requires floor 15 and one cleared wave in Bastion tier 1. The existing best-wave record supplies credit. Players who have already reforged retain access at floor 15. The reset and kept lists still apply, with Temper and Heirlooms kept. Unspent Temper is capped at 1,000,000.
- **Heirlooms:** permanent leveled upgrades bought with Temper, on a second view in the Reforge tab.
- **Unlocking:** each unlock costs twice the one before: 1, 2, 4, 8, 16, 32, 64. It starts the Heirloom at level 1.
- **Order:** the first is always Founder's Maul. After that each locked Heirloom is equally likely and none repeats. The screen shows the odds before buying. Nobody can pay money for an unlock, and after seven unlocks a player owns them all, so bad luck is limited. The order comes from a seed kept in the save, so reloading cannot change the next pick, and it uses no simulation randomness. This is an earned-only random result, approved by the owner. Chests stay as described under Chests, with no random rolls.
- **Level prices:** each level costs 25% more than the one before, rounded down from the unrounded price. Unlocking all seven costs 127 Temper, and raising them all to the top costs 2,343 more.

| Heirloom | Each level | Top level | First level price |
|---|---|---:|---:|
| Founder's Maul | +15% pickaxe damage | 20 | 2 |
| Lode Compass | +10% ore from every rock | 20 | 2 |
| Banked Coal | Refining takes 4% less time | 10 | 3 |
| Deep Pulse | Cleared floors refill 10% sooner | 5 | 4 |
| Coiled Mainspring | Automatons hit 10% harder | 20 | 2 |
| Brass Ledger | +10% Cogs | 20 | 2 |
| Quench Stone | +10% Temper from Reforge, rounded up | 10 | 4 |

- **Stacking:** each Heirloom multiplies the matching Workshop and skill bonuses.
- **Saves:** version 6 in a new slot. A version 5 save turns each Heat into 1 unspent Temper and starts with no Heirlooms, so it is weaker until the Temper is spent. Older files are not overwritten. Loading refuses unknown Heirlooms, levels out of range, owned Heirlooms without Founder's Maul, and more Temper, held plus spent, than the Reforge count could have paid.
- **Not measured:** pace with Heirlooms. The Heat-per-minute figures above included the old automatic bonus and do not describe this version.
- **Not built:** automatic Reforge and later prestige layers.

## Player level (2026-11-30, provisional)
The player has a level from 1 to 100. Names and numbers are our own placeholders and need tuning. This section adds to the Excavation upgrades and Reforge sections above.

- **XP:** each broken rock gives XP by the material of its floor: 1, 2, 3, 4, 6, 8, 11, 15, 20 and 27, from the first material to the last. Rocks broken by automatons, automatic mining and offline catch-up count. Chests and refining give none.
- **Cost:** going from level L to the next costs 15 + 5(L − 1) + (L − 1)² XP.
- **What levels open:** purchases only. They never open or lock a screen. Pickaxe, Drill speed and the Workshop need no level. A level gives no reward by itself.

| Purchase | Level | Effect per level | Max | Tab | Paid in |
|---|---|---|---|---|---|
| Prospecting | 3 | +10% ore | 20 | Upgrades | As before |
| Field notes | 7 | +10% XP | 10 | Field kit | Bars, from the 2nd material |
| Gear grease | 11 | +10% automaton damage | 10 | Field kit | Bars, from the 3rd material |
| Cog salvage | 15 | +10% Cogs | 10 | Field kit | Bars, from the 4th material |

- **Reforge:** resets the level and XP (owner decision, 2026-11-30), and all Upgrades and Field kit levels. Statistics keeps the highest level reached.
- **Pace:** digging each floor once, without repeating, gives level 12 on reaching floor 15 and level 23 on reaching floor 30. This is calculated from the numbers above and is not playtesting. Cog salvage therefore needs repeated floors before the first Reforge.
- **Save:** optional `xp` and three new upgrade levels in version 6. Older saves start at level 1. Prospecting levels they own keep working, and buying more waits for level 3.

## Geodes (2026-11-30, provisional)

Geodes are random finds that are only earned. The owner approved that random drops are earned by playing, that odds are shown and that bad luck has a limit. The name, rarity levels, odds, limits and rewards below were chosen while building and are not confirmed. This section adds to the Excavation sections above. Chests stay predictable and are unchanged.

- **Finding:** each broken rock has a 2% chance to hold a geode, and the 100th rock since the last geode is certain to. That is about 43 rocks for each geode. Rocks broken by hand, by automatons, by automatic mining and during offline catch-up count alike.
- **Waiting:** a geode waits until the player opens it.
- **Rarity:**

| Rarity | Chance | Share over many geodes | Reward size |
|---|---:|---:|---:|
| Plain | 70% | about 69.0% | 1 |
| Bright | 25% | about 24.6% | 3 |
| Radiant | 5% | about 6.4% | 10 |

- **Limit on rarity:** if 29 geodes in a row hold no Radiant, the 30th is Radiant.
- **Contents:** one of three equally likely rewards, multiplied by the reward size: bars of the material at the deepest floor (1), Cogs (as many as 10 rocks on the deepest floor give) or XP (as much as 10 rocks there give). Rewards use the deepest floor at the time of opening.
- **No rerolls:** what the next geode holds is settled before it is found. Reloading does not change it.
- **Not sold:** nothing buys geodes, and nothing buys a better chance.
- **Screen:** the Geodes screen shows the number waiting, the odds, the average, both limits and what each rarity gives. A meter on the mine floor opens it.
- **Reforge:** keeps geodes and both limit counts.
- **Cards:** not part of geodes yet. They can be added when a card system exists.

## Research (2026-11-30, provisional)

Research is the timed job system the earlier sections ask for: a graph with visible prerequisites, a timed queue and explicit cancelling. Defense feeds it through Marks. The owner asked for the stage without defining it, so the projects, prices, times and rules below were chosen while building and are not confirmed.

| Project | Needs | Bars | Marks | Minutes | Bonus |
|---|---|---|---:|---:|---|
| Rock survey | | 20 Cinderite | | 5 | +10% ore |
| Furnace notes | | 20 Mossiron | | 10 | Refining takes 10% less time |
| Night shift | Rock survey | 30 Mossiron | 10 | 20 | +2 h of time away |
| Hardened tips | Rock survey | 30 Palecopper | | 30 | +10% pickaxe damage |
| Tally boards | Furnace notes | 40 Palecopper | | 30 | +10% XP |
| Gear charts | Furnace notes | 30 Gloomsilver | 20 | 45 | +15% Cogs |
| Lamp relays | Night shift | 40 Rustvein | 30 | 60 | +2 h of time away |
| Strata maps | Hardened tips, Tally boards | 40 Duskcobalt | | 90 | +15% ore |
| Forge draught | Tally boards | 20 Kilnsteel | | 90 | Refining takes 10% less time |
| Bit geometry | Hardened tips, Gear charts | 40 Starquartz | 40 | 120 | +15% pickaxe damage |
| Long watch | Lamp relays, Strata maps | 20 Gravebrass | 60 | 180 | +3 h of time away |
| Hollow atlas | Strata maps, Forge draught, Bit geometry | 15 Crownmetal | 100 | 240 | +20% ore |

- **Opening:** the Research screen opens at floor 4, or after a Reforge, and stays open.
- **Queue:** up to three projects. Only the first makes progress. A queued project may need one queued ahead of it. A finished project's bonus applies at once.
- **Price:** taken when a project joins the queue.
- **Time:** follows the game's clock at twenty ticks a second, never the device clock. Time away is played at three quarters of its length, like the rest of the game, so a project takes a third longer away.
- **Time away:** eight hours count to begin with, and fifteen with all three projects that raise it (sixteen with the Night Lantern). A project finished while away raises the limit from the next time away.
- **Cancelling:** takes a second tap. Progress is lost, queued projects that need the cancelled one are cancelled too, and the price returns. A price paid before the last Reforge does not return, so bars cannot be carried through a Reforge in the queue.
- **Reforge:** keeps finished research, the queue and progress.
- **Speed-ups:** none are sold or offered.

The earlier "Research automatic mining" button is separate and unchanged.

## Market (2026-11-30, provisional)

The Market is a second sink for ore and bars during one Reforge cycle. The owner asked for the stage without defining its numbers, so everything below was chosen while building and is not confirmed.

- **Opening:** the Market screen opens at floor 5, or after a Reforge, and stays open.
- **Selling:** only ore sells, never bars or alloys. Each ore pays a fixed price per piece: 1, 2, 3, 4, 6, 8, 11, 14, 18 and 23 Gold from Cinderite to Crownmetal. The player sells 10%, 25%, 50% or all of one ore, rounded up, or of every ore at once. Selling every ore takes a second tap.
- **Gear:** bought with Gold. A level costs its base price times 1, 3, 6, 10 and so on.

| Gear | Each level | Levels | Base price |
|---|---|---:|---:|
| Whetstone | +5% pickaxe damage | 20 | 40 |
| Deep Sacks | +4% ore from rocks | 10 | 60 |
| Field Notes | +5% XP | 10 | 50 |

- **Contracts:** one is open at a time. The first asks for 2 bars and each later one asks for 1 more. The material rotates through those the player has reached. A filled contract adds 2% pickaxe damage. There are at most 200. No timer, refusal or reroll.
- **Order of bonuses:** gear and contracts apply on top of the finished damage, ore and XP numbers.
- **Reforge:** resets Gold, gear and filled contracts.
- **Money:** Gold only comes from selling ore. It is not sold and buys nothing outside the Market.

## Guardians (2026-11-30, provisional)

All numbers here are placeholders. The owner has not confirmed them.

- World 1 has ten guardians, on floors 3, 6, 9 and so on to 30. An unbeaten
  guardian stops the dig from going below its floor. Its floor can still be mined.
- A guardian can be challenged once its floor has been reached.
- Health is 15 rocks of its floor. Armour is 0, 1, 2, 3, 5, 7, 10, 14, 19 and 26,
  taken off every hit. A fight that cannot get through the armour does not start.
- A fight lasts 30 seconds and runs by itself at the pickaxe's speed. Automatons
  do not join it. Mining carries on.
- Damage stays on the guardian between fights. A fight that does not finish it
  starts a 5-minute wait.
- The first defeat gives 3 bars plus the guardian's number, in its floor's
  material, and Cogs worth 20 rocks of that floor. No bonus changes either.
- Beaten guardians stay beaten through a Reforge. A Reforge stops a running fight
  and keeps the damage dealt.
- This puts the guardians below floor 15 in the way of the first Reforge.
- 2026-12-05, delegated by the owner: while a deep guardian is open, its page
  also offers the next rank fight instead. 2026-12-06, owner "go": rank fights
  are the default until rank 3 (20 rank wins), then the deep guardian; a pick
  by the player always wins. The choice is saved, cannot change during a fight, and each fight keeps its own
  damage. Without it a sealed region would stop all rank progress.

## 2026-11-30: Lode and blast kegs

Every number is a placeholder and the balance has not been played through.

**Lode** is a currency that is kept through a Reforge. It starts with the research
Lode reading (after Rock survey, 30 bars of the third material, 30 minutes). From
then on 8% of rocks show Lode, in three grades. The grade is drawn for each rock
that holds it, and breaking the rock pays it.

| Grade | Share of Lode rocks | Pays |
|---|---|---|
| Lode | 90% | 1 |
| Bright lode | 9% | 5 |
| Pure lode | 1% | 25 |

The 40th rock without Lode always pays some, and the 100th Lode rock without a
pure one is pure. Each rock slot draws again only after its rock is broken, so
moving between floors rerolls nothing. Ore bonuses do not change what Lode pays.

Lode buys permanent upgrades. A level costs the base times its number.

| Upgrade | Each level | Levels | Base |
|---|---|---|---|
| Lode edge | +5% pickaxe damage | 20 | 3 |
| Keg satchel | 1 more keg carried | 5 | 8 |
| Quick fuses | Kegs refill in 10% less time | 5 | 8 |
| Dense powder | +20% keg damage | 10 | 5 |
| Lucky wick | +4% chance a throw keeps its keg | 5 | 10 |

**Blast kegs** open at floor 6 and stay open after a Reforge. Three can be carried,
and one refills every three minutes, also during time away. A throw does eight
pickaxe hits of damage to every rock on the floor. Broken rocks count like any
other. Kegs do nothing to guardians.

## 2026-11-30: the Bench and automatic Reforge

This adds to Temper and Heirlooms above, where automatic Reforge was not built.
Every name and number is a placeholder and the balance has not been played through.

**The Bench** is a third view of the Reforge screen: fixed upgrades bought with
Temper, in any order, with nothing random. A level costs the base times its number.
All of it is kept through a Reforge.

| Item | Each level | Levels | Base |
|---|---|---:|---:|
| Old Lessons | +10% player XP | 10 | 1 |
| Honest Scales | +10% Gold from selling ore | 10 | 1 |
| Kept Edge | The pickaxe starts 1 level higher after a Reforge | 8 | 2 |
| Gatebreaker | +10% damage to guardians, after armour | 10 | 2 |
| Clockwork Hammer | Unlocks automatic Reforge | 1 | 10 |

The whole Bench costs 302 Temper.

**Automatic Reforge** is off until the player switches it on, and its controls are
greyed out until the Clockwork Hammer is bought. The player picks the floor that
must be reached (15 to 30, 20 at first) and the least time between Reforges (5,
15, 30 or 60 minutes of game time, 15 at first). It is the same Reforge as the
button, with the same rules, pay, losses and saved result. It never runs while the
game is closed; after coming back it can run once its conditions hold. Switching it
on or changing a setting restarts the wait, so it never fires at once. It does not
buy Upgrades, so a run may stall below the chosen floor until the player does.

## 2026-11-30: workshop interface direction

The owner approved the complete UI review and asked for future changes to follow
one design system. The interface now follows [UI_DESIGN.md](UI_DESIGN.md): charcoal
workshop surfaces, brass primary actions, mineral progress accents, texture within
the world views, a compact current objective and contextual page headers. Materials
and future systems are progressively disclosed with their full catalogs available.
This supersedes earlier navy/star-field presentation guidance. It changes no game
rules, unlock thresholds, stored screen IDs or saved progression.

## Smelting is done at the Forge (2026-11-30)

Bars are no longer smelted automatically. The Auto-feed upgrade and its switch are removed, so the sections above that mention Auto-feed are out of date on that point. Ore becomes bars only when the player starts a batch at the Forge. A save that had bought Auto-feed gets its 8 Cinderite bars back once. Bars received as rewards (guardians, caches, geodes, Bastion milestones and cancelled research) are unchanged.

## 2026-11-30: Settings screen

Settings is its own screen, reached from the menu and pinnable like any other. It holds
reduced motion, which is now kept on the device across restarts in a preferences file
apart from the game save; the save state with a Save now button; the switch that pauses
or resumes the getting-started guide; and, in debug builds only, the developer speed. A
failed save also shows a retry button above every screen. The menu no longer carries
these controls.

## 2026-11-30: planned features on the menu

The menu lists planned features greyed out under "Coming next" and "Further down", each
marked "Not built yet" with one line about it. They are placeholders: nothing about them
is saved, unlocked or promised, and an entry leaves the list when its feature arrives.
Later regions, online features, events and a shop are not listed.

## 2026-11-30: Open all

"Open all" opens every waiting Salvage Cache, Sigil Coffer and geode in one tap, with the same
results as opening them one at a time, saves at once and shows the totals. The button appears on
the mine and Geodes screens when two or more wait. One tap opens at most 1,000 of each kind.

## 2026-11-30: Veins

The Veins screen opens at floor 4. Surveying a kind costs bars of its material, and from
the second ore onward 15 veins of the ore before it; an alloy vein needs both parts
surveyed. A surveyed kind then turns up when rocks break on its floors: one rock in
15 to 42 for ore veins and one in 60 to 120 for alloy veins, and always within three
times that wait. Each vein is Plain, Banded, Sunlit, Prismatic, Starlit or Eclipse
(70, 19, 7, 3, 0.9 and 0.1 percent), paying 1 to 500, with a shown limit on how many
veins can pass without each form or better. Veins buy up to ten carvings per kind, and
every version found adds 1% to what veins pay: 14 kinds times 6 forms. Veins are kept
through a Reforge. A vein is revealed when the rock breaks; rocks are not marked first.
All names and numbers are placeholders awaiting playtests.

## 2026-11-30: Bastion tiers that can all be cleared

Under the first curves, tiers 6-10 could not be opened even with every permanent
upgrade. New runs use these rules; a run saved under the first ones finishes
under them. All numbers are provisional.

- Enemy health is `8 * 1.12^(wave-1) * 1.31^(tier-1)` and damage is
  `2 * 1.09^(wave-1) * 1.21^(tier-1)`, before the enemy kind. After wave 25 the
  per-wave factors fall to 1.06 and 1.04.
- The workshop cap is 20 levels, plus 3 for every tier opened after the first
  (47 at tier 10). Levels above 20 cost 8% more each, against 25% below it.
- Milestones are unchanged: waves 10, 25 and 50, once per tier, scaled by tier.

Automated evidence (`tools/pacing.gd`, run seed 77, cheapest-first purchases):

- With power 20, three sigil levels and the cap of that tier, all ten tiers reach
  wave 50. Wave 25 needs between 0 and 12 workshop levels across tiers 1 to 10.
- A new Bastion with power 1 and only the Marks its own runs earn opens all ten
  tiers and reaches wave 25 on the last in 43 runs, about 9.8 hours of combat at
  1x speed (about 2.4 hours at 4x). Bars spent on power shorten this.

Neither figure is a human playtime.

## 2026-11-30: Bastion run controls

The Bastion screen starts, pauses, resumes and retires a run. Closing the game or
sending it to the background pauses the run, and it waits until the player
resumes it. A finished run shows its tier, waves cleared, kills, Marks and bars.
A Workshop stat at its cap names the tier that raises it. A save whose run cannot
be used asks the player to load an earlier save or to go on without the run, and
nothing runs or is written before the choice. This replaces the earlier note that
the screen does not offer pause or recovery.

## Art direction update — 2026-11-30

The owner's Warm Basalt kit sets Excavation's desktop/mobile presentation:
quiet soot/basalt chrome, bronze active controls, ember heat/tactical actions,
verdigris growth/deltas, amethyst resonance, geometric vector world art and
chamfered frames. The Hollow's existing underground forge setting is retained.
See `docs/UI_DESIGN.md` for the binding tokens, layout and future-change rules.
Garden is a visibly locked pillar until cultivation gameplay is implemented;
this presentation change does not introduce farming or buff mechanics.

## 2026-11-30: Waves without end

- A run has no last wave. It ends when the core falls or the player retires. This
  replaces the earlier limit of 100,000 waves.
- Milestones continue after wave 50: one every 25 waves, 100 Marks times the tier,
  each paid once per tier.
- Enemy health and damage grow with every wave until they reach 10^15, a limit that
  keeps the numbers safe. A boss gets there between waves 440 and 490, far beyond what the
  present upgrade caps can reach.
- Upgrades still have caps, so they decide how far a run gets.

## 2026-11-30: The guardian ladder

Each guardian has a name and opens something the first time it is beaten. This
replaces the floor goals that opened Research, the Market and Veins, and the rule
that every research project and the whole Bench were open at once. Names and
placements are placeholders.

| Guardian | Floor | First defeat opens |
|---|---|---|
| Rubble Warden | 3 | The Research screen |
| Ledger Golem | 6 | The Market |
| Seam Stalker | 9 | Veins to survey and carve |
| Lodestone Brute | 12 | Lode reading research, for Lode and blast kegs |
| Gearjaw | 15 | Gear charts research |
| Lamp Eater | 18 | Lamp relays and Long watch research |
| Clockwork Sentinel | 21 | The Clockwork Hammer, for automatic Reforge |
| Deep Colossus | 24 | Bit geometry research |
| Cinder Matriarch | 27 | Forge draught research |
| Heart of the Hollow | 30 | Hollow atlas research |

- A Guardians screen, open from the start, shows the next guardian with what it
  takes, pays and opens, then the rest of the ladder. The panel under the mine and
  the victory message name the opening.
- A screen that gains something is marked "New" until it is opened.
- A save from before the ladder keeps everything it could already use.
- The Reforge gate is unchanged: floor 15 and a first defense.

## 2026-11-30: Level limit, one armour curve, second rewards

- **Level limit:** XP is earned up to level 5, and each beaten guardian raises
  the limit by 5, to 55 after the tenth. This replaces the fixed top level of 100.
  Beaten guardians stay beaten through a Reforge, so the limit does too. A save
  with a higher level keeps it until the next Reforge and earns no more XP until
  the limit passes it. An XP geode opened at the limit gives 0 XP and says so.
  The upgrade tracks that need a level (3, 7, 11 and 15) now also depend on the
  first two guardians.
- **Armour:** each guardian's armour is its health divided by 340, rounded. Health
  is unchanged at 15 rocks of its floor, so both grow by the same factor from one
  guardian to the next. From the first guardian down: 0, 1, 1, 2, 3, 4, 7, 11,
  17 and 26.
- **Second reward:** each guardian shows a place for a second reward, marked as
  not built. It gives nothing yet.

Numbers are placeholders and not tested with players. In the automated runs
(`tools/pacing.gd`, seeds 77, 1 and 2024) cycle lengths were mostly the same as
before. The level limit held back only the policy that leaves the game running
between short sessions. One run that digs to floor 30 reached the last two
guardians about 450 seconds later; the others differ by little or are faster.
These are not human playtimes.

## 2026-11-30: collections (first working version)

Placeholder names and numbers, built to be played and tuned. All of it is earned
in the game and stays through a Reforge.

- Five groups: mining cards (from broken rocks, two slots), relics (one for each
  beaten guardian), artifacts (from geodes), sigil etchings (from Sigil Coffers)
  and rare equipment (from Bastion waves, one slot).
- Each group shows its chance and how many more events make the next find
  certain. A missing item comes first. A copy of an item at its top level pays a
  shard, and shards raise the level of an owned item.
- The Whetted Heart relic has no top level.
- The Collections screen appears once something has been found.
- Rules live in `domains/ventures/ventures.gd` and the tables in
  `content/ventures.gd`, so further small systems are mostly new table entries.

## 2026-11-30: timed work (first working version)

Placeholder names and numbers throughout. All of it runs on the game clock, also during time away,
is earned by playing and stays through a Reforge.

- **Supplies** (opens past floor 3): parcels fill by themselves up to a store limit; workshop
  machines turn ore into fuel, Cogs, blast kegs or bars, with a queue and, after three runs, a
  repeat switch; fuel boosts the automatons for a while. Keg fillings are found by throwing kegs
  and change what a throw does.
- **Companions** (opens with the first one found): one is assigned for its bonus and grows with
  broken rocks. Expeditions send the team out; companion levels raise what it brings back.
- **Exploration** (opens past floor 6): dig sites (idols), passing visitors (take a gift or trade
  ore for scrip), shooting stars (constellations) and fishing (fish cards). Anomalies turn up
  rarely among them. Every find shows its chance and its certain-after limit.

## Levels, spells and study (2026-11-30)

First working versions; every name and number is a placeholder.

- **Levels bought once** (`content/ranks.gd`): statues and monuments (Collections), shell tuning
  (Supplies), telescope, fish tributes and skill study (Exploration), arcanist training, runes and
  three specialization paths (Arcanum). The next level costs the base price times its number. A
  Reforge keeps them.
- **Arcanum** opens after the floor 9 guardian. A spell is cast with reagent, works while it lasts,
  one at a time, and rests afterwards. Arcanist training opens the spells and lengthens them.
- **Telescope:** room for more waiting shooting stars, then collection by itself.
- **Skill study:** fragments from the old gallery and long descents buy extra skill points, still
  outside Reforge.
- **Shells:** Scholar (50% more XP) and Tinker (50% more Cogs) join Breaker and Hauler.

## 2026-11-30: Goals (first working version)

Optional goals on three screens. Every name and number is a placeholder. Tables
are in `content/goals.gd`, state and rules in `domains/ventures/goals.gd`, saved
inside the optional `ventures` field.

| Screen | Opens at | Holds |
|---|---|---|
| Challenges | first guardian | Trials, task board, events, seasons |
| Mastery | third guardian | World 1 mastery |
| Records | first guardian | Completion checklist, achievements, milestones, Chronicle (run history and time away), acquisition log |

- **Trials**: five restricted runs, one at a time. A trial opens once its floor
  has been reached, counts only rocks broken on that floor or deeper, and has a
  limit in session time. Rules cut pickaxe damage or stop automatic mining,
  automatons or blast kegs. Starting one refills the floor. Giving up or running
  out costs nothing. Each is passed once for a permanent reward; two of them
  lower guardian armour (2 and 3).
- **Task board**: five repeatable tasks without a time limit, paying shards.
  Each counts from its last claim.
- **Events and seasons**: worked out from the session clock only, no service and
  no device date. One event is on at a time (30 minutes of play each) and keeps
  its progress while away; a full one can be claimed later and fills at most once
  per turn. Four events make a season. Three seasons take turns, keep their
  counts, and each gives one permanent reward after three event claims.
- **Mastery**: eight tracks of three steps, claimed in order, each step a
  permanent effect.
- **Achievements**: sixteen, claimed once for shards.
- **Checklist**: nine finite lines. Items without a top level are left out of the
  top-level line.
- **Reforge** keeps all of this except the running trial, which ends.

## 2026-11-30: longer time away, Great Heirlooms and Temper pay

Placeholder names and numbers. This replaces the one-hour base for time away and
the Temper pay of one per floor described above.

- **Time away:** four hours count from the start, still at half pace. Night
  shift, Lamp relays and Long watch research add an hour each and the Night
  Lantern adds another, for eight hours at most. The Research screen and the
  Lantern show the current limit.
- **Temper pay:** floor 15 pays 8 and floor 30 pays 16, rising by about one for
  every two floors. Quick runs and deep runs are both worth doing. Held Temper,
  Heirlooms and the Bench in older saves are unchanged.
- **Great Heirlooms:** a second set on the Heirlooms view, opened by the Deep
  Colossus on floor 24 and greyed with that goal until then. They are bought with
  Temper in any order, nothing about them is random, and they stay through a
  Reforge. The table gives the price of the first two levels; each level after
  the second costs 25% more than the one before.

| Great Heirloom | Each level | Top level | First level | Second level |
|---|---|---:|---:|---:|
| Colossus Anvil | +10% Temper from Reforge, added to the Quench Stone | 5 | 24 | 12 |
| Siege Wedge | Guardian armour 2 lower | 5 | 16 | 8 |
| Seam Dowser | +10% vein chance | 5 | 12 | 6 |
| Night Lantern | +30 minutes of time away counted | 2 | 20 | 30 |

- **Reforge screen:** before confirming it shows what the deepest floor pays,
  the next floor that pays more, examples of what the Temper could buy, and what
  this dig would lose right now.
- **Save:** optional `great_heirlooms` in version 6. A wrong entry is left out
  and never refuses the save.
- **Pace:** in 45 minutes of automated play, always reforging at floor 15 earned
  85% to 113% of the Temper earned by always digging to floor 30, depending on
  how often the policy acts. Before this change it earned roughly a tenth. These
  are not human playtimes.

## 2026-11-30: Bastion counterplay, targeting and builds (first working version)

Placeholder names and numbers, built to be played and tuned. Everything is earned
in the Bastion and stays through a Reforge.

- **Threats.** New runs use the rules "f3": the "f2" curves plus three threats, each
  with a clear answer. Skitters (from wave 11) are fast and frail and come in
  numbers. Carapaces (from wave 16) stop half of every hit. Veilers (from wave 21)
  hang back through their own wave, and while one lives the other enemies take 15%
  less damage. A run saved under "f1" or "f2" keeps its rules and meets none.
- **Targeting.** Closest (as before), farthest, weakest or toughest first. It can be
  changed during a run.
- **Loadout.** Tactic cards (separate from mining cards), modules in the sockets of
  three rings, and targeting. A run copies its loadout when it starts and saves the
  copy, so a saved run plays on exactly the same and later changes wait for the
  next run. Saved runs from before loadouts resume with none.
- **Getting them.** Every cleared wave has a 6% chance of a tactic card, certain
  within 20; every cleared elite or boss wave a 35% chance of a module, certain
  within 4. Missing items come first, copies raise a card to level 3 and then pay
  Marks. Rings open with tiers 1, 2 and 4. Research bought with Marks adds a
  second and third card slot.
- **Presets.** Three saved loadouts, switched in one tap on the new Tactics screen,
  which opens after ten cleared waves.
- **Builds.** Effects come with costs, so a loadout chooses between Marks, Charge,
  damage and a sturdier core. With an empty loadout tier reachability is not worse
  than before (`tools/pacing.gd -- tiers`, run seed 77). In automated probes the
  example economy build earned the most Marks and reached the fewest waves, the
  damage build broke boss walls the others could not, and the survival build went
  furthest in long runs. These are automated runs, not human playtimes.

### Run perks and automatic powers

- After every tenth wave of an "f3" run, three run-only perks are offered (seeded by
  the run); taking one adds its effect until the run ends. The Bastion screen says
  when one is waiting; the choice is made on the Tactics screen.
- One automatic power is carried in the loadout: Shockwave (earned at wave 25 on
  any tier) throws a crowd at the core back, at most every 30 seconds; Last stand
  (earned when tier 3 opens) raises a shield of a quarter of the core once a wave
  below 30% core; Overdrive (earned after 300 cleared waves) doubles the fire rate
  for 3 seconds in every 30. Perks, power timers and the offer are saved with the run.

### Defense drones and the companion

- Defense drones are separate from the mining automatons. Researching the Drone bay
  (300 Marks, tier 2 open) lets one drone fly with a run. The Spark drone (200
  Marks) shoots the weakest enemy in range for 40% damage every 1.5 seconds; the
  Tender drone (200 Marks) repairs 2% of the core every 2 seconds. Drone tuning
  (800 Marks, tier 4) raises both.
- The Ember hound, the defense companion, is earned at wave 25 on any tier. It
  catches one strike meant for the core every 11 seconds, a second faster per level,
  and gains a level for every 50 waves cleared while it comes along (top level 10).

### More enemies, bosses and local raids

- Brood carriers (from wave 26) break into two skitters when they fall.
- Under "f3" the boss of every 25th wave takes turns: the first boss, a Titan that
  wears a carapace (wave 50, 125, ...) and a Siege engine whose strikes go past the
  shield (wave 75, 150, ...).
- Local raids: a raid seal comes with every 25 cleared waves, at most 3 kept. A seal
  opens a raid on a tier already past wave 25: waves 21 to 25 with an elite in every
  third enemy. Clearing wave 25 ends the raid as won and brings a certain tactic
  card, a certain module and 50 Marks times the tier. A raid is saved and resumed
  like any run. A lost raid keeps the Marks of its waves.

Automated evidence after all of the above (`tools/pacing.gd`, run seed 77, empty
loadout): every tier reaches waves 10, 25 and 50 with no more workshop levels than
before, and up to 3 fewer. The `ladder` probe from a new Bastion opens all ten
tiers and reaches wave 25 on the last in 29 runs and about 6.6 hours of combat at
1x speed, against 43 runs and 9.8 hours before. Not human playtimes.

## World 1 completion and statistics (2026-11-30, provisional)

The owner asked for more statistics and a percentage counter. One completion
percentage, worked out in `domains/completion.gd`, is shown on Statistics and as
the heading of the Records checklist; the two screens read the same list.

- It counts 17 areas of World 1 (floors 1 to 30), each from its own content
  table: deepest floor, guardians, research projects, skills, Workshop levels (to
  the limit floor 30 and Master Patterns allow), automatons with their upgrades
  and shells, Lode upgrades, Bastion tiers open, Heirloom levels, Great Heirloom
  levels, Bench levels, collectibles found and at top level, trials, mastery
  steps, achievements and season rewards.
- Only state that a Reforge keeps is counted, so the total never falls. Endless
  things (rocks, ore, Cogs, Bastion waves, tasks, events) are left out; the
  Bastion counts only its tiers.
- Every area weighs the same. Each area and the total are rounded down to a
  tenth of a percent, so 100% appears only when every area is full.
- A later system adds one line to `Completion.areas()`; Statistics and Records
  pick it up without other changes.

Statistics adds a "This Reforge cycle" section (time played, floor, deepest
floor, level, rocks, ore and bars since the last Reforge, and the Temper a
Reforge would pay now) and lifetime totals for guardians, veins, kegs, research,
Bastion tiers, waves and runs, goals, Temper earned, the most Temper from one
Reforge and the fastest cycle. Bounded totals show "x of y" with a percentage.
New saved fields are optional: a save without them loads, bad values are
ignored, and a save with Reforges but no cycle start counts its cycle from the
load and says so until the next Reforge.

## 2026-11-30: cultivation and provisions (first working version)

One loop: grow crops, make them into timed items, and use the items in mining,
guardian fights, the Forge and Bastion combat. Every name and number is a
placeholder. Tables are in `content/farm.gd`, rules and saved state in
`domains/ventures/farm.gd`, upgrades in `content/ranks.gd`.

- **Unlock**: the Cultivation and Provisions screens open at floor 7 (the
  guardian on floor 6 beaten). Each crop and item also has its own floor, from 7
  to 25, checked against the deepest floor ever reached.
- **Crops**: planting costs ore. A ripe crop never withers, and a harvest that
  would not fit in the store waits on its plot. Uprooting returns nothing. There
  is one plot to start with; bar-priced upgrades add up to three more, up to 50%
  faster growth and two more places on the bench.
- **Bench**: an item costs crops plus ore or bars. Only the first item in the
  queue counts down; extra places queue work and do not run side by side.
  Cancelling returns the crops, and also the ore and bars unless a Reforge has
  happened since the item was started.
- **Slots**: one meal and one tonic work at once. A flask acts at once. Using the
  working item again adds its time, up to twice its length. Another item
  replaces it only after the player confirms.
- **Clocks**: most items use up time while playing, Gatebreaker only during
  guardian fights, and Bulwark only during Bastion combat. Chance effects draw
  from the save's seed and only while they are working.
- **Time away**: crops and the bench keep going. Items rest, except a meal when
  the player has allowed meals to work while away.
- **Limits**: ore from spells and meals together is capped at +60%. Each Hearth
  pie eaten leaves +1% ore for good, up to +20%. Haste runs mining, automatons,
  floor refills, kegs, research and the Forge twice per tick; timed work,
  guardian fights, goals and the farm still run once.
- **Reforge** keeps plots, crops, plot upgrades, items and whatever is working.
- **Saves**: the farm is a new optional field inside `ventures`; the content
  number is unchanged. A save without it loads with an empty farm, and values
  that are not valid are dropped.
- World 1 completion does not count any farm content yet.

## 2026-11-30: trial and event timers

Trials and events assumed ten ticks a second while the session clock runs at
twenty during play. A trial counted down twice as fast as shown and an event turn
lasted half as long. Both now count twenty, so the Goals section's 30 minutes of
play per event holds.

## 2026-11-30: cultivation balance, first measurement

Measured with the automated player used for pacing, not by a person, and nothing
has been tuned from it yet. The player ran until it first reached floors 7, 13,
22 and 30 (two seeds). From each of those points, one item was kept working for
five minutes with no purchases, then compared with no item. Items were tried even
below the floor that unlocks them.

**Extra ore** (both seeds, Repeat off and on):

| Item | Extra ore |
|---|---|
| Embercap ration, Hearth pie | about 30% |
| Moss pottage | 43 to 53% |
| Cave loaf | 39 to 84% |
| Glimmer cake | 21 to 29% |
| Deepbrew | 11 to 17% |
| Keen drops | 6 to 10% |
| Ironsap | 0 to 80%, depending on whether the extra damage saves a hit |
| Deepsteel tonic | 52 to 106% |
| Quickening | 60 to 87% |

Scholar stew adds no ore. It about halved the time to reach the level limit and
did nothing once the player was at the limit.

**What a full farm can keep up.** Share of play time an item can be working with
four plots at full growth speed, limited by crops or the bench, whichever is
lower: all of the time for Embercap ration, Cave loaf, Deepbrew, Scholar stew,
Keen drops, Bulwark and Ironsap; 92% for Moss pottage; 90% for Blast salts (not
in the table above); 83% for Glimmer cake; 67% for Hearth pie; 38% for Deepsteel;
34% for Gatebreaker, whose time runs only in fights; 15% for Quickening. With one
plot the best is 83% (Embercap ration) and the worst 3% (Quickening). These count
one item alone; items share plots.
All twenty pies take about 2.5 hours of play on a full farm, or about 15 hours on
one plot, if the farm grows nothing else.

**Cost against return.** As a rough sum that treats all ores as equal and a bar
as five ore (one seed, Repeat off), an Embercap ration costs 90 ore and gave 320 to 540 extra, a Cave
loaf 140 for 340 to 820, and Moss pottage 280 for 380 to 650. Deepbrew costs 180
and gave about 100 extra at floors 7 and 13, less than it costs, and about 215
at floors 22 and 30. Deeper materials are scarcer than this sum assumes.

**Concerns to settle in balance work:**

- Bulwark barely matters. In Bastion tiers 1 and 2 at four Workshop levels, a
  draught added at most one wave, whether it worked all run, from the start or
  only near the end.
- Cave loaf often gives more ore than Moss pottage for half the cost, and opens
  six floors earlier.
- Deepbrew is weak for its cost early on.
- No item speeds crops, the bench or harvest size, so better items do not feed
  back into the farm. Only farm upgrades and Hearth pie build up over time.
- Gatebreaker raises only damage that already gets past guardian armour, so it
  cannot help against a guardian the pickaxe cannot scratch. It was not part of
  the measurement.

### Garden is open (2026-11-30)

Cultivation gameplay now exists, so the Garden entry that the art direction
update kept locked opens with it, at floor 7.

## 2026-11-30: cultivation balance, first tuning

Two values changed. Measured with the automated player, not by a person: three
seeds, from the states where it first reached floors 7, 13, 22 and 30, five
minutes with no purchases, kegs thrown when ready, compared with no item. Items
were tried even below the floor that unlocks them. The figures are the median
extra ore at each of those four points.

| Item | Change | Before | After |
|---|---|---|---|
| Moss pottage | triple-ore chance 25% to 40% | 44 to 48% | 68 to 76% |
| Deepbrew, tapping twice a second | mining speed 20% to 35% | 12 to 18% | 8 to 25% |
| Deepbrew, no tapping, Repeat on | the same | 16 to 20% | 11 to 31% |

Cave loaf gave 43 to 58% while tapping. Moss pottage now gives more than that,
for twice the cost. At floor 7, below its unlock, it gave less than Cave loaf
when nobody tapped.

Deepbrew is still uneven: at one of the four points in each test, the faster
value gave less than the old one, and 50% was no steadier. The reason has not
been found. It is still weaker for ore than an Embercap ration, which costs half
as much.

Also measured, with nothing changed:

- Gatebreaker tonic: guardian fights took 7 to 12 seconds without it and 5 to 9
  with it. The guardians in this test had little armour (3 at most).
- Blast salts: three or four kegs in five minutes instead of one or two, but
  only 0 to 10% extra ore.
- Bulwark draught, working for a whole Bastion run (tiers 1 to 3, four Workshop
  levels): at 25% it added at most one wave. At 60% it usually added no more than
  two, with one run going from wave 25 to 40. A larger number alone does not fix
  it.


## 2026-12-01: held pickaxe

Four upgrade tracks, paid in bars, change how the held pickaxe plays. At level 0 it
plays as before: one rock, two swings a second, no critical hits.

| Track | Levels | Per level | Opens at player level |
| --- | --- | --- | --- |
| Swing speed | 8 | +0.25 held swings a second | start |
| Swing width | 8 | one more nearby rock, at full damage | 4 |
| Critical chance | 10 | +4% | 2 |
| Critical force | 10 | +10%, from 150% | 5 |

- Nearby means within a square around the struck rock, as the screen lays the rocks
  out, nearest first.
- There is one critical draw per swing. A critical hit is certain within twice the
  average wait (200 divided by the chance, rounded up).
- Automatons and time away are not affected.
- Reforge resets the four levels and keeps the critical hit counts.
- The new save field is optional and the save version is unchanged.

## 2026-12-01: slower mine, first pacing step

Rocks hold 220% of the health curve. Guardians stay on the curve, so their health
and armour are unchanged. Older saves keep their rock health.

Measured with the automated player (`tools/pacing.gd`), not a person: three seeds,
mean minutes to floor 30.

| Reforge run | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Active | 8.9 | 4.5 | 5.0 | 4.0 | 2.9 | 2.2 | 2.0 | 1.7 |
| Hands off | 17.3 | 7.5 | 6.1 | 4.2 | 2.4 | 1.9 | 1.9 | 1.3 |

The first run averages about 13 minutes across the two. The later runs are not
finished: the goal is for each run to take about 80 to 85 percent as long as the
one before, and these shorten far faster, above all from the first run to the
second.

Lowering rock health later needs saves written at this step to be clamped on load.

## 2026-12-01: Balance tools

This is the first step toward keeping the game's numbers in one place. Nothing the
player sees has changed, and no number has moved yet.

- `content/balance/targets.gd` holds the pacing targets: floor 30, a first run of
  10 to 15 minutes, and each later run taking 75 to 90 percent as long as the one
  before. Run-to-run ratios are judged on the hands-off player only.
- `tools/balance.sh table` writes the live numbers as one table, using the game's
  own formulas. It covers the mine, guardians, drops, upgrades, Automatons,
  prestige and progression. Farm, goals, jobs, ranks, ventures, tactics and the
  Bastion are not in it yet.
- `tools/balance.sh pace` runs the automated players and reports each run against
  the targets, with the share of time spent blocked by each cause.
  `report` reads a saved log again and `compare` puts two side by side.
- `tools/balance.sh check` confirms that the same input gives the same output.

All of these use a throwaway home folder, so they cannot touch a real save.

Building these found a fault in `tools/pacing.gd`: leftover swing time passed from
one campaign to the next when several ran together. It is fixed, and `check` now
fails if one campaign changes another. The pacing table in the section above was
measured with the fault, so some of its figures are off by a few tenths of a
minute. With the fix the hands-off runs are 17.3, 7.4, 6.4, 4.1, 2.3, 2.0, 1.8
and 1.2 minutes, and the active runs 9.0, 4.6, 4.6, 3.4, 2.9, 2.2, 1.9 and 1.6.
The conclusion is the same: later runs shorten too fast.

## 2026-12-01: loading saves after a number changes

Changing a number must never reject a save or take away something the player
owns. Damaged data (the wrong type, a negative or fractional number, nonsense) is
refused or dropped as before. Nothing the player sees has changed, no number has
moved, and the save is still version 7.

- Owned levels, items and automata above a maximum are kept.
- Timers and bad-luck counts are cut to today's limit.
- A rock healthier than its floor allows is cut to the floor's health. A guardian
  damaged beyond its health is left on its last point of health.
- Opened chests stay opened.
- A skill tree that costs more than the points earned is emptied, so every point
  can be spent again.
- The Bastion keeps the record of each tier, including tiers no longer offered.

The limits that tell damage apart from an old, higher value are in
`core/saved.gd`. They are wide, so a save edited by hand is now more likely to
load. `tests/retuned_save.gd` covers these cases by writing values above today's
limits. Temper accounting and the length of the ore and bar lists are still
strict and change with the next save version.

## 2026-12-01: balance numbers for the mine and guardians

The numbers for the mine, the swing and the guardians are now in
`content/balance/mine.gd` and `content/balance/guardians.gd`. Each tunable number
has a comment saying what raising it does. No number has moved, nothing the player
sees has changed, and the save is still version 7.

- The game only reads these numbers.
- Sizes that saves and screens are built around (rocks on a screen, floors, the
  spacing and count of guardians) are constants. The tools refuse to change them.
- Rock health and guardian health can each be set for single floors in a table.
  Rock health must never fall from one floor to the next.
- `tools/balance.sh table set=file.name:value,...` shows the numbers after a
  change, and `tools/balance.sh try file.name:value,...` also runs the automated
  player before and after. Neither writes the change to a file.

`tests/balance_layer.gd` checks that the game's scripts do not change these
numbers, that rock health never falls with depth, what the tools refuse, and that
saves load with each tunable number halved and doubled. The check for changes
reads the source for direct writes; it does not follow a table passed on under
another name.

## 2026-12-01: balance numbers for drops

The numbers for blast kegs, Lode, geodes, chests and veins now live in
`content/balance/drops.gd`. No value changed. The vein wait per kind, which was
written into the vein code, is now four settings there, and the Salvage Cache
texts read the cache setting. Single numbers can be tried for one tool run with
`set=drops.name:value`; the tables are edited in the file. Chest rank limits and
other values that set the shape of a save stay with their systems.

## 2026-12-01: balance numbers for upgrades

The track limits, player-level unlocks and prices of the pickaxe, field kit and
Workshop upgrades now live in `content/balance/upgrades.gd`, with the Workshop's
depth limit. No value changed. Each bar-priced track is now described by its
first bar, how many levels it stays on a bar, and how the amount rises, in place
of a line of code per track. Raising a track past the last bar keeps asking for
the last bar. The two depth-limit numbers can be tried for one tool run with
`set=upgrades.name:value`; the track table is edited in the file.

## 2026-12-01: balance numbers for automata

The automaton prices, upgrade limits and prices, shell price and strength,
swing timing and the Cogs a rock is worth now live in
`content/balance/automata.gd`. No value changed. Shell descriptions are built
from these numbers. A level past the end of its price list asks the last price.

A new switch, `levels_reset_on_reforge`, decides whether a Reforge takes Power,
Speed and Reach back to level 0. It is off, so a Reforge keeps them as before.
Automatons, Cogs and shells are kept either way, and the Reforge screen's lists
follow the switch. Single numbers and this switch can be tried for one tool run
with `set=automata.name:value`.

## 2026-12-01: Stage 0 component and resource audit

Read [the audit](development/COMPONENT-AUDIT-2026-12-01.md), the generated
[resource index](development/RESOURCE-MAP-2026-12-01.md) and its machine-readable
[evidence](development/evidence/resource-map-2026-12-01.json). This is measurement
and tooling only, not a gameplay change. Tables are imported live; rule-only
sources/uses are explicit and tested. Unknown recipe resources and orphan stocks
fail the new `resource_map` suite.

Main findings: fragments have only 60 lifetime spending; Cogs, Lode, vein stocks
and several other retained currencies outlive their capped shops. Generic ore
costs follow the deepest material, while early bars already feed repeatable farm
consumables. Alloy demand is largely finite. Existing bar-paying jobs and Slag
filling are exceptions to a literal Forge-only rule and are unchanged. No new
ore-to-bar bypass is authorized. Twelve hours away currently credits only 2–4
effective production hours. The crew achievement asks for five workers although
new ownership caps at four; this audit records rather than fixes it.

Live code remains thirty floors, ten ores, state version 7/content 15. The
floor-250 proposal and historical numbers do not override it. Reforge payout is
still anchored to the floor limit: the separate anchor change required before
Stage 2 has not landed on this baseline. No prestige, guardian, XP, floor,
unlock, save or UI behavior changes here.

## 2026-12-01: Stage 1 proposed component supply chains (not implemented)

The [full proposal](development/COMPONENT-CHAIN-DESIGN-2026-12-01.md) joins
existing basic fuel with Mossbinder (farm) and Vent jackets (forged bars through
existing timed jobs) into Banked fuel. It proposes an optional 24-level crew
track, cross-system storage/batching purchases and repeatable services consuming
early materials, alloys, fragments, Cogs, Lode, vein stocks, shards and Marks.
Only three new stocks; existing screens, Forge-only new bar conversion, current
progression gates and required progression remain intact. Every proposed new
stock/upgrade/paid queue is kept through Reforge; new refund receipts classify
kept and reset ingredients separately. These are proposals, not changed rules.

The illustrative 24-level track costs 1,697 refined units. With stocked inputs,
prioritized batching and the stated two-check-in policy, production plus install
clocks total 179 simulated hours (~35.8 policy days); first upgrade ~2.5 days after
its late-game source gate. These are analytical draft calculations, not pacing
runs, device tests or proven long-term balance. Missing raw/crop supplies and
capacity prices can lengthen them; shared shard/input acquisition rates remain unverified.
The model respects the existing offline cap, not twelve full production hours.

Stage 2 is not started. It requires owner approval, the separate Reforge pay-
anchor change on main, identical legacy behavior/saved keys, strict component
boundaries and an independent equivalence check per extraction commit. Reforge/
floor-limit migration is last and still requires separate permission. The
proposal ends with decisions for the owner; stop after this document stage.
## 2026-12-01: owner correction — Reforge uses current player level

This supersedes earlier floor-based eligibility/pay. Reforge requires current
player level 15 and, for the first one, tier-1 Bastion wave 1. Floor depth is not
an eligibility or payout input. Base Temper is 8 at level 15, 16 at level 30,
and continues on the same integer slope: 21 at 40, 29 at 55. Lifetime best level
does not pay. Existing Heirloom bonuses/prices, level costs, guardians, floors
and reset/retention rules remain as before.

Automatic Reforge uses a level target plus its existing wait. Legacy floor
settings initialize the new target numerically, with the original saved field
preserved. Preview/guide/HUD/statistics explain current level and the next payout.
Save format/content/version are unchanged, with tolerant optional `bench.level`.
Existing earned Temper/purchases are retained. Older executables are not guaranteed
to accept newly earned level-based saves.

See [rules, compatibility and measured probes](development/LEVEL-REFORGE-2026-12-01.md).
Three-seed, three-cycle automated first-run means: level-15 target 5.93 minutes
active / 10.41 handoff; level-30 target 8.49 / 17.00. These are scripts, not human
playtimes or a finished balance claim. This is the separately authorized prestige
change; the proposed component extraction is not implemented by this commit.

## 2026-12-02: Stage 2 — Statistics owner

Statistics is the first extracted component. Counters, bests and cycle snapshots
now have a private owner, detached views and primitive clock/rock facts. Gameplay,
serialized keys, retention, reward timing and partial-cycle loading stay identical.
No chain or new player action is added. [Migration and verification](development/COMPONENTS-2026-12-02.md#statistics-extraction).

## 2026-12-02: Stage 2 — Chests and sigils owner

Chests now owns cache/coffer progress, sigil ranks and its original saved section.
Rewards, costs, rock thresholds, current and grandfathered counts, Reforge retention
and visible screens remain unchanged. [Migration and evidence](development/COMPONENTS-2026-12-02.md#chests-and-sigils-extraction).

## 2026-12-02: Stage 2 — Geodes owner

Geodes now owns its counters, deterministic openings and both bad-luck limits.
Shared chance math moved unchanged into core; displayed odds use own content.
Rewards, saved data, Reforge retention and mining/event timing stay identical.
[Migration and evidence](development/COMPONENTS-2026-12-02.md#geodes-extraction).

## 2026-12-02: Stage 2 — Lode owner

Lode now owns stock, upgrade and per-rock counters, pity, save restore and its
existing visibility predicate. Research, effects, costs, grandfathered ownership
and Reforge retention stay identical. No floor-limit code or gameplay numbers
change. [Migration and verification](development/COMPONENTS-2026-12-02.md#lode-extraction).

## 2026-12-02: Stage 2 — Kegs owner

Kegs now owns charges, refill timing, wick count and its existing eligibility
checks. Lode effects arrive as primitive facts. Job rewards, provision fills,
damage, haste/away behavior, saved data and Reforge retention stay identical.
[Migration and verification](development/COMPONENTS-2026-12-02.md#kegs-extraction).

## 2026-12-02: Stage 2 — Veins owner

Veins now owns surveys, carvings, stocks, pity, fractions, seen versions and find
announcements. Surveys consume the same existing bars through a public payment
port, then the same held veins. Rewards, costs, gates, saves and Reforge retention
remain identical. [Migration and verification](development/COMPONENTS-2026-12-02.md#veins-extraction).

## 2026-12-02: Stage 2 — venture Wallet owner

The five existing venture currencies now have a private Wallet owner and public
grants/spends. Saved nesting, income, prices, caps, zero-entry load behavior and
Reforge retention remain unchanged. No new currency or screen.
[Migration and verification](development/COMPONENTS-2026-12-02.md#venture-wallet-extraction).

## 2026-12-02: Stage 2 — Finds owner

Collections, equipment, growth, drop counters and acquisition history now have a
private Finds owner. Goals-before-Finds ordering, immediate bonus updates, shard
duplicates, prices, saved fields and Reforge retention stay identical.
[Migration and verification](development/COMPONENTS-2026-12-02.md#finds-extraction).

## 2026-12-02: Stage 2 — permanent venture ranks owner

Permanent rank levels, costs, prerequisites and effects now have a private owner.
Current facts and an adapter to existing payments replace Session dependencies.
Gameplay, numeric saved map, text, gates and Reforge retention remain unchanged.
[Migration and verification](development/COMPONENTS-2026-12-02.md#permanent-venture-ranks-extraction).

## 2026-12-02: Stage 2 — Goals owner

Trials, task/event/season claims, mastery, achievements and run history now have a
private Goals owner. Existing rewards, timing, event ordering, thirteen saved
fields and Reforge retention remain unchanged. Challenges/Mastery/Records keep
their screen IDs and use public projections. No new gameplay or supply chain.
[Migration and verification](development/COMPONENTS-2026-12-02.md#goals-extraction).

## 2026-12-02: Stage 2 — Jobs owner

Timed work, stocks, paid queues, repeats, shared pools, spell cooldowns and reward
collection now have a private Jobs owner. Existing six-field saved data, rewards,
Reforge retention, time-away behavior and UI remain unchanged. Farm provisions
use public timer operations. The three existing bar-paying jobs remain unchanged;
no new recipes or bar routes are added.
[Migration and verification](development/COMPONENTS-2026-12-02.md#jobs-extraction).

## 2026-12-02: Stage 2 — Farm owner

Cultivation, the serial provision bench, meal/tonic clocks, flasks, permanent pie
ore and seeded effects now have a private Farm owner. Existing ten-field saved
data, prices, caps, timing, time-away behavior and Reforge/refund rules remain
unchanged. Current-epoch cancellation uses the original paid ore tier; after
Reforge only crops return. No new recipes, bar routes or UI are introduced.
[Migration and verification](development/COMPONENTS-2026-12-02.md#farm-extraction).

## 2026-12-02: Stage 2 — Market owner

Gold, gear and contract rotation now have a private Market owner. Existing sale
caps, rounding, prices, effects, four-field saved data and Reforge reset remain
unchanged. UI and Ledger use public queries. The existing Reforge reset delegates
Market construction to World without moving prestige rules. No new gameplay.
[Migration and verification](development/COMPONENTS-2026-12-02.md#market-extraction).

## 2026-12-02: Stage 2 — Research owner

Permanent projects, their paid prerequisite queue, progress and effects now have
a private Research owner. Existing three-field saved data, gates, prices, clocks,
Marks/bar routing, Reforge retention and epoch-based cancellation remain unchanged.
UI and telemetry use public projections. No new project, queue capacity or offline
limit is introduced. [Migration and verification](development/COMPONENTS-2026-12-02.md#research-extraction).

## 2026-12-02: Level ownership, unchanged XP progression

Stage 2 moves XP hundredths to a private Level component. Rock/reward earning,
guardian earning limits, level costs, upgrade gates and Reforge pay stay unchanged.
Existing above-cap XP remains owned; the optional top-level numeric `xp` key keeps
its old validation and corruption bound. Reforge invokes the owner's reset at the
same point, without moving prestige or floor-limit rules. No new content or clock.

## 2026-12-02: Skills ownership, unchanged derived points

Stage 2 moves the ordered purchased skill tree to its private component. The same
Coffers and skill-study bonuses determine points; there is no new wallet. Prices,
parents, effects, UI, unlocks and permanent Reforge retention stay unchanged.
The saved `tree` array keeps its validation/order and overbudget refund behavior.

## 2026-12-02: Guide ownership, unchanged getting-started flow

Stage 2 moves the guide's step/pause state into its own component. Objectives,
text, destination, pause/resume and explicit finish behavior remain unchanged.
Progress still updates at the existing UI refresh site, not on a new timer. Old
or damaged guide sections still leave the save playable with guidance paused.

## 2026-12-02: Navigation state ownership

Stage 2 moves pins, retained legacy access and unseen-screen markers into one
private Navigation component. The three top-level saved lists, screen IDs, pin
capacity, guardian unlock rules and legacy access migration remain unchanged.
Empty pins remain a choice; notification lists are not limited by pin capacity.
Reforge keeps the same selections and entitlements. No screens or features added.

## 2026-12-02: Automatons ownership, unchanged movement and Cogs

Stage 2 moves automaton ownership, Cog stock/fraction, shared upgrades, shells,
clock and route/RNG state into their component. Prices, unlocks, random target
choices, travel speed, wind-up, reach, rewards and offline progression stay
unchanged. The same saved `automata` section retains existing and grandfathered
ownership. Reforge keeps the crew and follows the existing upgrade-reset setting.

## 2026-12-02: Forge ownership, unchanged manual production

Stage 2 moves Forge stocks, paid batch, timer and alloy rules into their owner.
The same manual Forge action pays every ore tier atomically through a narrow
resource port. No ore-to-bar route, recipe, output or automation is added. Existing
bar-paying jobs stay unchanged: crate 8, foundry 60 and survey 12, with their
existing team scaling. Prices, effects, production times, unlocks and time away
remain identical. Reforge still clears Forge; all saved keys/types are unchanged.

## 2026-12-02: Bastion ownership, unchanged combat and records

Stage 2 places Bastion behind a public component interface. Combat, curves, tiers,
prices, Marks/Charge, milestones, loadouts, run recovery and Reforge retention stay
unchanged. The existing bar milestone remains; replacing it with a bridge is a
separate queued task. All saved keys, rule identifiers and run schema are retained.
No new feature, currency, screen or bonus is introduced.

## 2026-12-02: Tactics ownership, unchanged finds and loadouts

Stage 2 moves cards, modules, research, presets, drop counters and raid seals
into the Tactics owner. Existing loadout, targeting, companion, research, raid
and drop rules remain unchanged. Marks are paid and credited through live public
ports, preserving capped reward and statistics order. Reforge keeps Tactics;
saved keys, types, tolerant restoration and grandfathered ownership stay identical.

## 2026-12-02: Guardians ownership, unchanged gates and combat

Stage 2 moves beaten guardians, persistent damage and fight/cooldown/swing state
into the Guardians owner. Health, armour, timing, first-defeat bars/Cogs, floor
ceilings and unlocks stay identical. Existing saved damage and legacy floor-based
migration retain their validation behavior. Reforge keeps defeated guardians and
damage and stops the active fight as before. No floors or guardian content added.

## 2026-12-02: Mining ownership, unchanged production and progression

Stage 2 moves rocks, ore/fraction, floor/repeat state, pickaxe/tool levels,
critical-hit stream, automatic-mining entitlement/settings and refill clocks
into Mining. Swing, splash, crit, ore/XP ordering, upgrade prices/gates, guardian
ceilings and time-away simulation stay unchanged. Forge remains the manual bar
production action. Reforge still resets the dig and ordinary tool levels while
keeping Workshop levels, critical counts and automatic mining. Reforge pay remains
based on player level; no floor/level limit, pay or unlock changes are introduced.

## 2026-12-02: Bench ownership, unchanged Temper upgrades

Bench becomes its own Stage 2 component for upgrades and automatic-Reforge
settings. Prices, effects, gates, wait choices and kept ownership remain unchanged.
Saved legacy floor settings remain payload only; the trigger still uses player
level. Reforge restarts the same wait. No offline Reforge or new upgrade added.

## 2026-12-02: Prestige ownership, unchanged level-based Reforge

Stage 2 moves Temper, Reforge count, Heirlooms/Great Heirlooms and their seed into
Prestige. Level-based pay, first-wave requirement, prices, unlock selection and
reset/retention behavior remain unchanged. Bench spends Temper through the same
public currency port. Legacy Heat and existing ownership still load. No currency,
price, floor/level limit, payout, gate or progression feature changes are added.

## 2026-12-02: Clock ownership, unchanged time accounting

Stage 2 moves total simulation ticks and credited away ticks into Clock. Fixed
phases, catch-up limits, saved counter strings and Reforge retention stay identical.
Partial catch-up advances total ticks; credited away ticks change once, on completion.
No offline limit, production rate or automatic-Reforge behavior changes are added.

## 2026-12-02: Device preferences ownership

Stage 2 isolates the existing device preferences. Reduced motion and notation keep
their defaults, path and JSON representation. They survive Reforge and unreadable
game saves. No new setting, screen, game-save field or gameplay behavior is added.

## 2026-12-02: Completion projection boundary

Stage 2 separates the shared Statistics/Records completion calculation. The same
17 finite areas, reachable tops, equal weighting, integer rounding and explanatory
text remain. It derives from kept progress, owns no stock and adds no save fields,
features, screens or progression gates.

## 2026-12-02: Persistence ownership, unchanged recovery and away rules

Stage 2 isolates save files, backups, recovery, revision and UTC catch-up budgets.
Flat state keys, save/envelope versions, checksums, backup cadence and recovery
choices remain unchanged. Time away retains its original cap, fixed initial
budget and completion-only away credit. Reforge does not alter save metadata.
No feature, production clock, screen or progression rule changes.

## 2026-12-02: Stage 2 composition completed without new gameplay

The component separation now includes shared phase/reward/effect dispatch and the
completion, clock, preferences and persistence boundaries. Existing production,
prices, gates, floor/level limits, level-based Reforge pay, retained progress,
Bastion combat and save formats remain unchanged. Foreground actions still pass
through Game.act; away retains its old cap and production rules. No chain, sink,
new currency, bridge bonus, screen or queue behavior has been added. The old
Bastion bar payout and jobs that already pay bars remain unchanged for the later
separately scoped work. Stage 3 recipes remain a later approval boundary.

## 2026-12-04: Guardian ranks

Once all ten guardians are down they can be fought again in the same order, as
ranks 2 to 6. Each rank has four times the health and one and a half times the
armour of the one before, and each win pays the guardian's usual bars. Clearing a
rank of all ten raises the player level limit by 10, to at most 100. Ranks are
kept through a Reforge and never close a floor. A save without a rank loads as it
did before. All rank numbers are placeholders.

## 2026-12-04: Temper curve and Heirloom tiers

Above the Reforge level gate, Temper pay now doubles every 10 player levels
instead of rising in a straight line: 8 at level 15, 22 at 30, 128 at 55 and
2,896 at 100. This replaces the straight line described earlier in this file.
Temper already earned and the saved Temper numbers are unchanged. Unspent Temper
is cut at 1,000,000,000,000 and never refuses a save.

Three further Heirloom tiers (second, third and fourth casting) of five
Heirlooms each open after guardian ranks 2, 4 and 6, for 500, 4,000 and 30,000
Temper. Their levels multiply pickaxe damage, ore from rocks, XP from rocks,
automaton damage or Cogs, each tier on its own, so later tiers do not shrink
earlier ones. Opened tiers are kept through a Reforge. All curve and tier
numbers are placeholders.

## 2026-12-04: Opened screens stay open

Raising the number that opens a screen or a ladder entry never closes it for a
save that already opened it. New games follow the new number. A save carries an
`opened` list only when it differs from what the first numbers would give; a save
without the list is read by those first numbers, which are frozen in
`content/unlocks.gd`.

## 2026-12-04: Difficulty curve

Rock health now grows 25% a floor instead of 16%, so floor 30 rocks and
guardians are about nine times tougher than before. In a paced run of one hour a
day, the ten guardians now take about two days instead of under half an hour.
Guardian armour is one point for every 2,400 health (was 340), which keeps the
first guardians unarmoured and the tenth at 32 armour. Each guardian rank now has
100 times the health of the one before (was four times); this replaces the
number in "Guardian ranks" above. Measured in a one-hour-a-day run: rank 2 on
day 4, rank 3 not yet by day 10. The planned calendar (rank 2 on day 10, one rank
every five days) is not reached by these numbers alone: rank 2 comes early and
later ranks come slower. Raising the level limit per rank was tried and does not
change the calendar. All numbers are placeholders, set from pacing runs with one
seed and one play style. At 25% a floor, a decimal holds rock and guardian
health to about floor 3,160 instead of the 4,750 given in docs/BIG_NUMBERS.md,
still far past the planned 250 floors.

## 2026-12-04: First run target

`content/balance/targets.gd` now aims the first run at 45 to 90 minutes, in step
with the pacing calendar in `tools/pacing.gd` and the owner brief of 2026-11-30.
It replaces the 10 to 15 minute figure in the balance tools section of
2026-12-01. No game number changed.

Measured the same day with three seeds, one cycle, `basis=floor stall=7200
hours=4`: the hands-off player reaches floor 30 in 67.7 minutes and the active
player in 50.4, both inside the target. Under the default 10 minute stall limit
every seed gives up at floor 27, mostly at a guardian, so the report shows the
run as out. These runs are one continuous sitting, not a day of short sessions.

## 2026-12-04: Sixteen hours away

This replaces the time-away numbers in "2026-11-30: longer time away" above.

- **Limit:** eight hours count from the start. Night shift and Lamp relays add
  two hours each, Long watch three and the Night Lantern one, for sixteen hours
  at most. All of it is earned in play; nothing is sold.
- **Pace:** 75% of the counted time is played out, at the game's normal twenty
  ticks a second (was half pace). Eight hours away play as six, sixteen as
  twelve. Being away pays well, playing pays more. Idle Bastion Marks follow
  the same credited time.
- **Report:** the return screen shows the time away, the time credited and the
  percent, and names the limit when it cut the absence short.
- **Catch-up:** absences of more than ten minutes of play are worked out in
  coarse steps: mining runs at a measured rate and the other systems skip to
  their next event. Sixteen hours take a few seconds; the result stays within a
  few percent of tick-by-tick play.
- The cap (`offline_seconds`, `offline_seconds_most`) and the 75%
  (`offline_percent`) are balance constants in `content/balance/progression.gd`.
- **Chronicle:** every absence of a minute or more adds one line to the
  Chronicle (the Records log that was called Run history): time away, time
  credited, the percent and the main gains, for example "Away 16h00, 12h00
  credited at 75%: +1.2m ore, +3.4k bars, +340 Cogs". Nothing is refined or
  crafted for the player while away beyond what already runs on its own.

## 2026-12-04: Bastion late waves grow as a power of the wave (rules f7)

New Bastion runs use the rules "f7". They keep every f6 rule: threats, bosses,
overlapping waves and the gunner. Only the growth curve changes. A saved run keeps
the rules it started under, so f1 to f6 runs resume and play exactly as before.

- Waves 1 to 25 grow as before: health x1.135 and damage x1.10 a wave, so tier 1
  starts the same.
- After wave 25 a fixed factor per wave no longer applies. Growth follows a power of
  the wave: ((s + late) / s)^p, with late = wave - 25 and s = p / ln(k). It starts at
  slope k (health 1.035, damage 1.025) and tends to wave^p. Health uses p = 2.2.
  Damage uses p = 1.6, so it grows more gently than health.
- Each tier is the same step as in f6 (x1.30 health and x1.20 damage), so waves 1 to
  25 are identical to f6 on every tier. Opening a tier is as hard as before, and the
  climb to the top tiers stays as long.
- Marks for a wave are unchanged up to wave 25 (tier x (1 + wave / 5)). After that an
  f7 run pays tier x (wave + 95) / 20, so the pay climbs a quarter as fast. Runs go
  about twice as deep, and without this a minute of defense paid about twice as much.
  Idle Marks use the same table. Runs under f1 to f6 are paid as before.

Probe (`tools/pacing.gd -- depth`, seed 77, Power 20, Ward 3, workshop at the
tier's cap, cheapest Charge upgrades first, fought to defeat, no cards or modules):

| Tier | f6 waves / minutes / Marks | f7 waves / minutes / Marks |
|---|---|---|
| 1 | 93 / 50 / 1150 | 200 / 112 / 2538 |
| 5 | 82 / 45 / 4750 | 150 / 84 / 8672 |
| 10 | 67 / 37 / 6160 | 100 / 56 / 9906 |
| 11 | 50 / 27 / 7359 | 98 / 55 / 12473 |
| 15 | 49 / 27 / 5310 | 50 / 27 / 10884 |
| 20 | 25 / 13 / 3600 | 25 / 13 / 3600 |

Up to tier 11 a run from a new record lasts about 1.5 to 2.2 times as long and, with
its first-time milestones (paid for each of the extra waves it reaches), pays 1.6 to
2.2 times the Marks. Tier 20 is unchanged. The wave pay alone, per minute and
without milestones, stays close to f6:

| Tier | f6 wave Marks a minute | f7 wave Marks a minute |
|---|---|---|
| 1 | 19 | 16 |
| 5 | 81 | 73 |
| 10 | 134 | 121 |
| 11 | 116 | 130 |
| 15 | 152 | 135 |
| 20 | 123 | 123 |

Opening tiers (`tools/pacing.gd -- ladder power=20`):

- Tiers 1 to 10: tier 10 opens on the ninth run, after 3.1 h of combat, under both.
- Tiers 11 to 20, with guardian rank 6: wave 25 on every tier takes 493 runs and
  107 h of combat, the same as f6.
- A player who lets every run end in defeat opens tiers more slowly, because runs
  are longer: in a 30-day casual probe (seed 77) tier 11 opens on day 10 (f6: day 6).
  Ending a run once the next tier opens, it opens on day 3.
