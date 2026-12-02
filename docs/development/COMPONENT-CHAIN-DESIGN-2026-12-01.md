# Stage 1: component and supply-chain proposal — 2026-12-01

**Proposal only; nothing in this document is implemented or approved.** Baseline
is Stage 0 on main `b24b937`; see [the live audit](COMPONENT-AUDIT-2026-12-01.md).
Only World 1 (floors 1–30). No new screen, navigation entry, currency-for-its-own-
sake, required progression gate, or change to existing prices/rewards/unlocks.
Stage 2 must wait for the separate Reforge pay-anchor change and owner approval.

## What to connect first

Keep basic fuel, its kiln recipe, Stoke and Cog tracks as they are. Add only
three useful stocks: a farm binder, a forged-part intermediate, and refined fuel.
Other proposed repeatable services are running jobs/effects, not new currencies.
Every new row/action has the common disclosure/availability gate: **already
reforged (`reforges > 0`), existing `heirlooms.great` access, and an owned crew**.
These reuse existing facts, add no new unlock threshold and change no old rule.
Source-specific gates below are additional requirements. Even a fresh save pushed
to floor 24 sees no new chain before its first Reforge.

New production joins existing Supplies/Provisions rows; the new crew track lives
beside the existing tracks on Automatons. Capacity purchases use existing rank
rows, progressively shown. The first hours up to Reforge receive no new controls.

```mermaid
flowchart LR
  Ore[Existing ore] --> Kiln[Existing kiln / basic fuel]
  Ore --> Forge[Manual Forge / bars]
  Ore --> Crop[Lampmoss plots]
  Crop --> Binder[Mossbinder / farm bench]
  Early[Cinderite ore] --> Binder
  Forge --> Jacket[Vent jackets / timed job]
  Kiln --> Refined[Banked fuel / timed assembly]
  Binder --> Refined
  Jacket --> Refined
  Refined --> Crew[Combustion tuning / Automatons]
  Forge --> Crew
  Finds[Shards / discoveries] --> Capacity[Tank and batch capacity]
  Expedition[Fragments / exploration] --> Capacity
  Capacity -. bounded capacities .-> Refined
  Binder --> Service[Optional service jobs]
  Jacket --> Service
  Alloys[Early and later alloys] --> Service
  Cogs[Cogs / Lode / vein stocks] --> Service
```

Depth counts transformations including the final upgrade/use: ore→bar→jacket→
banked fuel→upgrade is four; ore→crop→binder→banked fuel→upgrade is four. Basic
fuel takes fewer steps. An alloy is **not** inserted into the jacket recipe:
that would make a five-step path. Higher upgrades consume alloys directly.
Service inputs include binder and jacket, so their finished effect joins farm
and workshop/Forge production. No recipe produces bars or replaces a Forge action.

## Proposed recipes, with exact starting data

Audit resource IDs below are labels for adapters to existing balances; they do
not rename saved keys. New IDs are `crafted.mossbinder`, `crafted.vent_jacket`,
`crafted.banked_fuel`. A bar means the actual named forged/owned bar, never raw
ore converted by a job. These values would move to `content/` with scalar tuning
under `content/balance/chains.gd` and the existing Overrides registry in Stage 4.
They remain document data in this stage.

| Recipe | Inputs per run | Output | Base active time | Existing location and gate | Reforge |
|---|---|---|---|---|---|
| Basic fuel, unchanged | 80 deepest-tier ore | 1 existing fuel | 2m30s | Supplies / existing kiln gate | Existing fuel and paid job kept |
| Mossbinder | 2 Lampmoss crops + 20 Cinderite ore | 4 binder | 10m | Provisions / common chain gate; Lampmoss already known at best floor 10; cultivation open | Stock, queue/progress kept |
| Vent jackets | 2 Mossiron bars + 1 Cinderite bar | 4 jackets | 30m | Supplies / common chain gate; open Supplies and these materials already obtainable | Stock, queue/progress kept |
| Banked fuel | 1 basic fuel + 1 binder + 1 jacket | 1 refined fuel | 2h | Supplies / existing `heirlooms.great` ladder fact (Deep Colossus) and a crew owned | Stock, queue/progress kept |
| Combustion tuning level L | `ceil(2 × 1.25^(L−1))` banked fuel + `ceil(L/3)` Cinderite bars + `ceil(L/8)` Kilnsteel + later-alloy supplement below | +1% automaton damage, 24 levels, +24% maximum | First install 8h; later 4h each | Automatons / same Great-Heirloom access and crew; reveal once chain inputs can be made | Level, paid installation/progress kept |

