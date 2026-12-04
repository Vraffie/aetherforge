# Component extraction reports — 2026-12-02

One section per Stage 2 component extraction, merged from the former separate
`COMPONENT-<NAME>-2026-12-02.md` files. The audit, chain design, Stage 2 and Stage 3
reports stay separate. Evidence JSON files are in [evidence/](evidence/).

## Shared results

Every extraction below kept seed-77 two-cycle level-30 handoff pacing byte-identical
(15.2 and 7.0 simulated minutes), so those lines are not repeated per section.

## Contents

- [Automatons extraction](#automatons-extraction)
- [Bastion extraction](#bastion-extraction)
- [Bench extraction](#bench-extraction)
- [Chests and sigils extraction](#chests-and-sigils-extraction)
- [Clock extraction](#clock-extraction)
- [Completion extraction](#completion-extraction)
- [Farm extraction](#farm-extraction)
- [Finds extraction](#finds-extraction)
- [Forge extraction](#forge-extraction)
- [Geodes extraction](#geodes-extraction)
- [Goals extraction](#goals-extraction)
- [Guardians extraction](#guardians-extraction)
- [Guide extraction](#guide-extraction)
- [Jobs extraction](#jobs-extraction)
- [Kegs extraction](#kegs-extraction)
- [Level extraction](#level-extraction)
- [Lode extraction](#lode-extraction)
- [Market extraction](#market-extraction)
- [Mining extraction](#mining-extraction)
- [Navigation extraction](#navigation-extraction)
- [Persistence extraction](#persistence-extraction)
- [Preferences extraction](#preferences-extraction)
- [Prestige extraction](#prestige-extraction)
- [Permanent venture ranks extraction](#permanent-venture-ranks-extraction)
- [Research extraction](#research-extraction)
- [Skills extraction](#skills-extraction)
- [Statistics extraction](#statistics-extraction)
- [Tactics extraction](#tactics-extraction)
- [Veins extraction](#veins-extraction)
- [Venture Wallet extraction](#venture-wallet-extraction)

## Automatons extraction

Stage 2 component nineteen, baseline `00916eb`. Automatons privately owns Cog stock
and fraction, crew count/upgrades, owned/worn shells, global display clock, saved
route/RNG state and transient targets/swings. World alone constructs it. Own content
holds unchanged metadata, static geometry, shell descriptions and base Cog math;
the old Swarm path is a stateless compatibility facade. Allowed owner imports are
own content, existing Automata balance, core RNG and core Saved. No Session or
Mining implementation dependency.

The public interface exposes numeric/copied queries, original purchases/shell
wearing, floor preparation/route work, saturated Cog credit, display-clock and hit
recording, encode/restore and unlock/retention queries. The screen unlock predicate
moves unchanged, with primitive pickaxe damage/Reforge facts. Session keeps its
ordered per-unit strike loop: clock reads the current interval at the same point,
each unit receives a fresh interval after earlier units' effects, travel decrements
one tick and wind-up adds effort. Dead targets are replaced from interpolated
position, target RNG survives floor resets, and empty hit arrays still count a
swing. Cog statistics record the same actual saturated delta at existing sites.
Missing/unprepared work inputs and missing hit slots are refused before mutation,
so stand-ins cannot crash the owner. No movement, prices, damage, reach, reward,
unlock, screen or time-away change.

The original mandatory `automata` section and optional work map retain key names,
types and restore order. Mandatory validation completes before assignment. Invalid
optional work never discards ownership. Above-current-cap count/upgrades remain
owned; the old route count cap remains independent of grandfathered ownership.
String Cog counters, whole-number fields, shell uniqueness, worn count and timer
retuning follow the copied codec validation. Missing section still uses the old
dispatcher behavior. Reforge's sole edit reads public upgrade getters for loss
text; existing reset_levels calls, reset setting, pay and floor-limit rules remain.

UI/telemetry and live contracts use numeric/copied projections. Save/route views
are detached. Fixtures use encode/restore; staged setup normalizes worn-list length
and owned-shell closure. The old orphan target fixture now supplies a valid crew
before recording transient hits. A price-only fixture recruits its free unit before
setting upgrades. A redundant worn append is removed. Malformed saved dictionaries
remain raw corruption inputs. No production debug setters are introduced.
Architecture guards cover nineteen owners/support modules, recognized raw/alias/
reflection/legacy bypasses and production cycles. The resource audit follows the
moved purchase-rule anchor.

Seven actual pre-change traces cover walking, missing ownership, invalid optional
work, grandfathered ownership, old timers, invalid shells and saturated Cogs. All
93 historical whole-save traces match through purchases, production, reload,
Reforge and away. Standalone tests cover deterministic movement continuation,
separate clocks, reset RNG retention, copy isolation, shell purchases, saturating
credit, mandatory validation before mutation and grandfathered upgrade resets.

Early focused runs caught stale constructor/getter fixtures and UI aliases; these
were corrected and the focused rerun passed. The first full resource audit caught
a stale moved-rule anchor; corrected before the final full rerun.
Seed-77 handoff pacing to level 30 is byte-identical: 15.2 and 7.0 minutes.
All 79 required checks (import, 77 suites, startup) passed on official Godot 4.4.1.
Independent actual-code review approved; reviewer ran no suites.
[Exact final checks and hashes](evidence/automata-component-checks-2026-12-02.json).
All runs use temporary HOME/XDG and synthetic saves. Fresh/progressed Automatons
phone 1206×2622 (390 logical width) and desktop captures remain outside the repo;
fresh below-gate views are fixture-rendered without changing normal navigation.
No physical-device test, human pacing study or multi-day simulation. Software
OpenGL reports its existing V-Sync warning. No push, PR or merge. Next: Mining,
then Forge and Guardians. Stage 2 remains incomplete; prestige/floor-limit
ownership moves last, with owner permission. New chains/features remain deferred.

## Bastion extraction

Stage 2 component twenty-one, baseline `2128645`. Bastion exposes one public owner
while mutable combat/permanent state and run validation stay in private package
helpers. World alone constructs the owner. Own content holds the unchanged tables,
static math and schema constants. Domain Prototype and RunCodec paths become
stateless metadata/dispatch facades. The private Model's combat methods are
unchanged; moved math/tables and validator code were independently compared.

Public numeric/copied state queries and original actions replace production fields.
Explicit Marks debit/credit, raid run/summary credit, effect/loadout configuration,
pending-bar collection and bar-funded power actions replace outside writes.
Session preserves world/combat/provision clocks, wave events and statistics order;
Tactics still runs at the same point through public methods. The owner imports no
Session or sibling implementation. Its only external balance import is the existing
Mine power cost/cap; the public power action uses the existing stock payment port.
No new currency spending rule, payout, multiplier, cap, curve or price is added.

Wallet, permanent defense and runtime save sections keep their keys, types and
restore points. Existing run schema/rule identifiers, canonical counters, pause on
restore, damage/unsupported recovery and partial readable-count retention remain
unchanged. Old/grandfathered workshop and record acceptance is preserved. Reforge's
sole edit reads a detached first-wave record for its existing gate. It never resets
Bastion. Milestone bar payouts remain unchanged for the separate queued bridge task.
No mine floor-limit or prestige rules move.

Existing unit suites include hand-placed combat edge scenarios that the production
save validator should reject. They now use a test-only fixture/phase harness inside
the Bastion package. It returns no private model or live mutable collection; root
tests use its fixture API through tests/component_fixture. Architecture checks reject
production harness imports and sibling imports of private Model/RunCodec. Public
standalone tests exercise real owner methods, copied queries, resource payments,
wallet validation, deterministic resumed combat and retirement without the harness.
The old shot-input alias assertion now reads the copied public enemy view. Mutating
an enemy copy no longer silently edits the simulation; fixtures use the harness.

Eight actual pre-change traces cover active/paused/finished/missing/unsupported/
damaged runtime and grandfathered/invalid permanent defense. All 109 historical
whole-save traces match through combat, reload, Reforge and away. Initial import
checks caught mechanical annotation/constant/pacing setup migrations. Focused runs
caught remaining loop aliases and a detached pop fixture. Those were corrected.
The first pacing run caught a reflective status read; it now uses the public query,
with final checks rerun. Pacing scenario setup uses public wallet/defense restoration.
All 81 final required checks (import, 79 suites, startup) passed on official Godot 4.4.1.
Independent actual-code review approved; reviewer ran no suites.
[Exact final checks and hashes](evidence/bastion-component-checks-2026-12-02.json).

All runs use temporary HOME/XDG and synthetic saves. Fresh/progressed Bastion phone
1206×2622 (390 logical width) and desktop captures remain outside the repository.
No physical-device test, human pacing study or multi-day simulation. Software
OpenGL reports its existing V-Sync warning. No push, PR or merge. Next: Tactics,
then aggregate persistence. Mining and Guardians stay pending because their ceiling
and floor-limit authority overlap the reserved final checkpoint. Stage 2 remains
incomplete; prestige/floor-limit ownership requires owner permission. No new chains.

## Bench extraction

Stage 2 owner twenty-five, baseline `4b6e7b0`. Bench owns levels and automatic-
Reforge settings/time anchor independently of remaining Prestige. World alone
constructs it. Own content holds original metadata/static helpers; legacy Bench
is a metadata facade. Public copied/scalar projections replace production fields.

The existing CurrencyPort provides Temper; World temporarily binds legacy
Prestige state until that owner moves. Purchases keep price/held/gate preflight,
debit before increment and the original omission of an immediate bonus refresh.
Missing gate/currency providers safely refuse. Reforge calls record_reforge only
at the old since assignment. All pricing, gates, effects and automatic timing stay
unchanged. Auto target remains player level; legacy floor payload is preserved.

Own encode/restore keeps keys/types, grandfathered levels, merge behavior, floor
fallback before explicit optional level, next-longer wait and permissive since
text. Root synthetic setups use package-only fixture helpers; production harness
imports and recognized raw/aliased access fail architecture checks. Calibration
uses public restore into a fresh owner. Standalone tests exercise refused payment,
closed gates, migration, timing, copied views, round trip and Reforge retention.

Six actual pre-change fixtures bring historical compatibility to 139 traces, all
matching through purchases/settings, reload, Reforge and away. Initial checks
caught mechanical factory/inferred-type migrations; corrected before final checks.
The full balance suite also caught a Session.Upgrades metadata alias removed in
the preceding Mining cleanup after that suite had run. This commit restores the
compatibility alias and reruns the affected full group. This narrow correction
is included alongside Bench; no Mining rule or number changes.
Independent actual-code review approved; reviewer ran no suites. All 85 required
checks (import, 83 suites, startup) passed on official Godot 4.4.1. Seed-77 level-30
handoff pacing is byte-identical: 15.2 and 7.0 simulated minutes.
[Exact final checks and hashes](evidence/bench-component-checks-2026-12-02.json).

Fresh/progressed Bench within the existing Reforge screen was inspected at phone
1206×2622 (390 logical width) and desktop. Captures are outside the repository;
fresh view uses fixture navigation below the normal screen gate. All runs use
temporary HOME/XDG and synthetic saves. No real saves, physical-device test, human
pacing or multi-day run. Software OpenGL emits its existing V-Sync warning.
No push, PR or merge. Stage 2 is incomplete. Next: Temper/Heirlooms/Reforge,
then aggregate persistence/clock/away ownership. No Stage 3 features started.

## Chests and sigils extraction

Stage 2 component two, after Statistics `d42da16`. `components/chests/component.gd`
owns rock/cache/coffer counters, deterministic reward sequence, sigil ranks,
progress calculations and original save validation. `content/chests.gd` contains
its original structural limits. Only World constructs it in production. It imports
only own content, drops balance and core/Saved; no Session or sibling objects.

Public interface: record_rock; count/view; ready/earned/progress/rank queries;
open_cache/open_coffer; encode/restore; unlock/actions; no-op online/away step;
retention declaration. Reward arrays and views are detached. The existing Session
adapter grants returned supplies at the original action point, updates bonuses
and informs remaining legacy owners. Opening still goes through Game.act. This
move adds no resource transfer implementation or new reward source. Chests remain
available independently; without rock notifications no rewards accrue.

The original `chests` section still stores rocks/caches as canonical integer
strings and coffers as a number. Restore validates atomically, with precisely the
old rejection rules. Absent sections keep zero defaults; malformed present
sections still reject the aggregate save. Counts above today's price/cap remain
owned. All stocks, counters and sigils remain kept by Reforge. No version or
format changes. The prior codec is the truth where present-section corruption
rejects loading; extraction does not replace this with permissive data loss.

All production raw counter access is replaced by public count queries; callers
remain Session, Guide, Skills, Goals, Unlocks, Save and existing UI pending their
own moves. Production constructor access and imports are architecture-enforced.
Tools/tests may import owners and prepare fixtures through saved sections.

Verification: official Godot 4.4.1 (49a5bc7b6), import + all 60 workflow suites +
startup = 62/62 passing. New standalone tests cover independent/missing-neighbor
steps, original reward sequence, sigils, detached data, atomic rejection, maximum
rock saturation, grandfathered counts, restore and retention. Three synthetic
pre-change saves (pending rewards, grandfathered counts, absent section) match
whole-save hashes through open-one, open-all, Reforge and time away. Existing
Statistics baseline traces still match. Seed-77 two-cycle level-30 handoff pacing
is byte-identical (15.2 and 7.0 minutes). Independent read-only code review found
no blockers; reviewer did not run tests. [Checks and hashes](evidence/chests-component-checks-2026-12-02.json).

All engine runs used temporary HOME/XDG directories; no real player saves.
Existing layout/action suites passed with fixture setup through owner restore.
Finds and Statistics were captured and visually inspected at 1206×2622 with the
390-wide logical canvas, using software OpenGL. Captures remain outside the repo
for the report. No physical-device touch/safe-area test, human pacing playtest or
multi-day run. A software-driver V-Sync warning occurred during capture, with no
script error. No push, PR or merge. Next approved owner is Geodes; new chains
remain deferred and final prestige/floor-limit migration still needs permission.

## Clock extraction

Stage 2 owner twenty-seven, baseline `2446ab0`. Clock privately owns total and
credited away ticks. Public queries/actions, own tolerant serializer and package
fixture replace Session fields. Saved counter strings, envelope validation and
restore order are unchanged; no limit or extra Statistics settlement is added.
Wall time, revision and launch cursor remain persistence responsibilities.

Missing Clock disables dependent mutation before queue, timer or cursor changes.
Independent actual-code review caught missing read guards in Goals events and the
Bench-due projection; both were corrected and regression tested, then approved.
Reviewer ran no suites. All normal phase order and arithmetic remain identical.
Partial catch-up advances total ticks; completion credits away once. Reforge keeps
both counters. No new save fields, features, rates or time-away limits.

Eight actual pre-change cases cover bare/wrapped/legacy saves, large counters,
partial origin, malformed counters, bad checksum and unsupported envelope. All 157
historical traces match. The partial catch-up reload is a synthetic codec snapshot;
the product still refuses saving during active catch-up. Standalone tests cover
chunked counters, tolerant/atomic restore, detached views, large values, absence,
Reforge retention and actual-composition missing-provider/away completion cases.

All 87 required checks (import, 85 suites, startup) passed on official Godot 4.4.1.
[Exact checks and hashes](evidence/clock-component-checks-2026-12-02.json).
Fresh/progressed Statistics and Bench captures were inspected at phone 1206×2622
(390 logical width) and desktop; images stay outside the repository. Fresh views
use fixture navigation below normal gates. Temporary HOME/XDG and synthetic saves
only. Existing software OpenGL V-Sync warning remains. Physical devices, human
pacing and multi-day behavior were not verified. No push, PR or merge.

Stage 2 is incomplete. Remaining boundaries are device preferences, aggregate
persistence, Completion projection and shared composition/effects dispatch. The
independent inventory audit identifies Ventures totals as composition rather than
another stock owner; dormant test-only prototypes need documented exclusion.
Stage 3 and queued bridge features have not started.

## Completion extraction

Stage 2 owner twenty-nine, baseline `d4d9fd0`. Completion calculates the original
17 areas from World-supplied detached primitive facts. Own immutable metadata and
formatting replace legacy-domain dependencies. Legacy Completion forwards through
a Session adapter, avoiding a World/Goals import cycle. No persistent stock/cache,
save section, time step or Reforge mutation is needed for this derived projection.

Area order, reachable Workshop tops, finite collectible exclusions, all caps and
equal-area integer tenths aggregation stay identical. Absent providers contribute
zero/empty facts. Standalone tests cover missing providers, copied facts/results,
rounding, clamping and stateless restoration. Six actual pre-change traces (four
accepted, two refused) preserve areas, checklist, percentage and save immutability
through ticks, Reforge and reload. All 163 historical game traces and nine device
file traces match. Independent actual-code review approved; reviewer ran no suites.
The architecture scanner initially mistook a primitive dictionary named goals for
a reflective provider access; the local variable was renamed and checks rerun.

All 89 required checks (import, 87 suites, startup) passed on official Godot 4.4.1.
One grouped process ended with code 143 after five completed checks; the unfinished
Ventures suite was rerun separately. No interrupted suite is reported as passed.
[Exact final checks and hashes](evidence/completion-component-checks-2026-12-02.json).
Fresh/progressed Statistics/Records captures inspected at phone 1206×2622 (390
logical width) and desktop; captures stay outside the repository. Capture setup
explicitly refreshes after synthetic state edits so both views show the same facts.
Fresh views use fixture navigation below normal gates. Existing software OpenGL
V-Sync warning remains. Temporary HOME/XDG and synthetic saves only; no real saves,
physical-device tests, human pacing study or multi-day run. No gameplay, saved
schema, UI styling, feature, screen or gate changes. No push, PR or merge.
Stage 2 still requires aggregate persistence and final shared composition audit.

## Farm extraction

Stage 2 component twelve, baseline `3fb310c`. Farm now privately owns plots,
crop/provision stocks, its serial paid bench, active meal/tonic slots, away-meal
preference, permanent pie ore, seeded draw counters, gleaming-floor selection and
fractional step carry. Transient away mode and derived effects remain unsaved.
All ten existing `ventures.farm` fields, types and tolerant merge/append/replacement
restore semantics are unchanged, including above-cap earned stocks and pie bonuses.
No save version, cost, duration, cap, effect, recipe, screen or action ID changes.

`contracts/farm_context.gd` exposes live primitive access/rank/floor/epoch/tier/seed
facts, the existing JobCosts capability, ordered refund capabilities and provision
actions. World constructs Farm and its stateless legacy presentation adapter;
only World imports the constructor. The owner imports no Session or sibling rules.
Pure crop/item lookups and display text live in own content, which uses existing
Jobs content for shared time formatting. Rules never require UI.

Replant retains harvest → plant/payment order; a refused debit restores the exact
private plots/crops snapshot. Craft retains crop debit → material payment → saved
epoch/tier capture. A refused debit restores exact crop state, including any zero
entries; it does not use tolerant save restore as rollback. Cancel preflights
current-epoch material providers before mutation, then returns crops, returns
materials in recipe order to the saved ore tier, and removes the queue entry.
After Reforge, cancellation needs no material provider and returns crops only.
Missing epoch facts refuse cancellation. Accepted refund delivery is synchronous;
general resource transactions, new recipes and receipts remain Stage 3.

Flasks retain preview → held-item decrement → application order. Missing Forge,
Kegs or Jobs ties cannot consume stock, and a refusing application restores the
exact held map. The Forge action advances only its existing running batch, with
the original Statistics update before completion; it cannot start a batch or
create another route to bars. Job flasks use the existing public shorten/rest
operations. Supported payment adapters now reject missing providers safely.

Growth, one bench completion per tick, play/fight/combat clocks, haste exclusions,
away preference and all RNG streams/counters remain unchanged. Expiring each slot
still refreshes Session bonuses immediately before the next slot/clock. Using
food/pies still refreshes combined venture effects. The stateless adapter forwards
these two distinct signals; away-mode changes use the direct channel, while the
away-meal preference itself emits none, as before. Restore emits no signals.
Missing seed facts do not consume a random draw. Reforge keeps the entire section
without resetting timers or adding refunds; prestige/floor-limit code is untouched.

Public projections replace raw reads in Ventures, the shell and existing tests.
Fixture setup creates owners through World/serializers, without production state
setters. Existing zero stock entries are canonicalized as old save restore does;
layout-only fixtures that changed a tonic ID now honor that item's existing saved
duration limit. Normal action data is unchanged. Tests still exercise full queues,
ripe/growing plots, replacement/cancel confirmations, clocks and 48 px targets.
The architecture manifest covers twelve owners, rejects recognized Farm state
bypasses and production dependency cycles, and lists all support imports.
The live resource audit points at the moved use rules.

Six additional pre-change traces cover active effects/queues/flasks, absent and
malformed sections, grandfathered stocks/timers, away meals and differing refund
epochs. All forty-six historical whole-save traces and UI projection hashes match
through actions, production, reload, Reforge/cancel and time away. Standalone tests
cover refused operations/rollback, saved-tier refunds, post-Reforge crop-only
cancel, one completion per tick, immediate per-slot callbacks, both effect paths,
away behavior, seed continuation and missing actual Forge/Kegs/payment providers.
Independent actual-code review found no blockers and ran no suites.
Official Godot 4.4.1 (49a5bc7b6): import, all 70 suites and startup pass (72/72).
One check group was interrupted during its last suite; completed checkpoints
were retained and that remaining suite was rerun successfully.
Exact engine/check results and hashes are in the accompanying
[evidence](evidence/farm-component-checks-2026-12-02.json).

All runs use temporary HOME/XDG, never player saves. Cultivation and Provisions
captures at phone 1206×2622 (390 logical width) and desktop are outside the repo,
with fresh/progressed fixtures. Fresh below-gate views are rendered directly for
review; production navigation/gates remain unchanged. No physical-device test,
human pacing study or multi-day simulation. Software OpenGL reports its existing
V-Sync warning. No new chains, push, PR or merge. Next: Market, then Research.
Stage 2 remains incomplete; final prestige/floor-limit migration needs permission.

## Finds extraction

Stage 2 component eight, baseline `08b0300`. `components/finds/component.gd` owns
owned/equipped items, tries/misses/finds, event counts, acquisition history and
growth. It owns drop/growth/equip/upgrade rules, its item effects, primitive-seed
events, unlock query, read-only clock step, encode/tolerant restore and Reforge
retention. Private fields replace raw access; views, effects and serializers copy
collections. Pure lookup/catalog helpers and existing limits move to own content.
No new resource, price, chance, gate, screen or progression effect is introduced.

World alone constructs/binds the owner. `contracts/currency_port.gd` exposes
held/give/take Callables backed by the existing Wallet. Missing/refusing providers
disable the tie; no unsuccessful grant is announced. A real Wallet's void grant
return remains successful, preserving existing duplicate-at-top shard/log pay.
The component never receives Session, a sibling implementation or live state.

Event order is explicit: legacy Goals.event first; then Finds increments the event
count and walks groups in original table order, growing equipped items before
rolling that group. Each growth/find updates item effects and emits a synchronous
signal immediately. World connects that to the legacy adapter's combined rank/
Farm totals, then to Session.apply_bonuses. Nothing is batched to the event's end.
A duplicate at its top grants a shard and logs it without an effect-change signal,
as before. Legacy Goals writes reward history through public record_note.

The eight saved fields remain flattened under `ventures`; no new save section or
version. Restore preserves the original distinction: owned/equipped/history/
growth merge or append, while tries/found/counts replace from known keys. Dry
counts retain per-key tolerance and clamps; saved levels above current caps remain
owned. Restore emits no signals. Independent Finds fields restore together before
Wallet/Rank/Jobs/Farm; combined totals still refresh before Goals restore. Existing
pre-change traces verify the resulting whole saved state and subsequent actions.

The code is the truth for another legacy detail: contract events count during play
but are not declared find sources, so the old restore filter drops that counter.
This is preserved. Fixture-only replacement composes a fresh owner via World and
replays no-listener notifications to preserve such live counters; it does not add
raw setters or change production loading. The legacy Ventures adapter still owns
remaining unextracted owners, combined effects and structured screen projections;
it is not claimed isolated. Finds rules contain no UI import or Session access.

Architecture enforcement now also lists allowed imports for the extracted owners'
content/contracts and shared chance helper, preventing helpers from concealing a
forbidden implementation import. New contracts require a manifest entry. Source
inspection remains a recognized-pattern guard, not a complete alias/reflection
compiler. Independent actual-code review found no blockers and ran no suites.

Focused standalone, architecture, historical traces, Ventures, actions, screen
bindings, Chests, Skills, Goals, Farm and completion checks pass on official Godot
4.4.1 (49a5bc7b6). Tests prove immediate signal order, growth-before-roll, shard
payment, missing providers, detached data, restore's distinct semantics and
retention. Four new pre-change saves cover growth/pity, missing/malformed fields
and capped duplicates; twenty-eight whole-save traces now match. Seed-77 two-cycle
level-30 handoff pacing is byte-identical (15.2 and 7.0 minutes). Full workflow
passed: import + 66 suites + startup = 68/68.
[Check evidence](evidence/finds-component-checks-2026-12-02.json). Resource-audit anchors follow the moved rules.

Runs used temporary HOME/XDG; no real saves. Existing screen/layout tests were
adapted to public fixture composition. Collections/cards were captured and
visually inspected at 1206×2622 on the 390-wide logical canvas, outside the repo.
No physical-device test, human pacing playtest or multi-day simulation. Software
OpenGL reported a V-Sync warning with no script errors. No push, PR or merge.
Next: Ranks, then Goals. Final prestige/floor-limit migration still needs
permission; Stage 3 and new supply chains remain deferred.

## Forge extraction

Stage 2 component twenty, baseline `4746522`. Forge privately owns finished bars/
alloys, the paid running batch, remaining timer and derived duration/ore cost.
World alone constructs it. The old Refinery path is stateless metadata. Allowed
imports are shared Materials, Progression balance, own content and core Saved.
Own constants move unchanged from Refinery/Session; recipes remain in Materials.
Public methods expose detached stock/batch, numeric timer/configuration queries,
add/check/take-stock, room/start, immediate alloys, advance, effect configuration,
encode/restore and unlock/retention. No Session/Mining implementation dependency.

A narrow OreStock contract supplies an ore snapshot and an atomic debit through
StockPayment. World aggregates/validates the full cost set against current legacy
Mining before any debit. The owner commits batch/timer only after successful pay.
Missing or refusing providers leave both stocks and queue intact. Per-tier batch
amounts retain the original room independently of the saturated returned total.
Alloys remain immediate during a running batch. Session keeps the original alloy
and completion statistics points and exactly ordered integer duration/effect
composition, passing the results through public configuration methods.

Modern save fields remain top-level stock/batch string-counter arrays and numeric
remaining. Mandatory validation completes before assignment: base-duration clamp,
running iff batch nonempty, exact lengths, canonical counters and per-tier pending
room all match old codec. Derived effects do not retime a paid batch. Legacy saves
retain their first-bar mapping, version-3 queued count plus one, strict capacity
check and idle queue requirement. Auto-feeder refund subtracts held and pending
bars at the same point. No save version/key/type or unknown-data behavior changes.

Reforge's only edits read a public stock projection and call the same World-backed
factory through Session. It still resets Forge at the original point. Prestige
pay, floor limits and reset rules do not move. All existing bar-paying job paths
remain unchanged (crate 8, foundry 60, survey 12 with existing team scaling). No new
recipe, reward, automation or ore-to-bar bypass. UI layout/actions remain unchanged.
Fixtures now adjust stock through existing add/take operations; malformed saved
dictionaries remain raw. The resource audit follows the moved Forge/alloy rules.

Eight actual pre-change traces cover ready/running/old-timer batches, saturated
stock, inconsistent batches, missing stock, bad counters and version-3 single-
material saves. All 101 historical whole-save traces match through Forge actions,
production, reload, Reforge and away. Standalone tests cover absent/refusing ore
ports, all-tier debit, one running batch, concurrent alloys, copied views,
mandatory/legacy validation, base timer clamping and int64-sized production.
All 80 required checks (import, 78 suites, startup) passed on official Godot 4.4.1.
Independent actual-code review approved; reviewer ran no suites.
Seed-77 handoff pacing to level 30 is byte-identical: 15.2 and 7.0 minutes.
[Exact checks and hashes](evidence/forge-component-checks-2026-12-02.json).

Mining is deliberately deferred: its floor/deepest/ceiling ownership and descent
policy fall within the user's reserved final floor-limit checkpoint. Independent
boundary review recommends completing unblocked owners first. This is a documented
migration-order deviation, with no Mining rule changes. Next audit: Guardians'
floor-limit boundary, then Bastion/Tactics and aggregate persistence. No new chains.

All runs use temporary HOME/XDG and synthetic saves. Fresh/progressed Forge phone
1206×2622 (390 logical width) and desktop captures remain outside the repository.
No physical-device test, human pacing study or multi-day simulation. Software
OpenGL reports its existing V-Sync warning. Local commits only; no push, PR or merge.
Stage 2 remains incomplete. Prestige/floor-limit extraction remains last and requires
owner permission.

## Geodes extraction

Stage 2 component three, baseline `3e3a84d`. The Geodes owner now lives in
`components/geodes/component.gd`, constructed only by World. It owns attempt,
find/open and both pity counters; rock notifications/open results; its original
encode/tolerant restore; unlock/action query, no-op clock step and complete
Reforge retention. Counts and views are detached public projections. The legacy
Session still grants returned rewards at the same action point. No new sources,
bar bypasses, odds, gates or rewards are introduced.

Geodes previously also hosted stateless draw and probability helpers used by
other systems. Their exact implementations move to `core/chance.gd`; Kegs, Lode,
Swing, Farm, Finds and Tactics now import this core utility, preserving stream
names, counters, call order and hash math. Own `content/geodes.gd` holds the same
reward categories and displayed long-run grade proportions. UI needs only core
and content for odds. No production caller imports the owner implementation
except World; architecture tests enforce that boundary and private counter access.

Save key `geodes` and its fields/types are unchanged. Corrupt optional sections
still leave defaults (or existing owner state on explicit restore), with the same
pity clamps and whole-section validity checks. Maximum attempts still prevent
another roll. The saved seed remains supplied as a primitive input; the owner
never reads Session. Time alone produces no attempts; original explicit rock
notifications work online and away. All state stays kept at Reforge.

Opening-only tests previously invented finds without corresponding rock rolls.
Their fixture helper now prepares valid saved sections with those same pending
finds; this does not change production state, opening indices or expected rewards.
No private production setters were added.

Verification: official Godot 4.4.1 (49a5bc7b6), import + all 61 workflow suites +
startup = 63/63 passing. Standalone tests cover known rock sequence, next-result
save round-trip, both pity limits, missing neighbors, detached data, malformed
restore, retention and maximum attempt count. Existing fixed-result/long-run odds,
Farm/Tactics/Lode/Keg and save suites pass. Three pre-change Geodes save traces
(pending pity, missing, malformed) match through opening, production, Reforge and
away time. Together with earlier fixtures eight whole-save traces now match.
Seed-77 level-30 handoff pacing is byte-identical before/after (15.2 and 7.0 minutes).
Independent read-only code review found no blockers and did not run suites.
[Checks and pacing hashes](evidence/geodes-component-checks-2026-12-02.json).

All runs used temporary HOME/XDG; no player saves. Existing layout/action suites
were adapted to public queries and fixture restore. Geodes was captured and
visually inspected at 1206×2622 using the 390-wide logical canvas, outside the
repository. No physical-device test, human pacing playtest or multi-day run.
Software OpenGL capture emitted only a V-Sync support warning. No push, PR or
merge. Next: Lode. Final prestige/floor-limit migration still needs permission;
Stage 3 and new chains remain deferred.

## Goals extraction

Stage 2 component ten, baseline `ca13edb`. Goals now owns trials, repeatable task
claims, rotating event progress, season rewards, mastery, achievements, retained
contract counts and run history. Its thirteen private fields retain the same
nested `ventures.goals` section, types and tolerant merge/append/replacement
restore behavior. No save version, reward, gate, duration or action ID changes.
The legacy Goals file is a stateless presentation/action adapter for the existing
Challenges, Mastery and Records screens; it does not own rules or progress.

`contracts/goals_frame.gd` carries detached primitive clock, floor, progress and
Bastion-summary facts. Internal metrics (trials, tasks and contracts) are measured
from the owner itself. World alone constructs Goals and binds the existing public
currency grant, history-note and trial-reset capabilities. The trial is installed
before resetting rocks, as before. The reset callback resolves Session's current
mining provider, including after Reforge, rather than capturing an obsolete Grid.
Missing/refusing capabilities disable their tie without changing owned state.
A refused shard grant restores the exact pre-claim private snapshot and produces
no reward note; ordinary successful play retains mutation → grant → note order.

Goals' effect signal goes directly to the original Session bonus refresh point;
it does not introduce a combined venture-rank refresh. Restore emits no effects.
Goals events still precede Finds events. Trial decrement, timeout, completion,
Bastion log deduplication and pre-reset Reforge history timing remain unchanged.
Reforge still ends an active trial and keeps all other progress and rewards.
Prestige and floor-limit implementations have not moved or changed.

The architecture test registers ten owners, their support imports and the new
facts contract, rejecting recognized raw/reflective/aliased Goals state access
and all production import cycles. UI reads detached projections; tests prepare
fresh owners through World and their serializers rather than private writes.

Official Godot 4.4.1 (49a5bc7b6): import, all 68 suites and startup pass (70/70).
The interrupted monolithic run was replaced by completed grouped checks.
Verification and exact engine/check results are recorded in the accompanying
[evidence](evidence/goals-component-checks-2026-12-02.json). Four pre-change Goals
traces cover claims/trials, absent and malformed sections and above-cap mastery;
all thirty-six whole-save traces match through actions, production, Reforge and
time away. Standalone tests exercise missing/refusing callbacks, exact rollback,
trial restrictions, clocks, completion, signal order, detached views, save restore,
retention and log deduplication. Seed-77 two-cycle level-30 handoff pacing is
byte-identical to baseline: 15.2 and 7.0 minutes. Independent actual-code review
found no blockers and ran no suites.

Runs use temporary HOME/XDG, never player saves. Challenges and Records captures
are outside the repository, with fresh/progressed phone (1206×2622, 390 logical
width) and desktop fixtures, visually inspected. Fresh projections are rendered
directly below their unchanged normal navigation gates for this fixture review.
No physical-device test, human pacing study or
multi-day simulation. Software OpenGL reports its existing V-Sync warning.
No new chain, push, PR or merge. Next is Jobs; Stage 2 remains incomplete and
final prestige/floor-limit migration still requires the owner's permission.

## Guardians extraction

Stage 2 owner twenty-three, baseline `4aa8d3d`. The owner's latest instruction to
continue without asking supersedes the earlier approval checkpoint for remaining
behavior-identical component moves. Stage 3 remains gated. Guardians moves first
to make Mining's floor ceiling a public composition tie. Persistence moves after
remaining owner serializers; no transient partial-IO abstraction is introduced.

Guardians owns beaten count, damage, fight/cooldown/swing state and derived armour
cut. World constructs it and the legacy facade. Primitive GuardianFrame facts
replace Session access; public queries/configuration replace production fields.
The shared Mine content holds the exact former Grid curve functions. Guardian
health uses the base curve, while rocks retain their override/percentage curve.
Own content holds unchanged rewards/metadata and scalar save validation.

Cooldown decrements before fight checks. The finishing hit assigns full health
and returns the defeat before decrementing fight time. Session retains reward,
Cog, notification and floor-ceiling application order. Missing required producers
return an unready frame before derived queries; a restored fight then keeps its
state. Reforge still stops active fighting and keeps defeated guardians/damage.
No guardian reward, timing, cap, unlock, floor or content changes.

Saved keys/types, unreadable-damage reporting, tolerant partial assignments and
legacy passed-by migration stay identical. Fixtures restore a fresh owner and
rebind the facade without production setters. Standalone tests exercise missing
producers in actual composition, lost/finished fights, cooldown, save round trip,
legacy migration, copied data and retention. Independent actual-code review found
an eager missing-provider dereference in World; preflight and composition tests
fixed it. Final review approved; reviewer ran no suites.

Eight actual pre-change cases cover ready, fighting, cooldown, missing, unreadable
and oversized damage, all beaten and legacy passage. All 123 historical traces
match through combat, reload, Reforge and away. Initial checks caught mechanical
save/helper renames; these were corrected. Trace comparison uses the same JSON
normalization as earlier fixtures, while whole-save SHA remains exact.
All 83 required checks (import, 81 suites, startup) passed on official Godot 4.4.1.
[Exact checks and hashes](evidence/guardians-component-checks-2026-12-02.json).

Fresh/progressed roster and encounter captures at phone 1206×2622 (390 logical
width) and desktop were inspected outside the repository. Synthetic fresh roster
projection was forced below normal navigation for review. Existing presentation
and placeholders stay unchanged. Every run uses temporary HOME/XDG and synthetic
saves. No real saves, physical-device test, human pacing study or multi-day run.
Software OpenGL emits its existing V-Sync warning. No push, PR or merge. Next:
Mining, Prestige/Bench/Heirlooms, then aggregate persistence/clock/away ownership.
Stage 2 is incomplete and no new supply-chain features were started.

## Guide extraction

Stage 2 component seventeen, baseline `4b61b17`. Guide privately owns its step and
paused flag. World alone constructs the owner and stateless legacy adapter. A
primitive observation frame carries the same rock/cache, first-bar, damage, crew,
first-wave, Marks and automation facts. Missing producers leave objectives unmet.
The owner imports only own content and core Saved, with no Session or sibling
implementation. Content retains existing titles, instructions and dynamic balance
reads; no new values, gates, objectives, destinations or screens are introduced.

The public interface exposes step/pause queries, update/destination/instruction,
pause/finish actions, encode/restore and unlock/retention/no-op step queries. Game
routes existing player actions through it. Pause remains successful even when
unchanged; finish only works at PREVIEW and does not change pause. The existing
UI refresh still advances achieved objectives in order; no simulation/offline
clock was added. Snapshot facts are stable through this loop, which mutates only
the owner's step. Existing layout and saved screen IDs are unchanged.

The optional top-level `guided_start` map retains numeric step and boolean pause.
Valid whole-number floats still load. Missing/damaged input pauses guidance without
replacing the existing step. Reforge keeps it; prestige code is untouched. UI reads
public queries and fixtures restore valid maps. Architecture tests cover seventeen
owners, own support imports, recognized state/alias/reflection bypasses and cycles.

Seven actual pre-change traces cover start, paused, preview, done, missing, invalid
and whole-float guide sections. All 80 historical whole-save traces match through
existing actions, guide update, production, reload, Reforge and time away. Standalone
tests cover simultaneous completed objectives, every missing producer, pause/finish,
tolerant restore, detached maps and absent independent clock.

All 77 required checks (import, 75 suites, startup) passed on official Godot 4.4.1.
Independent actual-code review approved; reviewer ran no suites.
[Exact checks and hashes](evidence/guide-component-checks-2026-12-02.json).
All runs use temporary HOME/XDG and synthetic saves. Fresh/progressed guide phone
1206×2622 (390 logical width) and desktop captures remain outside the repo.
No physical-device test, human pacing study or multi-day simulation. Software
OpenGL reports its existing V-Sync warning. No push, PR or merge. Next: navigation,
then Automatons. Stage 2 remains incomplete; prestige/floor-limit extraction is
last and requires owner permission. New features/chains stay deferred.

## Jobs extraction

Stage 2 component eleven, baseline `6496a28`. Jobs now privately owns its six
existing saved fields: left, ready, queued, runs, repeating and cooling. It owns
availability, payment before start, shared pools, paid queues, wake/finish/resume,
repeat eligibility, spell effects, stock stores, per-run payout scaling, tolerant
restore, public provision operations and its all-kept Reforge policy. Saved
`ventures.jobs`, types, merge behavior, earned stock/queues above purchase limits
and timer clamps remain unchanged. No new recipe, cost, reward, price or clock.

World constructs Jobs and binds its legacy stateless presentation/action adapter.
`contracts/job_context.gd` exposes live primitive queries for screen/rank facts,
companion counts/levels, existing bonuses, Cog/XP factors and Keg room; it imports
only JobCosts/JobRewards. The owner receives no Session or sibling implementation.
Facts stay live at the original read sites, including each collected run: a find
or growth notification from one run can affect the next. Own content supplies
metadata, time formatting and the same maximum historical rank contribution used
by tolerant spell-timer restore. Shared rank content is data, not a sibling owner.

JobCosts remains the existing supported cost dictionary adapter. JobRewards
preflight checks every reward kind and event delivery capability before removing
ready stock or paying a trade. Accepted delivery promises synchronous ordered
grants/notifications; it is not a new receipt/refund/transaction engine. World
routes each grant to the current provider and retains the old tier lookup,
clamps, XP hundredths and reward rounding. A missing provider rejects the tie:
Mining is required by mining-scaled rewards, Guardians by XP's existing level
limit, and absent Kegs supplies zero room before collection. Currency-only
collection can still work with Mining disconnected. Actual-composition tests
exercise those missing-neighbor cases as well as standalone public-port stand-ins.

Order remains cooldown decrement → wake (including auto-collection) → timer
decrement → finishes. Collection removes the full collected count before the
first grant, then calculates each run's current amounts, grants in table order,
notifies events in table order and resumes only after all collected runs. A
finish resumes paid queued work before deciding whether to signal effect removal.
The existing unusual grandfathered spell queue/cooldown case is preserved.
Signals invoke the original venture refresh and Session bonus point synchronously.
Restore emits no signal. Haste exclusions and the offline scheduler are unchanged.

Farm's existing work-shortening and spell-rest provisions now call public Jobs
operations. Preview remains read-only, shortening leaves at least one tick,
excludes boosts/stocks, and never finishes work by itself. No saved keys or
provision semantics change. UI consumes detached state and retains existing
screen/action IDs, rows, prices, times and buttons. No new screen or controls.

Existing bar-paying jobs are **Heavy crate (`crate`, 8), Long foundry (`foundry`,
60) and Gallery survey (`survey`, 12 before its existing team scaling)**. Their
outputs and, for foundry, existing ore cost are unchanged as required by the
owner's exception. No additional route to bars is introduced.

Official Godot 4.4.1 (49a5bc7b6): import, all 69 suites and startup pass (71/71).
The resource-audit payout anchor moved to the new owner; its failed check was
rerun successfully after updating that live evidence link.
Exact engine, required checks and hashes are in the accompanying
[evidence](evidence/jobs-component-checks-2026-12-02.json). Four pre-change Jobs
traces cover queues/rewards/provisions, absent/malformed sections and grandfathered
stock/queues/timers, including a mid-queue reload and unchanged UI projections.
All forty historical whole-save traces match through actions, production,
Reforge and time away. The standalone suite covers missing/refusing ports,
ordered grants/events, live per-run facts, Keg capacity, paid queues, full stores,
auto-collection order, effect signal order, provisions and tolerant save restore.
Independent actual-code review found and verified missing-provider guards, then
approved the final diff; the reviewer ran no suites.

All runs use temporary HOME/XDG, never player saves. Supplies and Arcanum phone
(1206×2622, 390 logical width) and desktop captures are outside the repository.
Fresh below-gate projections are rendered directly for fixture review; production
navigation/gates are unchanged. No physical-device test, human pacing study or
multi-day simulation. Software OpenGL reports its existing V-Sync warning.
No push, PR or merge. Next: Farm. Stage 2 remains incomplete; final prestige/
floor-limit migration still needs owner permission, and new chains remain deferred.

## Kegs extraction

Stage 2 component five, baseline `cc39eb4`. The Kegs owner now keeps stored charges,
refill progress, saved throw count and derived external room privately. Its public
interface owns capacity/refill/damage/eligibility queries, tick/away stepping,
spend, legacy reward receipt, provision fill, encode/tolerant restore and full
Reforge retention. Game.act remains the throw/provision/job action boundary.

`contracts/keg_effects.gd` contains detached integer satchel/fuse/powder/spare
facts. World constructs Kegs and builds those facts from Lode's public bonus
interface; Kegs has no Lode implementation or Session dependency. A missing
provider means zero bonuses and unchanged base behavior. No new cap is applied
to saved grandfathered effects. External room is configured through a public
method at the original bonus/restore points and remains unsaved derived state.

Session still applies the other legacy damage factors, hits every standing rock,
then spends the keg/rolls the wick in the original order. Farm fills the owner's
rack and clears its timer through `fill`. Jobs still calculate collection room
before payout, then use the public `receive` operation with identical arithmetic.
These existing reward sources and their overflow policy are preserved; this is
not a new generic transaction engine or recipe feature. Legacy caller extraction
continues later. Unlock remains the existing best-floor gate, with target and
trial-permission facts supplied separately. Reforge eligibility/pay is untouched.

The `kegs` saved section, field types, count ceiling, partial restore rules and
refill clamps are unchanged. Restore still follows Lode/ventures and derived room.
Grandfathered stored charges remain owned. Both online and away advance through
the same refill step, including original haste and provision scheduling in Session.
A full or overfull rack still discards refill progress. The old lucky-wick stress
fixture exceeds save corruption limits; it now prepares that same opening stock
through the existing paid-grant operation after restoring the other fields.

Focused standalone, architecture, historical save traces, Lode, Farm, Ventures
and retuned-save checks passed on official Godot 4.4.1 (49a5bc7b6). Four new
pre-change traces cover pending refill, missing section, partial corruption and
overfull grandfathered stock through throwing, changed fuse bonus, Reforge and
away time. All prior traces still match. Seed-77 two-cycle level-30 handoff pacing
is byte-identical (15.2 and 7.0 minutes). Independent actual-code review found no
blockers; reviewer did not run suites. Full workflow passed: import + 63 suites + startup = 65/65.
[Check evidence](evidence/kegs-component-checks-2026-12-02.json).

Runs used temporary HOME/XDG; no real player saves. Existing layout/action tests
were adapted to public queries. The 1206×2622 phone mine view was captured and
visually inspected outside the repo; the keg control shows the supplied 2/5 stock.
No physical-device test, human pacing playtest or multi-day simulation. Software
OpenGL reported a V-Sync support warning with no script errors. No push, PR or
merge. Next: Veins; final prestige/floor-limit migration still needs permission.
Stage 3 and new chains remain deferred.

## Level extraction

Stage 2 component fifteen, baseline `496d5b7`. Level privately owns XP hundredths.
Its interface exposes numeric total/level, capped synchronous gain, numeric encode,
tolerant restore, reset and unlock/retention/step queries. World alone constructs
it. Guardian earning limits remain in their original Session query and are supplied
as primitive levels. The old static domain path forwards unchanged metadata to
own content, including the balance-override-aware cumulative XP table.

Gain retains the exact clamp-before-add arithmetic and returned award, including
negative/zero and int64-sized inputs. Already-earned XP above today's earning cap
or maximum level is kept. The saved top-level `xp` remains numeric, optional and
bounded by Saved.HELD_MAX, not today's earning cap. Whole floats are accepted;
strings, bools, fractions, negative and excessive values leave existing state alone.
No version, saved keys/types, costs, XP rewards, limits, gates or UI layouts change.
Reforge's only edit delegates the existing zeroing point to `xp.reset()`; prestige
ownership, pay, price, retention classification and floor-limit rules do not move.

UI/HUD and pacing snapshots use numeric projections. Existing fixtures set XP
through tolerant restore; malformed saved dictionaries remain numeric test inputs.
The architecture manifest adds this owner, its content imports, state/reflection/
alias guards and provider replacement negative fixtures. No shared contract was
needed: the sole dependency is the primitive earning limit.

Nine actual pre-change save traces cover normal/boundary/missing/whole-float XP,
fractions, negatives, strings, booleans and grandfathered XP at the corruption
bound. All 66 historical traces compare whole saves through production, reload,
Reforge and time away. Standalone tests cover every level boundary, saturating
awards, negative input, override cache rebuild, tolerant restore and reset.

Seed-77 handoff pacing to level 30 is byte-identical: 15.2 and 7.0 simulated minutes.
All 75 required checks (import, 73 suites, startup) passed on official Godot 4.4.1.
Independent actual-code review approved; reviewer ran no suites.
[Exact checks and hashes](evidence/level-component-checks-2026-12-02.json).
All engine runs use temporary HOME/XDG and synthetic saves. Fresh/progressed mine
phone 1206×2622 (390 logical width) and desktop captures remain outside the repo.
No physical-device test, human pacing study or multi-day simulation. Software
OpenGL reports its existing V-Sync warning. No push, PR or merge. Next: Skills,
then Guide/navigation. Stage 2 remains incomplete; prestige/floor-limit extraction
is last and requires owner permission. New chains remain deferred.

## Lode extraction

Stage 2 component four, baseline `e623291`. `components/lodes/component.gd` owns
stock, upgrade levels, per-slot break counters and both pity counters. Public
queries expose counts, upgrade level/cost/effect and detached collection views;
public actions retain original buy/collect behavior. Own encode/restore preserves
all original keys, strings and tolerant field-by-field loading. Every counter,
stock and upgrade remains kept at Reforge. No new recipe, cost, effect or cap.

Own `content/lodes.gd` gets the slot count directly from existing
`MineBalance.ROCKS_PER_SCREEN`, exactly the same value Grid already used. This
removes an implementation import without changing hash numbering, layout or
floor-limit code. Only World constructs the owner. Allowed imports: core chance,
core Saved, own content and drops balance. Kegs' legacy concrete Lode type import
is removed; it still queries the same public bonus interface until Kegs migrates.
Session still dispatches collection and uses effects at the same points. The
unlock query now belongs to Lode and preserves research-percent > 0 or held > 0.

Completion and UI read public projections; fixture-only setup uses saved sections.
Views and encoded mutable collections are copied. A missing research provider
supplies zero chance, disables collection and leaves stock/slot state untouched.
There is no independent production clock: online and away rock notifications
remain the source. Invalid slot inputs are unchanged no-ops. Restore keeps valid
fields alongside malformed optional fields, with original pity clamps and saved
upgrade limits above today's purchase caps. Saturating collection returns the
same nominal payment as before, even when stock has no remaining room.

Focused standalone, save/action trace, existing Lode, completion, retuned-save,
resource-map and architecture checks passed on official Godot 4.4.1 (49a5bc7b6).
Four synthetic pre-change saves (pending pity, missing section, partial corruption,
grandfathered levels) match whole-save hashes through upgrade, keg throw,
production, Reforge and away time. All earlier fixture traces still match.
The seed-77 two-cycle level-30 handoff pacing output is byte-identical (15.2 and
7.0 minutes). Independent actual-code review found no blockers; reviewer did not
run tests. The restarted full workflow passed: import + 62 suites + startup = 64/64.
[Check evidence](evidence/lodes-component-checks-2026-12-02.json).

All execution used temporary HOME/XDG; no player saves. The first full run was
interrupted by a server restart and is not counted as passed. Lode's 1206×2622
phone view was captured and visually inspected on the 390-wide logical canvas,
outside the repo. No human pacing playtest, multi-day simulation, physical-device
touch or safe-area verification. Software OpenGL capture reported a V-Sync
support warning, with no script errors. No push, PR or merge. Next: Kegs, then
Veins; final prestige/floor-limit migration still needs permission. Stage 3 and
new supply chains remain deferred.

## Market extraction

Stage 2 component thirteen, baseline `64ba301`. Market now privately owns Gold,
gear, contract count and wanted material, with its original four-field saved
section. Quote/sale, purchases, effects, contract rotation, tolerant merge restore,
no-op time step and full run reset policy belong to the owner. Existing portions,
Gold ceiling and price/effect curves are unchanged; metadata is in own content,
with numbers still supplied by the existing progression balance layer.

`contracts/market_context.gd` imports only StockPayment. World binds live ore
counts/stocks, the two existing sale effects, current deepest tier, atomic ore
debit and the existing Forge stock-payment capability. Missing/refusing providers
cannot advance owned Gold/contracts. The owner receives no Session or sibling
implementation. The old Market file is a stateless adapter preserving call
signatures and metadata; UI, Ledger and reset text use public detached queries.

Quote still caps ore against pre-bonus Gold room, then performs its two original
integer rounding steps. Sell-all processes tiers sequentially and recalculates
room each time. The unusual zero-Gold offer still consumes its quoted ore, as
before. Contract fill debits the original bar cost, increments its count, then
uses current deepest tier to choose the next wanted material. Both Mining and
Forge must be present before that debit. Gear above today's cap remains owned;
contracts/wanted retain their coupled restore validation. No signal changes the
original Session bonus/event callback point.

World creates both the initial and reset Market. Reforge's only dependency edits
are removal of the old constructor import, calling Session's public factory reset
at the same existing reset point, and querying Gold publicly in its text. No
prestige logic, prices, payout, retention policy, floor limits or saved keys move.
This is Market construction wiring; the deferred prestige extraction still needs
owner permission. No currency, exchange, new recipe or gameplay is added.

The architecture manifest covers thirteen owners and support modules, recognized
raw/reflective/aliased Market access and production import cycles. Fixtures use
fresh public World composition/serializers. The live resource audit anchors moved
to the actual owner. Five pre-change traces cover active, absent, malformed,
grandfathered and saturated states; fifty-one historical whole-save traces now
match through actions, production, Reforge and time away. The standalone suite
covers caps/rounding, sequential sales, refused debits, live contract ordering,
copy isolation, huge portions, tolerant saves and absent actual providers.
Independent actual-code review approved the change and ran no suites.
Official Godot 4.4.1 (49a5bc7b6): import, all 71 suites and startup pass (73/73).
[Exact check results and hashes](evidence/market-component-checks-2026-12-02.json).

All runs use temporary HOME/XDG, never player saves. Market fresh/progressed phone
1206×2622 (390 logical width) and desktop captures are outside the repository;
fresh below-gate views are fixture-rendered without changing normal navigation.
No physical-device test, human pacing study or multi-day simulation. Software
OpenGL reports its existing V-Sync warning. No push, PR or merge. Next: Research;
Stage 2 remains incomplete and new supply chains stay deferred.

## Mining extraction

Stage 2 owner twenty-four, baseline `8f61d0b`. Mining owns Grid state plus pickaxe/
tool levels, critical counts, automatic mining and refill timers previously held
by Session. Its content owns unchanged curve/upgrade/swing helpers; legacy paths
remain metadata facades. World constructs the owner and live primitive context.
No sibling implementation or Session enters Mining. Public queries are detached.

Existing formulas, integer rounding, seeded crit/Farm draws, overflow/tiny-hit
refusal and per-hit reward order remain unchanged. World applies chest, geode,
Lode, Vein, XP, statistics and venture events synchronously after each accepted
hit. A standalone two-hit test changes ore percent from the first notification
and proves the second hit sees it. Refill, automaton work and automatic pick
retain their phase order and haste behavior. The idle Guardian adapter avoids
building damage facts only when both fight/cooldown are zero, when no state changes.

Upgrade payment uses existing Forge stock actions; ore rows aggregate/preflight
before debit using the previous Forge atomic validation. This is not Stage 3
multi-input crafting. Missing producers suspend hit/purchase ties before mutation;
actual-composition tests disconnect XP, Bastion, Kegs and Forge and verify exact
Mining and bar-stock retention. Independent review caught an incomplete callback
preflight; the final fix covers all effect-rebuild producers. Review approved;
reviewer ran no suites.

Flat keys/types/version remain unchanged. Header, ores, levels/crit, auto and
progress restore fragments stay at their original aggregate phases. Legacy single
ore, removed feeder refund, grandfathered levels and timer clamps are retained.
Reforge preserves owner identity while resetting Grid, then damage/timers/ordinary
levels at the original points. Critical counts, auto entitlement/on and Workshop
levels remain kept. Pay stays level-based. No prices, caps, limits, rewards, gates,
ore distribution, screens or production routes change. Existing bar jobs remain
crate 8, foundry 60 and survey 12 with their original scaling.

Ten actual pre-change cases cover ready/cleared/last-floor, full ore, grandfathered
levels, malformed node/ore, legacy single ore/feeder and missing crit data. All
133 historical whole-save/action traces match through strikes, upgrades, reload,
Reforge and away. Initial checks found a few old fixture aliases and one saved
Dictionary incorrectly treated as a provider; those fixtures were corrected.
Public standalone tests also cover missing providers, copied state, ordered reset,
ore saturation and atomic duplicate/overflow costs. Synthetic raw edge setups
stay inside a package-owned test-only harness, forbidden to production imports.

All 84 required checks (import, 82 suites, startup) passed on official Godot 4.4.1.
[Exact final checks and hashes](evidence/mining-component-checks-2026-12-02.json).
Fresh/progressed Mine and Forge captures at phone 1206×2622 (390 logical width) and
desktop were inspected outside the repository. No visual design change. Fresh
Forge was rendered through fixture navigation for review. All runs used temporary
HOME/XDG and synthetic saves. No real saves, physical-device test, human pacing
study or multi-day run. Software OpenGL emits its existing V-Sync warning.

No push, PR or merge. Next: Prestige/Bench/Heirlooms, then aggregate persistence,
clock/away ownership and final architecture audit. Stage 2 remains incomplete;
no new supply chains or bridge features were started.

Follow-up correction: Bench's full check found that the final unused-import
cleanup removed Session.Upgrades after Mining's balance suite had run. The next
Bench commit restores that calibration metadata alias and repeats its affected
check group. The Mining trace/pacing evidence remains valid; the cleaned Mining
commit alone had that balance-suite parse failure, not a gameplay-rule change.

## Navigation extraction

Stage 2 component eighteen, baseline `7f2e844`. Navigation privately owns pinned
screens, retained legacy unlock access and unseen-screen markers. World alone
constructs it. Own dependency-free Screens/Ladder content holds unchanged IDs,
tables and pure validation; the old domain paths remain metadata facades. Existing
Ladder guardian queries and legacy earned-before migration stay in place. The
component has no Session or sibling implementation dependency.

Public methods expose detached pins/access/fresh lists, entitlement/marker queries,
pin and seen actions, opening notifications, separate restore points, encode/restore
and unlock/retention/no-op step queries. Guardian rewards supply the same opening
IDs at the original point, suppressing notifications for legacy-entitled IDs and
deduplicating screens in order. Session and Game delegate the same player actions.
Pin validation and unchanged-selection refusals remain identical. UI layout,
normal navigation, screen IDs and pin capacity are unchanged.

Saves keep the same top-level `pins`, `access` and `fresh` arrays. Pins restore at
the original point: missing/non-array uses defaults, while [] is a deliberate
empty bar. Access restores at its original later point: only an absent key invokes
existing earned-before migration; malformed explicit access filters to empty.
Fresh filters known unique screens without the pin cap. Reforge keeps all three.
Its sole edit replaces the three old field names with Navigation in KEPT.session
classification. No prestige pay, reset, retention behavior or floor-limit logic
moves; this is dependency bookkeeping, not the deferred prestige extraction.

UI and save encoding use copied public lists; fixtures use tolerant restore.
The old default-array test now mutates a detached view, alongside standalone
copy-isolation tests. Architecture tests cover eighteen owners, allowed support
imports, recognized private/reflection/alias and legacy state bypasses, and cycles.
Six actual pre-change traces cover normal/empty pins, missing/explicit malformed
access, retained entitlement and uncapped fresh lists. All 86 historical whole-save
traces match through notifications, actions, production, reload, Reforge and away.
Standalone checks cover validation, copy isolation, save restoration, notification
suppression/deduplication, one-time seen actions and retained state without a clock.

All 78 required checks (import, 76 suites, startup) passed on official Godot 4.4.1.
Independent actual-code review approved; reviewer ran no suites.
[Exact checks and hashes](evidence/navigation-component-checks-2026-12-02.json).
All runs use temporary HOME/XDG and synthetic saves. Fresh/progressed menu phone
1206×2622 (390 logical width) and desktop captures remain outside the repository.
No physical-device test, human pacing study or multi-day simulation. Software
OpenGL reports its existing V-Sync warning. No push, PR or merge. Next: Automatons.
Stage 2 remains incomplete; prestige/floor-limit extraction is last and requires
owner permission. No new features or chains.

## Persistence extraction

Stage 2 owner thirty, baseline `01fa00c`. Persistence owns save IO, recovery,
revision and UTC catch-up cursor. World supplies flat aggregate snapshot/restore
and time effects through a per-operation SaveContext. Loaded records are opaque;
the owner uses only metadata and clock ports. A supplied Session factory keeps
imports acyclic. Existing saved keys/types, version 7, envelope format/content,
checksum and backup policy remain unchanged. The envelope implementation is an
exact move to shared immutable metadata, with its old static facade retained.

File precedence, unsupported-save protection, rename/copy rotation, recovery
choice and failed-write cursor/revision order remain identical. Existing virtual
copy/move overrides still run through the facade. Stats settlement remains before
envelope clock restoration. Away gets its initial fixed limit, advances in old
batches and credits once on completion. Missing providers refuse before cursor
consumption or write. No new schema, migration, cap or production feature.

Standalone fake-codec tests use an opaque RefCounted payload with no Session,
covering IO, metadata, failed writes, missing capabilities, fixed budget and
idempotence. Seven actual pre-change traces cover rotation, failed snapshot copy,
corrupt save, newer save, both run-recovery choices and failed path. All 170
historical game/IO traces and nine device-file traces match. Independent actual
review approved; its alias-guard suggestion was implemented with a negative
fixture. Reviewer ran no suites. Private metadata/reflection/recognized alias,
production fixture imports and opaque .session traversal fail architecture tests.

All 90 required checks (import, 88 suites, startup) passed on official Godot 4.4.1.
An initial mechanical double-static declaration caused parse failures; it was fixed
before the final complete run. No failed attempt is counted as passing. Seed-77
level-30 handoff pacing is byte-identical: 15.2 and 7.0 simulated minutes.
[Exact final checks and hashes](evidence/persistence-component-checks-2026-12-02.json).
Fresh/progressed Settings/Statistics captures inspected at phone 1206×2622 (390
logical width) and desktop, outside the repository. Capture fixtures deliberately
turn saving off; Settings/recovery action suites exercise real synthetic slot IO.
Temporary HOME/XDG only, no real saves. Existing software OpenGL V-Sync warning.
Physical-device, human and multi-day pacing were not tested. No push, PR or merge.
Stage 2 remains incomplete pending shared Session/venture/unlock coordination.

## Preferences extraction

Stage 2 owner twenty-eight, baseline `8a30fd9`. The device-file owner provides
read/write and pure encode/tolerant restore, using own metadata and no Session or
game-save state. World alone constructs it. The legacy API remains unchanged.
Defaults, size checks, matching-type reads, unknown-key writes, flush/error result
and acceptance of future notation strings stay identical. No new keys or version.
Reforge keeps device choices; game time has no operation on them. Existing device
UI actions remain their own display-setting path, with no gameplay action change.

Nine actual pre-change device-file traces match, including missing/malformed/
oversized files, wrong types, unknown fields and valid/future strings. All 157
historical game traces still match. Standalone tests cover the file round trip,
failed writes, copied defaults, pure encode/restore and unknown fields. Independent
actual-code review approved; reviewer ran no suites.

All 88 required checks (import, 86 suites, startup) passed on official Godot 4.4.1.
[Exact checks and hashes](evidence/preferences-component-checks-2026-12-02.json).
No UI source or binding changed, so no new screenshots were required. Settings,
layout and action suites ran. All executions used temporary HOME/XDG and synthetic
files; no real saves. Physical-device, human or multi-day pacing were not tested.
No push, PR or merge. Stage 2 remains incomplete; no new features started.

## Prestige extraction

Stage 2 owner twenty-six, baseline `bca1fbe`. Prestige owns Temper, Reforge count,
Heirlooms/Great Heirlooms and their seed. World constructs it; legacy Reforge and
Heirloom paths are stateless facades over own metadata/rules and public actions.
Primitive contexts replace Session access. Bench's existing Temper port now uses
the owner's checked debit. Copied public maps replace external ownership writes.

All pay/price/bonus math, first-wave/level gates and engine RNG selection remain
unchanged. Apply commits Temper/count before the exact original World reset
sequence, so Goals and paid queue epochs observe the new count. Effects/reset
readiness preflights producers before mutation. Missing seed/epoch capabilities
disable dependent ties; actual-composition tests preserve paid Research queue and
Forge stock and prove both fresh and already-bound Tactics ports cannot mutate
wave state without Prestige. Independent review caught that final Tactics case;
the fix and regressions were reviewed and approved. Reviewer ran no suites.

Own flat serialization/restore retains original keys/types/version, Heat branch,
modern seed-before-Bench order, tolerant Great parsing, all-or-nothing budget drop,
lower-bound exception and final assignment. Missing foreign Bench restoration
refuses before changing seed. The confirmation still includes all five existing
fields, including held Temper. Its old contrary comment was corrected: the code
is authoritative. No price, pay, floor/level limit, unlock, RNG algorithm, screen
or feature changes. Reforge remains based on player level, never current floor.

Ten actual pre-change fixtures cover ready/first Reforge, Heat, bad ownership,
Great budget drop, grandfathered levels, optional Great absence, bad seed, legacy
Bench and impossible Bench spending. All 149 historical whole-save/action/offer
traces match through purchases, reload, Reforge and away. Standalone tests cover
checked spending, seed ownership, copied views, failed capability paths, exact
count-before-reset callback order, confirmation invalidation and save round trips.
Synthetic invalid legacy states use package-only fixture helpers; production
imports and recognized private/alias access fail architecture tests.

All 86 required checks (import, 84 suites, startup) passed on official Godot 4.4.1.
[Exact final checks and hashes](evidence/prestige-component-checks-2026-12-02.json).
Fresh/progressed Reforge and Heirloom views were inspected at phone 1206×2622
(390 logical width) and desktop. Captures remain outside the repository; fresh
views use fixture navigation below the normal screen gate. All runs used temporary
HOME/XDG and synthetic saves. No real saves, physical-device test, human pacing
study or multi-day run. Software OpenGL emits its existing V-Sync warning.

This commit also removes the trailing EOF blank line in new Bench metadata that
the preceding staged whitespace check reported. That check was not allowed to
stop the earlier commit command; staged checks now run separately before committing.
No history rewritten. No push, PR or merge. Stage 2 remains incomplete: monotonic
clock ownership and aggregate persistence/away/final architecture audit remain.
No Stage 3 or bridge feature work started.

## Permanent venture ranks extraction

Stage 2 component nine, baseline `f1c512c`. The rank owner now keeps its numeric
level map privately and owns prices, prerequisite checks, paid raises, effects,
structured read models, encode/merge-style tolerant restore, unlock/action query,
no-op time step and complete Reforge retention. Saved `ventures.ranks` remains
that same numeric map; valid levels above current purchase caps remain owned.
No new rank, currency, curve, cost, gate, screen or effect is introduced.

`contracts/rank_frame.gd` carries detached screen flags, find-group totals, owned
shell IDs and their original titles. World supplies current facts per action or
screen refresh. The owner imports no Session, Jobs, Swarm or sibling implementation.
Pure table lookups live in its existing own content. It returns detached effects
and levels; legacy combined effects add the same integer contributions rather
than allowing the rank owner to mutate another owner's aggregate dictionary.

`contracts/job_costs.gd` is a transitional adapter over the existing supported job
cost dictionary. World binds old can_pay/pay/items_text helpers. Pay rechecks
availability immediately before debit; missing/refusing callbacks cannot grant a
rank. It adds no new cost types, recipes, receipt/refund logic or transaction
engine. The same successful payment occurs before level increment, then a
synchronous effects signal refreshes legacy combined totals and Session bonuses.
Restore emits no signal. Existing text, shell prerequisites and floor-based screen
visibility remain unchanged; Reforge eligibility/pay is untouched.

Only World constructs/binds the owner. The legacy Ventures adapter still routes
remaining owners and projections, while public Session helpers obtain facts and
payment capabilities from World. New support modules are dependency-allowlisted.
Architecture state checks now mask string/comment literals, preventing format
strings such as a sentence ending in `%s.` from becoming false Session accesses;
imports remain checked against original source. Negative fixtures still prove
forbidden imports, cycles and recognized raw/reflective state access are rejected.

Official Godot 4.4.1 (49a5bc7b6): import + all 67 suites + startup = 69/69 passing.
Standalone tests cover prerequisite text, independent facts, missing/refusing
payment, successful payment/signal order, price escalation, detached effects,
merge restore and grandfathered levels. Four additional pre-change traces cover
mixed costs/prerequisites, missing/malformed maps and above-cap saved ranks;
thirty-two whole-save traces now match through actions, production, Reforge and
away time. Seed-77 two-cycle level-30 handoff pacing is byte-identical (15.2 and
7.0 minutes). Independent actual-code review found no blockers and ran no suites.
[Checks and hashes](evidence/ranks-component-checks-2026-12-02.json).

All runs used temporary HOME/XDG; no player saves. Existing layout/action suites
were adapted to public fixture composition and facts. Permanent-rank rows were
captured and visually inspected at 1206×2622 on the 390-wide logical canvas,
outside the repo. No physical-device test, human pacing playtest or multi-day
simulation. Software OpenGL capture reported a V-Sync warning with no script
errors. No push, PR or merge. Next: Goals. Final prestige/floor-limit migration
still needs permission; Stage 3 and new supply chains remain deferred.

## Research extraction

Stage 2 component fourteen, baseline `c77239b`. Research now privately owns
finished projects, its paid prerequisite queue and first-project progress. Tables,
tick durations and effect text moved unchanged into own content. The original
three-field `research` section, types, merge/prerequisite restore ordering and
above-cap paid queues remain unchanged. No project, price, bonus, gate, duration,
queue cap, offline limit, currency or saved version changes.

`contracts/research_context.gd` exposes existing project gates, a known Reforge
epoch, bar/Marks payment checks/debits and preflighted ordered refunds. World alone
constructs the owner and stateless legacy adapter, binding current providers and
the existing Ladder query. The owner imports only core Saved, own content and the
contract; it has no Session, Forge, Bastion or Ladder implementation dependency.
The existing Marks costs/refunds are preserved, not a currency-separation feature.

Start checks all prerequisites/cap/gate/price, pays bars then Marks, and records the
live epoch after payment. Missing/refusing providers leave queue/resources intact.
Cancel gathers the same dependency chain, preflights every affected current-epoch
refund before resetting progress, then traverses the queue in the original reverse
order. Each project returns bars, then saturating Marks, then is removed. Earlier-
epoch projects return nothing; missing old material providers do not prevent their
cancellation. Unknown epoch refuses both start and cancellation. Accepted refund
preflight guarantees synchronous delivery; general transactions/receipts stay
Stage 3. Saturation math and resource routing are unchanged.

Each tick still completes at most one project and returns its ID. Session retains
its original immediate bonus-application site, including haste/away behavior.
Restore still lets previously queued prerequisites satisfy incoming done entries,
uses incoming order, drops invalid dependents, accepts paid queues above today's
purchase limit and clamps only first-project progress. Restore emits no new signal.
Reforge keeps all Research progress/paid epochs; no prestige or Bastion rules move.

UI, completion statistics and pacing telemetry use detached projections. Fixture
setup uses World/serializers with reachable prerequisite closure. Earlier raw
fixtures granting Tallies/Gears alone now include their required Furnace notes;
the completion test removes/restores a leaf project rather than leaving completed
children without their root. These are fixture corrections, not game behavior.
The architecture manifest covers fourteen owners and their support imports,
recognized raw/reflective/aliased Research access and production import cycles.
The live resource audit follows the moved project table.

Six pre-change traces cover active queues/refunds, missing/malformed sections,
missing prerequisites, grandfathered queue/timer lengths and earlier paid epochs.
All fifty-seven historical whole-save traces match through actions, production,
reload, Reforge/cancellation and time away. Standalone tests exercise refused
payments, post-pay epoch capture, full preflight before mutation, reverse refunds,
old-epoch cancellation, one completion per tick, live queued prerequisite restore,
copy isolation, missing actual providers and very large refund saturation.
All 74 required checks (import, 72 suites, startup) passed on official Godot 4.4.1.
Independent actual-code review approved the change and ran no suites.
[Exact checks and hashes](evidence/research-component-checks-2026-12-02.json).

All runs use temporary HOME/XDG, never player saves. Fresh/progressed Research
phone 1206×2622 (390 logical width) and desktop captures are outside the repository;
fresh below-gate views are fixture-rendered without changing normal navigation.
No physical-device test, human pacing study or multi-day simulation. Software
OpenGL reports its existing V-Sync warning. No push, PR or merge. Next: Level,
Skills, then Guide/navigation. Stage 2 remains incomplete; prestige/floor-limit
extraction is last and still requires owner permission. New chains stay deferred.

## Skills extraction

Stage 2 component sixteen, baseline `ab675fa`. Skills privately owns the purchased
ordered tree. Its interface exposes detached ownership/save arrays, membership,
count, selected effects, available/state/buy with primitive earned entitlement,
restore, unlock, retention and a no-op time step. World alone constructs it.
Own content holds unchanged tables, costs, effects and pure validation/math.
The legacy static facade supplies the existing Coffer/study entitlement and applies
bonuses once at the same successful-purchase point. No new wallet or shared
contract is needed; no sibling or Session implementation enters the owner.

The top-level `tree` key remains an optional array. Malformed trees still refuse
the enclosing save. Structurally valid but overbudget trees are accepted without
assigning anything, refunding every point in a fresh load as before. Valid saved
order is retained, even when children precede parents. Affordable empty input
clears; invalid input does not destroy existing owner state. Entitlement is still
evaluated after Ventures restore. Available points remain earned minus spent,
including negative results if sources change. Reforge retains everything and its
code is untouched. No prices, gates, effects, clocks, screens or save versions change.

UI/completion use ownership counts and queries. Pacing records a detached array.
Existing fixtures use restore; saved malformed data remains unchanged. Architecture
tests enforce the owner's sole content import, recognized raw/reflection/alias
bypasses and production cycles. Seven actual pre-change traces exercise normal,
missing, unknown, duplicate, parentless, overbudget and reordered trees, including
purchase, effects, production, reload, Reforge and time away. All 73 historical
whole-save traces match. Standalone tests exercise budget/parent checks, copied
views, retained order, invalid/overbudget/empty restore and negative availability.

Seed-77 two-cycle handoff pacing is byte-identical: 15.2 and 7.0 minutes to level 30.
All 76 required checks (import, 74 suites, startup) passed on official Godot 4.4.1.
Independent actual-code review approved; reviewer ran no suites.
[Exact check results and hashes](evidence/skills-component-checks-2026-12-02.json).
Engine runs use temporary HOME/XDG and synthetic saves. Fresh/progressed Skills
phone 1206×2622 (390 logical width) and desktop captures remain outside the repo;
fresh below-gate views are fixture-rendered without changing normal navigation.
No physical-device test, human pacing study or multi-day simulation. Software
OpenGL reports its existing V-Sync warning. Local commits only; no push, PR or merge.
Next: Guide/navigation. Stage 2 remains incomplete; prestige/floor-limit extraction
is last and requires owner permission. New features/chains remain deferred.

## Statistics extraction

Stage 2 is in progress. This commit moves only Statistics; it adds no chain,
stock, screen, reward or progression rule. Baseline: local prerequisite `9640c55`.
The owner authorized Stage 2 and the separate level-based Reforge correction.
That prerequisite is integrated locally; it is not claimed to be on main.

`components/statistics/component.gd` owns counters, bests, cycle snapshots,
saturating income, serialization, tolerant restore and its retention declaration.
Its only production constructor lives in `simulation/world.gd`. It receives
primitive ticks/away/rocks facts through `contracts/statistics_frame.gd`; it never
receives Session. Missing facts disable cycle mutation. Queries return detached
views; income enters through `add`, and the existing Reforge caller supplies
explicit facts and best values at the same pre-reset point. Statistics has no
player mutation, RNG, production timer or unlock gate. Its step cannot invent
income. The existing screen still uses Game's action boundary for navigation.

Save key `stats`, all nested keys, integer strings, restore defaults and envelope
versions stay identical. Retention remains complete across Reforge. Save still
settles partial-cycle statistics at the original point, before envelope clocks;
the old comment implied a second settlement that the code never performed. The
code is the truth: this extraction preserves that legacy behavior rather than
fixing it. No Reforge/floor-limit implementation is moved.

Allowed imports: Statistics → core/saved, content/statistics, contracts/statistics_frame;
World → Statistics constructor and frame contract; frame/content → no owner.
Legacy Session, Reforge, Goals and Save call the public interface while they await
their own extraction. Existing public income callers remain Session, Farm and
Tactics. UI reads a detached view through Session's temporary projection. These
adapters are legacy callers, not claims that those systems are isolated.

`component_architecture` enforces the extracted-owner import allowlist, sole
production constructor location, no production import cycles, no Session-shaped
component access and recognized raw/aliased/reflective Statistics access. It is a
source-level guard with negative fixtures, not a complete GDScript compiler or
proof against arbitrary computed reflection. New owner files need a manifest entry.

Verification: official Godot 4.4.1 (49a5bc7b6), workflow import + 59 suites +
startup = 61/61 passing. Standalone tests cover missing facts, independent online/
away steps, retention, saturation, detached views and tolerant save round-trips.
Two synthetic pre-change saves (normal and partial-cycle) produce identical
whole-save hashes at five action/tick/Reforge/away checkpoints. A seed-77,
two-cycle handoff pacing run targeting level 30 is byte-identical before/after:
15.2 and 7.0 minutes. The equivalence fixture was captured before extraction.
See [check evidence](evidence/statistics-component-checks-2026-12-02.json) and
[pacing output](evidence/statistics-component-pacing-2026-12-02.jsonl).

All execution used temporary HOME/XDG directories; no real saves were read.
No human playtest, multi-day run or phone screenshot was performed. Screen layout
and copy did not change. No push, PR or merge. Later components still require
independent moves and checks; Reforge/floor-limit migration needs owner permission
last. Stage 3 and new chains remain unimplemented.

## Tactics extraction

Stage 2 owner twenty-two, baseline `6dbbd53`. Tactics owns its cards, modules,
research, loadout/presets, drop counters, history, companion waves and raid seals.
World constructs and binds it; the legacy path is a stateless adapter. Own
content holds unchanged static helpers and presentation/save constants. The
owner imports only content, Chance, Saved, unlock balance and TacticsContext.

Live primitive queries preserve observation timing. Target/preset state changes
before the live action; raid start observes the unspent seal and current kit,
then spends only on success. Research appends after successful Marks debit.
Wave readiness guarantees synchronous reward/statistics delivery; missing
providers disable that tie before mutation. Seal accrual, guaranteed seeded draws,
card/module ordering, spare payouts, live capped raid reward and notes retain
original order. No payout, price, formula, gate, screen or gameplay feature changes.

Saved keys/types and restore order are unchanged, including merge/append behavior,
readable oversized presets and grandfathered card levels. Public collection
queries are detached. Test fixture edits restore a fresh owner and rebind the
stable adapter through World; no production debug setter is introduced. Reforge
keeps the same data. No prestige or mine floor-limit authority moves here.

Six actual pre-change cases cover active, missing, malformed, grandfathered,
raid-spare and bad-history data. All 115 historical whole-save/action/view traces
match, including reload, Reforge and away. Standalone tests use public ports with
missing/refusing providers and inspect callback order, copied views, overflow
counters and tolerant restoration. Initial checks caught one remaining local
Bastion alias and one test-fixture assignment; both were corrected before final
checks. Independent actual-code review approved; reviewer ran no suites.

All 82 required checks (import, 80 suites, startup) passed on official Godot 4.4.1.
[Exact checks and hashes](evidence/tactics-component-checks-2026-12-02.json).
Fresh/progressed phone 1206×2622 (390 logical width) and desktop captures were
inspected outside the repository. Fresh projection was forced below the normal
gate for inspection; normal navigation is unchanged. All runs used temporary
HOME/XDG and synthetic saves. No physical-device test, human pacing study or
multi-day simulation. Software OpenGL emits its existing V-Sync warning.
No push, PR or merge. Stage 2 remains incomplete; persistence and the deferred
Mining/Guardians/prestige boundary remain. No new chains were started.

## Veins extraction

Stage 2 component six, baseline `d143eb2`. The owner now lives in
`components/veins/component.gd` and keeps all stocks, surveys, carvings, per-kind
misses, per-form pity, seen bits, fractions, roll/find counters and transient news
privately. Public scalar/list-value queries and detached views replace direct
reads. Charm is configured through a public method and remains unsaved. Own
encode and tolerant per-field restore preserve all original keys and types.
Reforge keeps everything it kept before; no price, reward, chance or cap changes.

Pure catalog/cost/rarity functions and lookup membership move unchanged to own
`content/veins.gd`. Returned cache/tier arrays are detached. World alone constructs
the owner. It imports only core Saved, Materials/own/drops content and the narrow
stock-payment contract. The existing ladder-access fact supplies its unlock
query; no floor or gate rules are moved. No rock notification means no production,
independently of online/away clock steps. Collection hash streams, form ordering,
pity, fractional yield and news prioritization remain identical.

The old survey directly subtracted bars from the Forge's live array. The real tie
now uses `contracts/stock_payment.gd`: copied cost rows pass to can_pay/pay
Callables, with missing callbacks returning false. World binds the Forge's public
can_take_stock/take_stock methods. Veins checks its own costs and bar availability,
pays bars, then deducts its own veins and marks the survey, preserving original
order. Failed payment leaves its state unchanged. The Forge checks the whole set
before any debit; duplicate rows are aggregated and integer overflow rejected.
This consumes existing bars only and introduces no production bypass. No new
recipe or generic currency/receipt engine is implemented; those remain Stage 3.

Legacy Session orchestrates events/effects and supplies a fresh payment port for
the active Forge, including after Reforge replaces it. UI uses public queries and
that port for affordability. The remaining legacy Forge retains its other API
until its own move. Callback binding creates no owner import cycle or shared
mutable stock. Synchronous simulation introduces no check/payment interleaving.

Focused standalone, architecture, twenty historical save traces, resource-map,
Veins, retuned-save, updated screen-actions and Farm checks passed on official
Godot 4.4.1 (49a5bc7b6). New tests cover missing/refusing providers, payment failure,
stock-set atomicity/overflow, detached arrays, rock/form pity, news, reload and
retention. Four new pre-change saves (survey/pity, absent section, partial corrupt
arrays, grandfathered carvings) match through surveys/carving, production,
Reforge and away time, including news. All earlier traces match. Seed-77 two-cycle
level-30 handoff pacing is byte-identical (15.2 and 7.0 minutes). Independent
actual-code review found no blockers; reviewer did not run suites. Full workflow
passed: import + 64 suites + startup = 66/66.
[Check evidence](evidence/veins-component-checks-2026-12-02.json).

All runs used temporary HOME/XDG; no player saves. Existing action/layout tests
were updated to the public interface. A 1206×2622 Veins view on the 390-wide
logical canvas was captured and visually inspected outside the repo. No physical
device, human pacing playtest or multi-day simulation. Software OpenGL capture
reported a V-Sync warning with no script errors. No push, PR or merge. Next:
venture Wallet, then Finds, Ranks and Goals individually. Final prestige/floor-limit
migration still needs permission; Stage 3 and new chains remain deferred.

## Venture Wallet extraction

Stage 2 component seven, baseline `6475f49`. `components/wallet/component.gd` now
owns the five existing venture currency balances; `content/wallet.gd` contains
their unchanged IDs and saturation ceiling. No currency, screen, price or source
is added. The existing `ventures.wallet` saved map stays in precisely that place,
with canonical string values. World constructs the Wallet and injects its public
interface into the legacy Ventures adapter, whose held/give/spend methods delegate
to it. Jobs no longer debit the live balance dictionary. Existing upgrade/job
payment points remain unchanged and Game.act remains the player action boundary.

The owner has no Session or sibling imports and no independent production clock.
Public views/encode return detached maps; restore owns the original known-key
filter. All balances remain kept through Reforge. A legacy consumer without a
provider sees zero funds, cannot spend and safely disables the income tie. The
standalone owner needs no neighbors. Generic multi-input transactions/receipts
are not implemented here; those remain Stage 3.

The code is the truth for two legacy details: give/encode can retain zero entries,
but restore accepts only positive canonical strings for known IDs; missing or
malformed wallet sections replace balances with an empty map when Ventures is
being restored. These existing semantics are preserved rather than silently
normalizing or merging fields. Valid production grants retain original integer
saturation/arithmetic. Negative or insufficient calls to the new spend boundary
are rejected; all existing content costs are nonnegative.

Focused standalone, architecture, historical save/action, save-file, Ventures,
actions and resource-map checks passed on official Godot 4.4.1 (49a5bc7b6).
Four new pre-change traces (paid jobs/rewards, missing, malformed, unknown/zero
entries) match through spending, collection, Reforge and time away; twenty-four
historical whole-save traces now match in total. Seed-77 two-cycle level-30 handoff
pacing is byte-identical (15.2 and 7.0 minutes). Independent actual-code review
found no blockers; reviewer did not run suites. Full workflow passed:
import + 65 suites + startup = 67/67.
[Check evidence](evidence/wallet-component-checks-2026-12-02.json).

All execution used temporary HOME/XDG; no player saves. No UI source/layout/style
changed in this move, so no new visual capture was performed. No human pacing
playtest, multi-day simulation or physical-device verification. No push, PR or
merge. Next: Finds, then Ranks and Goals individually. Final prestige/floor-limit
migration still needs permission; Stage 3 and new chains remain deferred.