Later-alloy supplement: none at levels 1–6; `ceil(L/6)` Gravebrass at 7–12;
the same quantity of Wyrmglass at 13–18; Crownmetal at 19–24. Cinderite bars and
Kilnsteel remain in **every** level. Crownmetal still requires its existing floor-
28 ore; the new chain does not unlock it. Ordinary mining/guardians/Reforge never
require any of these purchases. A missing input is shown as a goal, not fabricated.

Why each intermediate exists:

| Stock | Stage 0 problem it fixes | Competing uses / owner |
|---|---|---|
| Mossbinder | Generic ore costs abandon early ore; crops mostly end in self-contained buffs | Requires explicit Cinderite; feeds fuel and services; Farm owns stock |
| Vent jacket | Early bars lose demand outside a few provisions; workshop jobs mostly convert one stock directly | Requires forged early bars; feeds fuel and services; Jobs owns stock |
| Banked fuel | Basic fuel has one repeat boost and finite shell tuning; crew Cogs shops finish quickly | Joins three production branches; buys durable crew tuning or optional indexed service; Automatons owns tank |

The fuel track is a separate optional multiplier after existing crew damage
phases, neutral at level 0, capped at +24%. It does not add Reach or multiply ore
per rock. Existing Cog levels/prices/caps, basic fuel effects and prestige are
unchanged. The initial installation time is a proposed pacing mechanism, not an
approved new calendar lock; see questions below.

## Capacity and throughput must grow with prices

A rising-price track without rising throughput would create multi-day material
walls. All following purchases cost **other systems'** output. They are optional
rank rows in existing screens, not extra systems/screens. Each is permanent;
all four levels are theoretically buyable once the existing gate is met and the
costs are owned. Level bands used in the model are a spending policy, **not new
unlock gates**. No capacity purchase requires banked fuel or its own output.

| Track / level j=1..4 | Exact proposed cost at j | Limits after each purchase | Location / existing gate |
|---|---|---|---|
| Batching fixtures | Shards `[2,4,8,16]`; Cogs `[100,400,1600,6400]`; fragments `[2,4,8,16]`; Kilnsteel `[2,4,8,16]`; plus `[none,2 Gravebrass,4 Wyrmglass,8 Crownmetal]` | Banked-fuel units/run `[4,16,64,256]`; binder/jacket/kiln runs per batch `[4,16,64,64]` | Supplies / Great-Heirloom access; all inputs' existing source gates |
| Tank rivets | Shards `[1,3,9,27]`; Cinderite veins `[2,4,8,16]`; Kilnsteel `[1,2,4,8]` | Refined-fuel tank `[32,128,512,1024]`, from 8 | Automatons / same gate; surveyed Cinderite vein and its stock owned |
| Material bins | Shards `[1,3,9,27]`; Cogs `[50,150,450,1350]`; each of Cinderite and Mossiron bars `[4,8,16,32]` | Binder and jacket stores `[256,1024,4096,8192]`, from 64 | Supplies / same gate; shared rank publishes capacities to Farm and Jobs |

A batch consumes N times every input and yields N times every output in the
recipe's fixed time, up to its declared batch capacity. **No yield-from-nothing
multiplier.** Jobs still runs one batch per pool; the Farm bench still runs one
batch at a time. Existing unupgraded recipes retain batch size one. Batching the
kiln is an optional later cross-system upgrade to its throughput, not a replacement
of basic fuel, its unit cost or Stoke. This requires explicit approval below.

Batch sizes are bounded by owned inputs, paid queue capacity, output reservations
and storage room. A tank must fit a proposed purchase (the final price 339 fits
1024), or planning names the capacity purchase first. Existing ownership over a
changed cap is kept; production pauses rather than deleting earned stock.

## Repeatable old-material sinks (Stage 5 proposal)

Use existing job rows with `while` effects and mutually exclusive service pools.
They are optional alternatives to production/upgrades, do not pay bars, and create
no new stocked item. All ingredients are consumed at start. Effects stop at the
end of the job; paid time continues through Reforge and credited absence. They
remain useful after a finite track is full.

| Service / exact input recipe | Duration and benefit | Existing screen/gate | Problem addressed |
|---|---|---|---|
| Indexed shift: 1 banked fuel + 1 fragment + 2 Cinderite bars | 2h, +10% new-chain work speed; does not shorten crew installation | Supplies / same refined-fuel gate | Fragments gain recurring use; refined fuel competes with durable tuning |
| Rack service: 1 binder + 1 jacket + 1 Kilnsteel + 50 Cogs + 1 Lode | 1h, 10% faster keg refill | Supplies / Lode already researched and all ingredients' sources available | Repeat Cogs/Lode/early-alloy demand |
| Reinforced rack service: same inputs plus 1 Gravebrass, Wyrmglass or Crownmetal | 1h, respectively 15%, 20% or 25% faster refill; replaces weaker service, does not stack | Same row's variants, only when their alloy can be made | All later alloys keep early Kilnsteel in demand |
| Survey ledger: 1 binder + 1 jacket + 2 Cinderite bars + 5 veins of a surveyed kind | 1h, +10% vein chance; any of the fourteen named kinds can pay | Exploration / Veins already open, corresponding survey complete | Every vein stock has a recurring sink |
| Tool polish: 1 binder + 1 jacket + 1 Kilnsteel + 1 shard | 2h, +5% crew damage; does not stack with itself | Supplies / refined-fuel gate and collection stock owned | Recurring shard use, competes with capacity ranks |
| Watch forecast: 1 binder + 1 jacket + 5 Cinderite bars + 20 Marks | 2h, +10% new-chain work speed; same speed cap/pool as Indexed shift | Supplies / refined-fuel gate and earned Marks | Recurring Marks sink, competes with Bastion/Research |

All variants share a service pool for their effect. New chain speed caps at 10%,
new temporary crew damage at 5%, refill service at 25%, extra vein chance at 10%.
Apply each cap once in the shared effect phase registry; do not silently cap or
rewrite unrelated legacy bonuses. Replace/cancel rules and displayed remaining
credits are explicit before spending. No service is required to mine, fight,
smelt or Reforge. Basic fuel still competes between Stoke, shell tuning and the
refined chain; early bars compete with farm consumables, research and services.

Temper is deliberately **not** given a new sink here: prestige work is reserved.
Its finite demand is an audit finding for the owner, not authorization to change
that economy. Gold already gains fresh demand per Reforge. Finite skill points
and finite coffer entitlements need no artificial endless sink. Ordinary new
power uses ×1.25 prices; any later permanent-speed track should start ≥×1.35;
Reach remains the existing short ×high-cost track, with no new Reach feature.

## Time estimates and assumptions

These are **analytical estimates, not game runs or human playtimes**. Clock zero
is having already reforged and reached the existing Great-Heirloom gate, with
crew and source systems usable, not
starting a fresh save. Calendar estimates use two check-ins/day, one total active
hour/day and the initial four-hour away cap per check-in at 50%: about **five
simulation hours/day**. They assume Stage 6 queued harvesting/replanting, enough
raw inputs, actual manual Forge batches at check-ins, services off, and capacity
purchases prioritized. They exclude the time to acquire those upgrades/inputs;
that exclusion is material, especially for scarce shards.

Fuel-track spending policy: first level at batch 1; fixture levels 1/2/3/4 before
crew levels 2/7/13/19. Not a gameplay gate. Tank/bins are bought before a planned
batch would exceed them. Binder/jackets/basic fuel prepare in parallel; assembly
follows them; installation follows assembly. One new crew installation at a time. The illustrative JIT policy starts the next
level's upstream preparation only after the prior installation finishes and does
not optimize leftover stock. Real players can pipeline production during an
installation; the total below is that policy's elapsed estimate, not a general
lower bound. Raw acquisition can increase it and pipelining can reduce it.

| Chain / upgrade | First new upgrade | Last upgrade / whole track | Assumptions and remaining risk |
|---|---|---|---|
| Combustion tuning, 24 levels | 2 fuel require 4h assembly + 30m upstream + 8h install = 12.5h simulation, ~2.5 policy days after source gate | Final level costs 339 fuel: 2 assembly batches × 2h + up to 1h jacket prep + 4h install = 9h after stocking; all 24 levels total **179h**, ~35.8 policy days | Total 1,697 refined units. This is a serial just-in-time material/installation scenario, not a promise of 35.8 days in game. |
| Batching fixtures, four ranks | 2 shards, 100 Cogs, 2 fragments and 2 Kilnsteel; with stocked inputs purchase is instant | Last purchase needs 16 shards, 6,400 Cogs, 16 fragments, 16 Kilnsteel, 8 Crownmetal; also instant after stocking | At assumed 4 shards/h and 2 fragments/45m shared-gallery work: first ≥45m; last purchase ≥6h gallery time in parallel with ≥4h shard time. Whole track needs 30 shards/30 fragments: ≥11.25h gallery, ≥7.5h shards (~2.25 policy days), excluding Cogs/Forge. Means, not guarantees. |
| Tank rivets, four ranks | 1 shard, 2 veins, 1 Kilnsteel; instant after stocking | Last purchase 27 shards, 16 veins, 8 Kilnsteel; instant after stocking | At 4 shards/h and 10 eligible veins/h: first ≥15m, last purchase ≥6.75h. Whole track costs 40 shards/30 veins: ≥10h (~2 policy days), excluding Forge. Rates not measured. |
| Material bins, four ranks | 1 shard, 50 Cogs, 4 each early bars; instant after stocking | Last purchase 27 shards, 1,350 Cogs, 32 each early bars; instant after stocking | Same 4 shards/h model: ≥15m first, ≥6.75h last purchase. Whole track 40 shards: ≥10h (~2 policy days), plus real mining/Forge time. |
| Recurring services | Inputs plus the listed 1–2h job duration; no upgrade track | No last purchase; permanent caps still bound effects | They consume stock and repeat, rather than adding another finite collection. |

Reproduce the serial clock arithmetic independently (not a game simulation):

```python
from math import ceil
prices = [ceil(2 * 1.25**i) for i in range(24)]
work = 0
for level, cost in enumerate(prices, 1):
    batch = 1 if level == 1 else 4 if level <= 6 else 16 if level <= 12 else 64 if level <= 18 else 256
    runs = ceil(cost / 4)  # binder and jacket runs
    prep = max(ceil(cost / 64) * 2.5 / 60,
               ceil(runs / 64) * 10 / 60, ceil(runs / 64) * 0.5)
    work += prep + ceil(cost / batch) * 2 + (8 if level == 1 else 4)
print(sum(prices), prices[-1], work)  # 1697, 339, 179.0
```

The installation-only floor is 8h + 23 × 4h = 100 simulation hours, about
20 base-policy days, even with all materials supplied. At maximum away credit
and one active hour/day it is about 11.1 days; weeks-long duration under that
faster policy is **not established**. Measure pipelined policies before claiming
the “unfinished after weeks” target across builds; adjust approved durations or
sinks if necessary, rather than hiding this limitation.

The first refined purchase targets day 2 or later **under these policies**, not
an enforced device-date lock. Max offline credit gives roughly nine effective
hours/day including one active hour: even fully stocked/full-batch first fuel
(2h) plus its 8h install exceeds that one-day budget. More active players can
finish sooner; whether a hard minimum calendar day is wanted is an open question.

Two-day material budget: under the base twice-daily away cap, two days provide
about eight passive simulation hours. For the last level (339 fuel), at full
batching, upstream demand is 339 basic fuel, 85 binder runs (170 Lampmoss), 85
jacket runs (170 Mossiron + 85 Cinderite bars), plus the upgrade's explicit bars/
alloys. Four plots at +50% growth produce 60 Lampmoss/hour: 170 take ~2.84h;
upstream work ≤1h and assembly 4h, ~7.84h before installation, **provided raw
stocks and fixtures are available**. The raw baseline ore requirement before
upgrade supplements is about 35,195 (27,120 kiln + 5,100 planting + 1,700 binder
Cinderite + 850 Mossiron + 425 Cinderite for jackets). Covering it in eight hours
requires ≥1.23 ore/s across the needed tiers. This is a minimum rate requirement,
not a measured late-game supply rate. Repeated explicit early-tier farming and
manual Forge check-ins can shorten waits; new chains never block progression.

**Unverified target risk:** the three capacity tracks together cost 110 shards,
so at the assumed 4/h they need 27.5h of acquisition (~5.5 policy days), before
competing purchases. Do not add that whole time blindly to the fuel model: it
can run in parallel, and capacity is bought gradually; equally, do not ignore it
when claiming completion. Material supply rates, output saturation and alternatives
must be measured. Current 1-plot/no-autoharvest behavior cannot achieve the modeled
long-play throughput. Stage 4 alone therefore cannot claim these full target
numbers: the model assumes the later Stage 6 planning support. The feature must
stay optional and unclaimed as balanced until those checks pass.

## Planning and 12-hour absence

Keep one pinned goal in existing Supplies/Automatons/Provisions context, no new
bottom bar. A collapsed row shows next action; expansion shows the full ≤4-step
chain. Each ingredient shows name, exact have/need, reserved amount, missing text
and the existing producing screen. A tap navigates there through normal screen
routing; it never smelts, spends, buys or unlocks as a side effect. Specific
materials link to an already reached farmable floor via the mine controls.

ETAs use current actual input/plot/job rates and capacity only. For probabilistic
finds show odds, pity events remaining and sources, not an invented time. A blocked
Forge step says “Start a batch at Forge”; there is no automatic ore-to-bar action.
Capacity, locked producer, unavailable output and missing material have distinct
plain-language explanations. Render only rows with their existing gate open and
at least a usable source/meaningful next action; keep existing screens in place.

Stage 6 queue proposal: prepaid batch queues with repeat budgets, not an unlimited
free-running order. Initially one new batch; purchased fixture ranks add `[2,4,8,16]`
paid batch places. Crop plans reserve ore for `[1,4,16,32,64]` plantings per plot
across the base and four purchased capacities. They automatically harvest and
replant within that budget, stop if full/unpayable, and expose Cancel. At +50%
lamps, sixty-four Lampmoss plantings cover 256 simulation minutes, enough for the
maximum four-hour credited simulation window. They do not add simultaneous plots.
The plans appear only with the later chain-capacity purchases; the first hours'
plant/harvest controls and unlocks remain as they are.

Only credited simulation time advances; after a twelve-hour absence the player
gets the existing 2–4 effective hours, with meaningful queued progress and stocks
waiting. Full stores pause production. Farm combat tonics still rest away, and
Bastion still pauses. Existing manual Forge batches can finish while away, but
no subsequent smelt starts itself. At least mining, a different crop/source,
Bastion while active, or independent jobs remain useful during each wait.

## Shared contracts and one composition point

New root `simulation/world.gd` (name provisional) is the sole constructor/binder.
It initially sits behind the existing Session facade; Session ceases to own rules
as owners migrate. `Game.act` remains the only player-mutation entry. Contracts
are small ports, introduced only alongside a real current tie:

1. **Resources:** `catalog()`, `quote(requirements)`, `commit(plan)` and `refund(receipt)`.
   Explicit resource IDs resolve to owner adapters, including exact ore/bar/alloy,
   wallet, Cogs, crop and crafted stock IDs. Quote returns immutable have/need/
   reason/revision data. Multi-owner check/take/give is synchronous and atomic;
   validate all quantities, caps and revisions before any mutation. No component
   can fetch another owner's state. Missing/locked provider disables its tie.
2. **Effects/capacities:** named phased values (`mining.damage`, `ore.percent`,
   `crew.damage`, `work.speed`, `keg.capacity`, queue/store capacities). Owners
   supply contributions; the composition's fixed phase registry applies caps and
   integer rounding at exactly today's points. Capacity is a read-only capability
   of that registry/provider, not a mutable reference to the other component.
3. **Events:** immutable typed facts with stable sequence and declared listener
   order. Preserve Goals-before-finds and content-listener order initially. No
   recursive direct component calls; newly emitted events enter a bounded phase
   queue. Duplicate command/claim settlement is refused before rewards.
4. **Progress/activity facts:** primitives such as best reached floor, guardian
   openings, Reforge epoch, companion count/levels, fight/combat state. Required
   by current gates and clocks. No service locator returning live components.

Composition adapts ports; recipes merely name resource IDs and table conditions.
Resources never import the recipe engine. Events/facts are not an untyped callback
backdoor for passing Session. Stand-ins implement only these public ports.

### Atomic payment and retention

Stage 2 preserves current behavior exactly. Stage 3 adds transaction machinery
without exposing new recipes/actions yet. New receipts record resolved IDs,
amounts, action/queue identity, payment epoch, per-input retention policy and
settlement state. They never recompute a refund from today's prices or depth.
Legacy Farm/Research queues retain their **existing** refund rules through their
legacy adapters; old jobs have no cancel to preserve. Do not silently “fix” them
as part of extraction. Later new-recipe cancellation can use the new receipt path.

New crafted stocks, capacity ranks, fuel levels, paid queues and installations
are kept. On cancellation after Reforge, kept inputs (fuel/crops/crafted stocks/
Cogs etc.) may return once; reset inputs (ore/bars/Gold) paid in an earlier epoch
never return. A pre-reset input is not relabelled as a retained intermediate by
cancelling a chain. Installation consumes its receipt only on successful completion.
Refused/capacity-blocked refunds change nothing and keep the paid receipt; show
why room is needed. No partial refund, silent overflow/drop, or duplicate credit.
Use subtraction-first checks and integer bounds for very large amounts; aggregate
repeated resource IDs before checking. Observers receive events only after commit.

Existing reward/refund saturation policies are also part of behavior. An explicit
`legacy_saturating_grant` adapter preserves current clamp/drop/claim semantics
for old operations; the new atomic path must not silently make old overflowing
collections refuse or pay later. Preserve old zero-refund/epoch behavior too.
Only approved new recipes use strict reserved outputs and all-or-nothing grants.

No saved key is renamed during extraction. Each owner serializes a patch into
its existing fields; the aggregate codec rejects overlapping ownership and
preserves unknown extension data where required. New fields in later stages are
optional/tolerant inside existing owner blocks. **No save/format/content bump is
authorized.** If forward losslessness cannot be achieved within that constraint,
stop before implementing the affected stage. Old-reader preservation of newly
added optional stocks is a separate compatibility question below.

## Component inventory and public surface

Every row additionally has `view`, `actions`, `unlock`, `step(phase,ticks,mode)`,
`serialize`, tolerant `restore`, `reforge_policy/apply`, content ownership and a
standalone test with missing-provider stand-ins. A pure/derived component can
serialize no bytes, but still owns its projection and policy. UI gets detached
views and sends commands through Game.act. Tests may use owner fixtures; production
consumers never reach through a component to its private state.

| Component | Own state / existing save location | Specific public operations |
|---|---|---|
| Mining | floor/nodes/ores/repeat, mining levels/damage, auto-pick fields | Strike and work-intent application; navigate; upgrade quotes; ore provider |
| Forge | stock/batch/remaining | Start smelt at Forge; make alloy; batch advance; stock provider |
| Automatons | automata, routes/RNG, Cogs; later new fuel/tuning block | Buy/equip/upgrade; emit work intents; Cogs/tank providers |
| Guardians | guardians | Challenge; fight phase; gate/defeat facts |
| Bastion | defense, marks, saved run/runtime, Charge | Start/pause/resume/retire/upgrade; combat; reward events |
| Tactics | tactics | Loadout/presets/raid actions; wave rewards; immutable kit |
| Level | xp (still top-level) | XP credit; pure capped level/cost queries |
| Research | research | Start/cancel; ordered queue tick; effects |
| Market | market | Sell/buy/fill; Gold provider; effects |
| Chests/sigils | chests | Rock progress; open; skill entitlement and sigil effects |
| Geodes | geodes | Rock event; opening result; odds/pity |
| Lode | lodes | Discover; quote/buy; Lode provider/effects |
| Blast kegs | kegs | Throw intent; refill; capacity and stored-count provider |
| Veins | veins | Survey/carve; rock event; fourteen providers/effects |
| Wallet | ventures.wallet | Existing five typed balances; atomic resource adapter |
| Finds | ventures owned/equipped/tries/dry/growth/history | Event/growth; equip/raise; effects, odds and companion facts |
| Jobs | ventures.jobs | Start/collect/trade/repeat; pool/queue stepping; later jacket provider |
| Ranks | ventures.ranks | Quote/raise; declared effect/capacity contributions |
| Farm | ventures.farm | Plant/harvest/replant/craft/cancel/use; crop/provision providers; clocks |
| Goals | ventures.goals | Trial/claim actions; event/metric facts; mastery effects |
| Skills | tree | Buy; derived points; skill effects |
| Statistics/completion | stats; completion derived | Event counters; detached progress/record views |
| Guide/navigation | guided_start, pins, access, fresh | Existing guide/pin actions; disclosure and screen projections |
| Prestige/Heirlooms/Bench | temper, reforges, heirlooms, great_heirlooms, seed, bench | Preview/purchase; coordinated reset; migrate last with permission |
| Persistence IO / codec | envelope clocks/revision, preferences apart | Backup/recovery/checksum/time-away budget; dispatch owner serializers |

No wallet is newly invented: separate ownership of the five existing balances
removes Jobs' reach into Finds without moving `ventures.wallet`. Likewise a
component split does not imply a new Control, menu tile or screen.

### Allowed dependencies to enforce during Stage 2

- `core/`: numeric/RNG primitives only; no contracts/components/UI/content.
- Shared contracts: `core/` and immutable contract value schemas only.
- Each component: `core/`, shared contracts, its own implementation and own
  content; may read shared stable material/resource identifiers, never sibling
  rule/state scripts. Content is declarative and imports no component.
- Composition: contracts plus every component constructor and wiring tables.
  This is the **only** component aggregator. No component imports composition,
  Session, Game, Save or UI. Persistence IO never becomes a gameplay service.
- Game: composition public command/step/view entry points and contracts.
- UI/art: public detached views/projections, Game.act routing and shared drawing
  helpers/content IDs. They cannot mutate owner state or import private rules.
- Aggregate persistence: owner serializer interfaces through composition, existing
  envelope/backup IO and value schemas; does not inspect internal fields.
- Tests/tools may import owners for fixtures/audits; production allowlists cannot
  use that exception. Existing legacy code is explicitly named in a shrinking
  migration allowlist, not exempted wholesale by folder forever.

Architecture suite: scan production imports including literal `load`, `preload`
and `extends`, validate the explicit allowlist and reject cycles. Also reject
Session/component-state parameters, sibling-field access and non-allowlisted
script paths in component files; fail unknown dynamic component loads. Run each
component against public-port-only stand-ins to expose hidden field dependence.
This is stronger than the Stage 0 regex evidence tool; static checks still need
review for aliases/reflection. Final Stage 2 acceptance has no sibling-state
exceptions inside components; only the composition adapters remain allowed.

## Migration order and proof per commit (Stage 2, not begun)

First update this branch from main without rewriting local commits. Verify the
separate pay-anchor change; it is absent now. Re-check this proposal against any
new commits. Keep Reforge and floor-limit code until last and ask explicitly
before moving it. No saved key, number, screen ID, action result or rounding change.

| Move, one component per commit | Main risk to prove |
|---|---|
| Statistics, then Chests, Geodes, Lode, Kegs, Veins | Event ordering, duplicate rewards, pity/RNG continuity |
| Wallet, Finds, Ranks, Goals individually | Saved nesting, derived points/bonuses, growth before/after find order |
| Jobs, then Farm | Wake/resume/pool order, haste exclusions, serial bench, crop/refund epochs |
| Market, Research | Atomic spending, saturation and exact legacy cancellation |
| Level, Skills, Guide/navigation | XP/entitlement reconstruction and unchanged action-vs-UI gates |
| Automatons, Mining, Forge individually | Random walking continuity, hits/ore/fractions, floor timing, batch saturation |
| Guardians, Bastion, Tactics individually | Damage phases, defeat/milestone order, run recovery, combat provision clocks |
| Aggregate persistence IO/codec | Restore order, unknown data, checksums/backups, no field loss |
| Prestige/Heirlooms/Bench and floor-limit coupling LAST, only after permission | Pay accounting, preview revision, retention and reset atomicity |

Minimal contracts/composition adapters land with the first actual component,
not as an unused framework. Each commit must pass import, all suites and startup
on Godot 4.4.1, add the standalone owner test and architecture coverage, prove a
pre-change save round-trip, and compare same-seed pacing with identical canonical
output. Generate fixtures from an archived baseline in scratch directories, never
from a player save or another worktree. Keep legacy adapters only at composition;
move UI reads to owner projections as each owner moves. Stage 2 ends with a full
behavior-equivalence report and another owner stop, before Stage 3 features.

Exact phase order from Stage 0 remains binding, including Game.step vs offline
Session advance, haste's repeated subphases, no offline Bastion combat and no
offline auto-Reforge. New atomic receipts/multi-input features are **not** mixed
into those behavior-preserving commits.

## Required later measurements (not performed)

Extend existing pacing policies after features exist, not during this doc stage:
first compare the first Reforge seed-for-seed with chains disabled/unavailable;
then run at least 28 policy days, check-ins twice/day and every three hours.
Policy farms explicit missing tiers, starts manual Forge batches, maintains one
crop plan, fills bounded queues and buys capacity before a goal exceeds it.
Log unlock time, each stage's input wait/work/collection wait, first/last upgrade,
stock saturation, longest period with **no** useful affordable action, and reasons
for idle queues. Count only credited absence under the existing cap. Report all
currency rates and compare alternative use of shared materials; do not convert
unlike ores into one imaginary value without labeling the approximation.

Release gates: first fuel upgrade day 2+ under stated regular policies; tracked
chains still unfinished after weeks; no slower/more crowded first Reforge;
no single unavoidable >two-day passive material wall without measured active
acceleration. Required progression remains independent. A policy cannot tell us
whether choices are fun, UI is legible on a physical phone, or long waits feel
fair. Phone acceptance later uses 1206×2622 with 48px logical targets and the
existing theme/design primitives. Stage 1 changes no UI, so no screenshot claim.

## Stage 1 validation actually run

This stage changes documentation only. Official Godot 4.4.1 (`49a5bc7b6`) passed
import, all 55 current workflow suites and startup smoke again: **57/57 checks**,
with temporary HOME and all XDG directories. The exact results are in
[evidence](evidence/components-stage1-checks-2026-12-01.json). Arithmetic above was
executed independently in Python and checked during read-only design review.
`git diff --check` passed before the commit. No new gameplay, real-save access,
phone capture, human playtest or multi-day game simulation was performed. No
push, PR, merge, history rewrite or Stage 2 work was performed.

## Decisions requested before implementation

1. Approve these three stocks, recipes and the optional +24% crew track, or revise
   its benefit? Recommend this narrow first chain before adding other stocks.
2. Approve the first 8h/subsequent 4h installation clocks? They are the main reason
   this model spans weeks. The alternative needs stronger measured resource/
   throughput design; no installation timer is implemented here.
3. Approve bounded **batching** (including the existing kiln) and budgeted auto
   harvest/replant for new crop plans? They preserve unit costs and Forge-only
   smelting; without them this draft fails its absence/material-wall targets.
4. Confirm Forge-only means **no new bypass**, preserving crate/foundry/survey,
   Slag filling and existing rewards. Recommend yes; replacing them is outside
   the behavior-preserving extraction.
5. Should “day 2” be a policy target or an absolute calendar minimum? Recommend a
   policy target using simulation time; no wall-clock lock or cap change.
6. For new optional save fields, is forward compatibility sufficient, or must an
   older build also preserve new stocks when it saves? Existing readers drop
   unknown fields. The latter may require an explicitly approved compatibility
   mechanism/bump; Stage 2 itself must keep identical saved data.
7. Approve the component layout/migration order and new service effects? Draft
   prices/rates and shared-stock acquisition need measurement before implementation. Reforge/floor-limit migration needs separate permission
   later even after the pay-anchor prerequisite lands.

**Stop here.** Stage 0 and this document-only Stage 1 are local commits. No Stage 2
refactor, new gameplay, push, pull request or merge is authorized by this work.
