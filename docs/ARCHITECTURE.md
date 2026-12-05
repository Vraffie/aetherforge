# Proposed technical architecture
Godot 4 typed GDScript. Pin exact engine version after smoke tests. Separate core/ (Amount, RNG, clock), simulation/ (commands, state, scheduler, events), domains/ (mining, industry, bastion, research, collections, prestige), content/ (JSON registry), persistence/ (envelopes and migrations), ui/ and art/ (CanvasItem primitives), tests/ and tools/. Simulation must not depend on scene tree, rendering or wall clock. Commands validate before mutation, events carry stable sequence IDs. Combat fixed 20 Hz; production integer-time event scheduling. Persist domain RNG and canonical state. Evaluate big-number representation with overflow, rounding and replay tests before adoption. Headless runner emits JSON test results. Linux/Android smoke tests; iOS requires macOS and signing. No architecture approval or runtime validation claimed.

## v0.5 contract additions (proposed)
Separate floor unlock/first-clear ledger from repeatable farming; fixed resource tables with independent discovery RNG. Unlimited inventory uses validated arbitrary precision quantities, not unbounded allocation. Equipment stable instance IDs and seeded affixes/socket validation. Bastion run reward ledger and idempotent terminal bonus. Offline 50% production with explicit rounding/remainder and duration cap; no double consumption. Separate trusted server clock for online/ranked state from bounded provisional local clock for offline single-player; never silently promote unverified offline progress to ranked records. Strict all-progression server-time requirement conflicts with optional accounts/offline and needs owner confirmation. Optional cloud account and required online authentication; server validation, privacy and conflict handling before leaderboards. No network dependency for first alpha. Closed-source distribution direction does not authorize changing repository visibility; audit license and existing public exposure first.

## 2026-11-30: one entry point for player actions
Screens read the session. Player actions and the passing of time change it through `simulation/game.gd`: `act(action, args)` for player actions and `step(ticks, run_speed)` for time. Loading and offline catch-up still change it directly. Argument names and types are checked first and ranges by the rules, a refused action changes nothing, and each successful action produces a numbered event listing the currencies, ore and bars lost and gained (`simulation/ledger.gd`). Rules stay in the domains. The caller owns the clock, saving and any random seed. Events are not stored, their numbers restart at each launch, and progress made by time produces none. Details and how to add an action are in `docs/HANDOFF.md`.

## 2026-11-30: save envelope, backups and the simulation clock
The save file is an envelope around the version 7 game state (`persistence/save_envelope.gd`): file format number, content version, save counter, `sim_ticks`, `offline_ticks`, the state as text and a SHA-256 checksum over those values. A file with a wrong checksum or impossible counters is treated as unreadable: it is renamed and never deleted. If the slot or a backup has a newer format, or newer content with a correct checksum, nothing is loaded or renamed, saving is off and the player is told to update. The checksum detects damage only. It is not protection against editing.

`sim_ticks` counts every tick the session has simulated, including `offline_ticks`, the part simulated for time away. Both survive Reforge. They are not wall-clock time and do not include Bastion ticks added by run speed. Games saved before the envelope start both at zero.

A save is written to a temporary file, read back, and moved over the slot. The previous save is first copied to `.bak`. `.bak2` to `.bak5` are older copies spaced by at least 12,000 simulated ticks (ten minutes of play). Opening takes the first readable file in that order, then the files of earlier builds.

Clock rollback is handled by the offline cursor from #26. A trusted server clock, export and import (#7) and saved random streams are not part of this change.

## 2026-11-30: main menu and pinned screens
The bottom bar holds up to three pinned screens and the Main menu button (`ui/nav_bar.gd`). The menu (`ui/menu_page.gd`) lists every screen that is not pinned and is where pins are chosen. Screen ids, titles and pin rules are in `domains/screens.gd`. Pins change only through the `set_pins` action, are saved at once and survive Reforge. `pins` is an optional field of the version 6 state, so the envelope's content number is unchanged. A missing or malformed value never rejects a save: a missing value or one that is not a list gives the default pins, and unknown, repeated and extra ids are dropped. The build before this change loads such a save and drops the pins when it saves again.

Each page is inside a scroll container, so a tall page scrolls instead of pushing the bar off the screen.

## 2026-11-30: unlocks and statistics

`domains/unlocks.gd` derives which screens are open from the session. Unlock
state is not stored, so every rule must stay true once it has been met. The bar
and the menu show a locked screen greyed out, and `ui/main.gd` does not open it.
It is not a rule of the game: `Game.act` does not check it.

`domains/statistics.gd` holds totals that cannot be worked out from the rest of
the state. The session adds to them where amounts are earned, which covers time
passing as well as player actions. They are an optional `stats` field in the
state, with large totals saved as strings. A missing or unreadable value loads as
its default and never rejects a save. The envelope's `FORMAT` and `CONTENT` are
unchanged. A build from before this field opens such a save, and drops the
totals when it next saves.

## 2026-11-30: player level

`domains/player_level.gd` holds the XP table and level costs. The session stores
only `xp`, in hundredths of a point so that a percentage bonus loses nothing, and
works the level out from it. XP is added where a rock breaks, so it covers
automatons and offline catch-up as well as player strikes.

An upgrade track may name the level it needs (`unlock` in
`domains/mining/upgrades.gd`). Below that level its cap is zero. Levels already
owned keep working. The level can fall at a Reforge, so nothing that must stay
open, such as a screen, may depend on it.

`xp` and the upgrade levels `study`, `grease` and `salvage` are optional in the
state, and a missing or unusable value never rejects a save. The envelope's
`CONTENT` is now 2, so an earlier build leaves a newer save alone instead of
dropping the level when it saves. `FORMAT` is unchanged.

## 2026-11-30: geodes

`domains/vault/geodes.gd` keeps counts only: rocks that have had their chance,
rocks since the last find, geodes found and opened, and opens since the last of
the best rarity. Each result is a SHA-256 hash of the session's saved seed, a
stream name and a count, so it is the same on every engine version, after a
reload, and online or offline. The seed is the one that fixes the Heirloom order.
`tests/geodes.gd` pins results for one seed. Changing the hash input, an odd or
the order of rewards changes what existing saves will find.

The optional `geodes` field is in the state. A missing or inconsistent value
starts from nothing and never rejects a save. The envelope's `CONTENT` is now 3.
`FORMAT` is unchanged.

## 2026-11-30: research

`domains/research/research.gd` holds the project table, the finished ids, the
queue and the progress of its first entry. `session.advance()` adds one tick of
work at the start of each tick, so online play and offline catch-up behave the
same in any batch size, and recalculates bonuses when a project finishes. Each
queue entry records the Reforge count at payment, which decides whether
cancelling returns the price.

`Save.offline_limit(session)` replaces the fixed one-hour limit on time away.

The optional `research` field is in the state. It is restored before bonuses are
applied. Anything inconsistent is left out, with whatever depended on it, and
never rejects a save. The envelope's `CONTENT` is now 4. `FORMAT` is unchanged.

## 2026-11-30: market

`domains/market/market.gd` holds the prices, the gear table, Gold, gear levels
and the open contract. The actions `sell_ore`, `buy_gear` and `fill_contract`
go through `Game.act` and save at once. Gear and contract bonuses are applied
last to the finished damage, ore and XP values. Gold is a ledger balance.

The optional `market` field is in the state, with Gold stored as a string like
other large whole numbers. A value that cannot be right is ignored and never
rejects a save. A Reforge replaces the whole object. The envelope's `CONTENT` is
now 5. `FORMAT` is unchanged.

## 2026-11-30: guardians

- `domains/mining/guardians.gd` holds the rules and state. The session advances it
  once a tick, so a fight also runs on offline catch-up ticks.
- `Grid.ceiling` is the deepest floor the dig may reach. The session sets it from
  the guardians and never saves it. The grid does not know about guardians.
- The `challenge_guardian` action saves at once.
- Saves hold an optional `guardians` object (content version 6). On load, every
  guardian above the deepest floor ever reached counts as beaten, so a game from
  before guardians keeps its progress. Bad values never reject a save.
- `ui/guardian_panel.gd` reads the session and sends one signal for the
  `challenge_guardian` action. The mine floor is told how much of its bottom edge
  the panel covers (`bottom_lane`), so no rock sits under it.

## 2026-11-30: Lode and blast kegs

- `domains/mining/lodes.gd` holds Lode, its draws and upgrades;
  `domains/mining/kegs.gd` holds the stored kegs. The session pays Lode where a
  broken rock is counted and refills kegs once a tick.
- Draws use the saved seed with the rock slot and the number of rocks already
  broken in it, so a reload or a change of floor gives the same rocks.
- Actions `throw_keg` and `buy_lode_upgrade`, both saved at once.
- Saves hold optional `lodes` and `kegs` objects (content version 7). Bad values
  are left out and never reject a save.

## 2026-11-30: the Bench and automatic Reforge

- `domains/prestige/bench.gd` holds the Bench levels and the automatic Reforge
  settings, kept in `session.bench`.
- `Reforge.due` joins the settings with the normal Reforge preview. `Game.step`
  then runs the `reforge` action, at most once a step, and returns its result so
  the screen can save at once. Offline catch-up calls the session directly, so it
  cannot reforge.
- Actions `buy_bench` and `set_auto_reforge`, both saved at once.
- Saves hold an optional `bench` object (content version 8). Temper spent on the
  Bench counts in the check that held and spent Temper fit the number of Reforges.

## 2026-11-30: shared UI presentation contract

`ui/main.gd` owns the shell title, contextual resources and persistent navigation.
`ui/design.gd` supplies text roles and shared constructors; `art/theme.gd` supplies
semantic control variants. `ui/adaptive_grid.gd` and `ui/adaptive_row.gd` reflow
content without rebuilding controls. UI views still read the session and request
changes through the existing actions. Disclosure (equipment, material archive,
future discoveries) is view state only. See [UI_DESIGN.md](UI_DESIGN.md) for the
required presentation and review rules. Save schema and unlock rules are unchanged.

## 2026-11-30: Warm Basalt presentation shell

`ui/workshop.tscn` is the default entry point. `ui/workshop.gd` extends the
established main controller and preserves its action/save ownership, page
instances, dialogs and signals. Its hidden original shell is a compatibility
bridge; new presentation lives in `ui/workshop_shell.gd`, and the original
`ui/main.tscn` remains available for the existing controller tests. Native
`art/workshop_mine.gd` replaces only the mine drawing and geometry, retaining
MineFloor's hold, keyboard, hit and motion contracts. This deliberately avoids
a simultaneous rewrite of every secondary page.

`ExcavationSession.strike_damage_at(level)` is a pure projection, shared by
`strike_damage()` and the displayed next-level benefit. Its formula, rounding
and save schema are unchanged. The new shell requests existing actions rather
than changing authoritative state. Saved pins remain intact; Archive uses a
presentation-only primary list so older custom pins cannot strand screens.
Safe areas are converted with the existing Design helper. All new UI design
work follows `docs/UI_DESIGN.md` and the reference kit under `docs/design-kit/`.

## Guardian presentation roster (2026-11-30)

The 90-entry `content/guardian_roster.gd` and cached polygon generator
`art/guardian_portrait.gd` (with `art/guardian_element.gd`) are presentation content. The first ten names match
`Ladder.title`; the remaining entries reserve one encounter every three floors
through floor 270. `Grid.MAX_FLOOR` and `Guardians.COUNT` remain 30 and 10.
No new content number, save field, reward or floor is introduced.

`ui/guardian_screen.gd` displays the session and emits a challenge request.
`ui/main.gd` checks that the shown guardian is the next one before using the
established action. Preparation and armour-cut calculations and the ladder's
permanent unlocks remain authoritative. `ui/orientation.gd` keeps phones in
portrait and lets tablets rotate.

## 2026-12-01: saved automaton travel

`Swarm` owns one route per unit: its random destination, logical origin, travel
ticks and mining wind-up. It samples live unreserved rocks with an independent
Park–Miller stream, sharing a destination only when all remaining rocks are
reserved. Destroying a destination retargets from the unit's current interpolated
position. Reach starts at its chosen rock and spreads to nearby live rocks.

The session advances travel and applies hits on the fixed simulation clock.
No hit occurs during travel. Time away uses these same rules. Floor changes and
Reforge clear routes, preserving owned crew, upgrades, shells and target RNG.
`automata.work` is an optional JSON extension; older or malformed movement data
starts a new route without rejecting owned progress. Envelope content is 15,
so older readers preserve the newer file. State version remains 7.

The renderer receives routes and interpolates between authoritative ticks. It
maps logical five-column positions through its rock anchors and never writes
to the simulation. `tests/automata_walk.gd` checks random coverage, delayed hits,
save continuation, retarget continuity and chunked offline equivalence.

## 2026-12-01: Stage 0 dependency evidence

[Component/resource audit](development/COMPONENT-AUDIT-2026-12-01.md) and
[evidence JSON](development/evidence/resource-map-2026-12-01.json) record literal
script imports and recognized cross-session field access. Imports are currently
acyclic; runtime state callbacks are not isolated components. Jobs/Farm/Research/
Market/Goals/Tactics inspect or mutate other owners via Session. Session owns
cross-effects and scheduling; Save owns broad serialization/restore order.

The audit scanner is a conservative source inspection, not alias analysis or an
enforcement claim. Stage 0 tests graph traversal and resource consistency.
Strict allowed component dependencies and forbidden sibling-field access must be
introduced with the approved Stage 2 extraction, preserving the current schedule,
rounding, saved keys, effect phases, RNG and refund behavior. No dependency or
state ownership is changed in this audit commit.

## 2026-12-01: Stage 1 proposed component contracts and dependencies

The [design and migration table](development/COMPONENT-CHAIN-DESIGN-2026-12-01.md)
is a proposal, not a refactor. Each owner exposes detached views/actions, typed
resource/effect/event/progress ports, tick phases, its own serializer/restore and
Reforge policy. Saved locations remain unchanged. One composition root constructs
and binds owners; Game.act remains the player mutation boundary. No owner receives
Session or a sibling's live state. Existing UI moves to owner projections as each
component is extracted; components are not new screens.

Proposed production dependency allowlist: core imports only core; shared contracts
import core/value schemas; an owner imports core/contracts/its own content and
private rules/shared stable IDs; composition alone imports all owner constructors;
Game imports composition's interface; UI/art consumes detached public views,
Game.act routing and shared presentation helpers; aggregate Save dispatches owner
serializers through composition and uses envelope IO. No owner imports UI, Save,
Game, Session, composition or a sibling implementation. Tools/tests have fixture
exceptions that never apply to production. Stage 2 architecture tests must reject
violations and cycles, reject unknown dynamic component imports, check forbidden
sibling-field access, and run isolated owners against public-port-only stand-ins.
Legacy adapters have an explicit shrinking allowlist at composition only.

Preserve current tick phases, haste exclusions, RNG streams, integer rounding,
refund epochs and offline-vs-online behavior during Stage 2. New multi-input
atomic transaction/receipt features belong to Stage 3; they must not be mixed
into behavior-preserving extraction commits. No save/content/format bump or
change to prestige/guardian/XP/floor/unlock rules is authorized. The pay-anchor
prerequisite is absent on the audited main baseline. Owner decisions and the
mandatory Stage 1 stop are listed in the proposal.
## 2026-12-01: level-based Reforge contract

`Reforge.base_gain/temper_for/next_level` consume current player level, never floor
or lifetime best. The independent `pay_anchor_level` in prestige balance data sets
the slope, not a cap. Maximum save pay uses `PlayerLevel.MAX_LEVEL`, preserving
older levels above today's guardian XP cap. Legacy Temper/Heat ceilings are
explicit historical data. No dependency on `Grid.MAX_FLOOR` determines reward.

Preview fields are `level_pay` and `next_level`; confirmation revision includes
current level. The automatic action takes `level`, while saved Bench `floor`
remains legacy payload and optional `level` holds the new target. Existing saves
retain all prior fields; malformed extension data falls back safely. State version
7, envelope content 15/format 1 remain unchanged. This is an authorized behavior
change with save tests, separate from a future behavior-preserving component move.
See [the implementation evidence](development/LEVEL-REFORGE-2026-12-01.md).

## 2026-12-02: enforced Statistics boundary

The first Stage 2 owner is `components/statistics/component.gd`. Its exact allowed
imports are `core/saved.gd`, `content/statistics.gd` and
`contracts/statistics_frame.gd`. Only `simulation/world.gd` imports its constructor
in production. The frame contract and own content import no owner. Public calls
are income, totals/bests, detached view, cycle facts, encode/restore, Reforge
notification/retention, unlock/actions and a no-op deterministic step.

Legacy adapters awaiting migration: Session (income, clocks, best projections),
Farm/Tactics (public income), Goals (totals), Reforge (pre-reset notification),
Save (existing stats section and settle), UI (detached Session projection). They
may call the public interface; none may access Statistics fields. Other legacy
owners remain unchanged and are not claimed isolated. `tests/component_architecture.gd`
enforces the extracted-owner manifest, constructor boundary, recognized forbidden
state access and acyclic production imports. See [scope and limits](development/COMPONENTS-2026-12-02.md#statistics-extraction).

## 2026-12-02: enforced Chests boundary

`components/chests/component.gd` may import only `core/saved.gd`, `content/chests.gd`
and `content/balance/drops.gd`. Only World imports its constructor in production.
It receives rock notifications, returns reward values and detached counts, and owns
encode/restore plus retention. No sibling owner or Session enters the component.
Legacy Session grants returned rewards in the original order; Guide/Skills/Goals/
Unlocks/Save/UI use public queries or serialization pending their own moves.
The architecture manifest now covers both extracted owners, forbids recognized
raw/reflective/aliased chest access and still checks all production import cycles.
[Compatibility details](development/COMPONENTS-2026-12-02.md#chests-and-sigils-extraction).

## 2026-12-02: enforced Geodes boundary and shared chance math

`components/geodes/component.gd` imports only `core/saved.gd`, `core/chance.gd`,
`content/geodes.gd` and `content/balance/drops.gd`. World alone imports its
constructor. Own content imports core chance math and drops data; core imports
no owner. Legacy Kegs/Lode/Swing/Farm/Finds/Tactics share the stateless core draw
without depending on Geodes. UI consumes content/core odds and public counts;
Session still dispatches rock events and returned rewards pending migration.
Saved types, RNG streams and pity restore are unchanged. Architecture coverage
now includes all three extracted owners. [Details](development/COMPONENTS-2026-12-02.md#geodes-extraction).

## 2026-12-02: enforced Lode boundary

`components/lodes/component.gd` imports only `core/chance.gd`, `core/saved.gd`,
`content/lodes.gd` and `content/balance/drops.gd`; World alone imports its
constructor in production. Own content reads the existing rock-count data from
MineBalance, without importing Mining. Kegs' legacy concrete Lode type dependency
is removed; public bonus calls remain unchanged. Session uses public collection/
effect methods; Completion/UI use detached views. The architecture manifest now
covers four owners and recognized private/aliased/reflective Lode field access.
[Compatibility and proof](development/COMPONENTS-2026-12-02.md#lode-extraction).

## 2026-12-02: Keg effects facts and owned refill state

`components/kegs/component.gd` may import only core Saved/Chance/Large,
`contracts/keg_effects.gd`, own `content/kegs.gd` and drops balance. World alone
imports its constructor and builds detached Lode effect facts. The contract
imports no owner and defaults missing effects to zero. Other legacy capacity
bonuses enter through configure_extra; they are never serialized.

Session supplies primitive floor/target/permission facts and existing ticks, then
orchestrates cross-owner damage in its original order. Save calls owner restore
after Lode and capacity setup; Farm/Jobs use fill/receive after their existing
checks. UI only queries public values. These callers remain legacy pending their
separate moves. The architecture test covers all five owners, constructor/import
restrictions, recognized private access and production cycles.
[Compatibility details](development/COMPONENTS-2026-12-02.md#kegs-extraction).

## 2026-12-02: Veins and the existing-stock payment port

`components/veins/component.gd` imports only `core/saved.gd`, shared Materials, own
Veins/drops content and `contracts/stock_payment.gd`. World alone imports its
constructor. Pure content depends only on Materials/drops and exposes detached
lookup arrays. No component implementation imports another owner.

StockPayment imports no owner and exposes can_pay/pay over copied existing-stock
cost rows. World binds legacy Forge public methods; Forge validates a full set
before debiting, and Veins mutates its own stock only after success. Missing or
refusing providers disable the tie. Ports are transient and unsaved; fresh binding
uses the current Forge after Reforge. This is the existing survey tie only; generic
resource IDs, multi-input recipes and receipts are the Stage 3 resource contract below.

Legacy Session still schedules collection and effects; UI queries detached
projections and affordability. The architecture manifest now covers six owners
and recognized private access plus all production import cycles.
[Save and behavior evidence](development/COMPONENTS-2026-12-02.md#veins-extraction).

## 2026-12-02: enforced venture Wallet boundary

`components/wallet/component.gd` may import only `content/wallet.gd`; only World
imports its constructor in production. World now also constructs the legacy
Ventures adapter with this public provider. Ventures owns no balance dictionary;
its existing held/give/spend/serialization methods delegate to the provider. Jobs
uses the existing facade until its own move. No sibling implementation is imported
by Wallet; projections are detached and its nested saved section remains unchanged.
The architecture manifest covers seven owners and rejects raw venture-wallet
bypasses, while recognizing the literal saved-key ID as data.
[Compatibility details](development/COMPONENTS-2026-12-02.md#venture-wallet-extraction).

## 2026-12-02: Finds, currency capabilities and synchronous effects

`components/finds/component.gd` imports only core Saved/Chance, own Finds content,
existing unlock data and `contracts/currency_port.gd`. Own content imports existing
venture data only. CurrencyPort imports no owner and offers held/give/take through
Callables, with missing/refused operations disabled. World constructs Wallet,
Finds and legacy Ventures, binding the public currency capability and signals.

Goals notifications still precede Finds counts. Each growth/find signal refreshes
legacy combined effects, then Session bonuses synchronously at its original point.
Construction/restore emit no signal. All eight fields retain their existing saved
locations and merge/append/replacement semantics. Legacy Ventures retains the
unmigrated Rank/Jobs/Farm/Goals owners and structured presentation routing; only
Finds' public methods/projections are used for its state. Fixture rebinds also use
World and serializers, preserving the original restore contract.

The architecture suite now restricts support content/contracts and shared chance
imports as well as eight owner entry scripts; unknown contracts fail registration.
It rejects recognized legacy Finds state bypasses and production cycles.
[Ordering and compatibility evidence](development/COMPONENTS-2026-12-02.md#finds-extraction).

## 2026-12-02: Rank facts and existing job-cost capabilities

`components/ranks/component.gd` imports only core Saved, own ranks content,
`contracts/rank_frame.gd` and `contracts/job_costs.gd`. Ranks content adds only
shared venture effect text as a dependency. Both contracts import no owner; World
alone constructs Ranks, snapshots prerequisite facts and binds existing legacy
job check/debit/description callbacks. A successful raise emits effects only after
payment and level increment; restore emits none. Combined effects consume a
detached rank map. New cost types/receipts remain Stage 3.

Legacy Session/Ventures route facts and capabilities through World helpers. The
architecture manifest now covers nine owners and support modules. State guards
mask literals/comments before checking access; import checks use original source.
[Compatibility and verification](development/COMPONENTS-2026-12-02.md#permanent-venture-ranks-extraction).

## 2026-12-02: Goals facts and public action capabilities

`components/goals/component.gd` imports only core Saved/Large, own Goals content,
`contracts/goals_frame.gd` and CurrencyPort. Goals content depends only on shared
venture effect text. World constructs the owner and binds currency grants, history
notes, effect notifications and a current-provider trial-reset action. GoalsFrame
imports no implementation and supplies detached primitive clock/progress/summary
facts; internal metrics are derived from private state. Missing/refused ties do
not mutate state. No bridge or general transaction system is introduced.

The legacy Goals file is a stateless presentation/action adapter; it retains
read-only dependencies on Completion, guardian/ladder metadata and existing balance
content for the existing screens. It holds only its public provider capability.
UI consumes detached state projections. Signals preserve original synchronous
bonus timing; restore emits none. Trial timers and Reforge history keep their
original scheduling. The manifest now enforces ten owners, their allowed support
dependencies and recognized Goals state bypasses, plus production import cycles.
[Save and ordering details](development/COMPONENTS-2026-12-02.md#goals-extraction).

## 2026-12-02: live Job facts and ordered delivery capabilities

`components/jobs/component.gd` imports only core Saved, own Jobs content and
`contracts/job_context.gd`. Jobs content additionally imports shared Rank data
for its unchanged historical restore ceiling. JobContext imports JobCosts and
JobRewards only. JobRewards imports no implementation and preflights reward IDs
and event IDs before the caller mutates stock/payment, then guarantees ordered
synchronous grant/notification calls. General resource transactions are the Stage 3
resource contract below; Jobs use it for atomic payment of Array or extended costs.

World alone imports/constructs Jobs. It supplies live primitive fact queries,
existing payments and reward routing to current providers. Missing sources return
closed/zero facts or reject delivery before mutation. Effects retain the original
venture-refresh → Session-bonus point. No owner holds Session or sibling state.
The legacy Jobs file is a stateless projection/action and old-payment adapter;
Farm calls public work-shortening/spell-rest operations instead of raw timers.
Dictionary costs keep their legacy payment helpers; Array or extended costs use the
shared resource ledger.
UI reads detached projections. All six saved keys and merge restore are preserved.
The architecture manifest covers eleven owners and support modules, rejects
recognized raw/reflective/aliased Jobs state access and production import cycles.
[Ordering and compatibility evidence](development/COMPONENTS-2026-12-02.md#jobs-extraction).

## 2026-12-02: Farm facts, refunds and two effect channels

`components/farm/component.gd` imports only core Saved/Chance, shared Materials,
own Farm content and `contracts/farm_context.gd`. Farm content imports Jobs content
for shared time text only. FarmContext imports JobCosts and no owner; it exposes
live primitive facts, preflighted synchronous ordered refunds and public provision
actions. Missing/refusing payment/refund/flask ties do not consume owned state.
Exact private snapshots handle rollback; tolerant restore is not a transaction.

World alone constructs Farm and its legacy stateless presentation/action adapter.
It binds current providers, the existing cost dictionary, original-tier refunds
and existing Forge/Kegs/Jobs actions. The shared cost preflight now rejects absent
Mining/Forge/wallet dependencies. Stage 3 later adds the shared resource ledger for
multi-input recipes and receipts; no new production recipe is introduced. Signals forwarded by the facade preserve
combined venture refresh for use/pies and direct Session bonus refresh for expiry/
away mode; preference changes and restore emit no additional signal. All ten
saved fields retain their old locations and restore rules; away mode stays transient.

Ventures and UI query detached state/permanent-ore accessors; fixtures rebind public
providers through World. The manifest now covers twelve owners and support modules,
recognized raw/reflective/aliased Farm access and all production import cycles.
Legacy adapters and the remaining Session/provider bridges continue to shrink;
Stage 2 is not complete. [Save, ordering and verification](development/COMPONENTS-2026-12-02.md#farm-extraction).

## 2026-12-02: Market stock/effect facts and atomic debits

`components/market/component.gd` imports only own Market content, shared Materials,
core Saved, existing progression balance and `contracts/market_context.gd`.
Market content imports no owner; MarketContext imports StockPayment only. World
supplies live primitive ore/effect/floor facts and atomic ore/Forge debit ports.
The owner uses no Session or sibling implementation, returns detached state,
and owns its original four-field serializer/restore and reset policy.

World constructs the owner and legacy stateless adapter. Session's existing
Market creation/reset sites delegate to that factory; Reforge changes only its
Market constructor call and Gold projection, leaving prestige rules in place.
UI/Ledger use public balance/level/state queries. Normal action/event/bonus timing
is unchanged; missing/refusing providers disable their tie before mutation.
The manifest now enforces thirteen owners and their support imports, recognized
Market state bypasses and all production import cycles.
[Compatibility and evidence](development/COMPONENTS-2026-12-02.md#market-extraction).

## 2026-12-02: Research gates, known epochs and ordered refunds

`components/research/component.gd` imports only core Saved, own Research content
and `contracts/research_context.gd`. Both support modules import no owner. World
binds existing Ladder gates, the current epoch, bar/Marks check/debit capabilities
and preflighted synchronous refunds to current providers. Start debits before
capturing paid epoch; cancellation validates all required providers before clearing
progress, then preserves reverse per-project bar/Marks/refund/removal order.
Unknown epoch or missing/refusing providers cannot discard current entitlement.

World alone constructs Research and its stateless legacy adapter. The original
Session completion-ID/bonus point and all three saved keys/restore semantics stay
unchanged; no prestige or Bastion rules move. UI/completion/pacing use detached
views. Fixture setup uses public composition/serializers with valid prerequisites.
The manifest now covers fourteen owners/support modules, recognized Research state
bypasses and all production import cycles. Currency separation and new content
remain separate work; generic resource receipts are the Stage 3 contract below.
[Compatibility evidence](development/COMPONENTS-2026-12-02.md#research-extraction).

## 2026-12-02: Level numeric provider

World alone creates `components/level/component.gd`, which imports only
`content/level.gd` and `core/saved.gd`. Level content imports only progression
balance data; the old domain path is a stateless compatibility metadata facade.
The owner exposes total/level/gain, numeric encode/tolerant restore, reset,
unlock/retention queries and a no-op step. Session passes the existing earning
limit as a primitive; the owner has no guardian, Session or prestige dependency.
UI and pacing read numeric totals. Aggregate persistence delegates the same numeric
`xp` field; the sole Reforge edit calls reset where XP was already cleared.
The manifest covers fifteen owners, their allowed support imports, recognized
raw/reflective/aliased XP access and production dependency cycles.
[Evidence](development/COMPONENTS-2026-12-02.md#level-extraction).

## 2026-12-02: Skills entitlement as a primitive

World alone constructs `components/skills/component.gd`, which imports only
`content/skills.gd` (no dependencies). The owner exposes detached owned/encode
arrays, ownership/count/effect queries, available/state/buy with primitive earned
points, tolerant restore with the original rejection result, unlock/retention and
a no-op step. No stored points, Session or sibling imports. The legacy static
facade reads existing entitlement and applies bonuses at the original purchase
point; aggregate persistence delegates the unchanged `tree` key. Reforge does
not change. UI and pacing consume public projections. The manifest covers sixteen
owners, recognized Skills state/alias/reflection bypasses and production cycles.
[Compatibility evidence](development/COMPONENTS-2026-12-02.md#skills-extraction).

## 2026-12-02: Guide primitive observations

World creates Guide and its stateless legacy adapter. The owner imports only
`content/guide.gd` and core Saved. Guide content imports only Drops and Prestige
balance for existing dynamic text; `contracts/guide_frame.gd` imports nothing.
World supplies rocks/caches, first bar, damage, crew, best first wave, Marks and
existing automation flags as primitive facts; absent producers default to unmet.
The owner exposes step/pause queries, update/destination/instruction, pause/finish
actions, encode/restore and unlock/retention/no-op clock queries. It has no Session
or sibling dependency. The old UI refresh/update point stays in place, and Game
routes the same actions through public methods. The saved `guided_start` map and
Reforge behavior are unchanged. Seventeen owners are enforced by
the manifest, with allowed support imports, recognized raw/alias/reflection state
bypasses and production cycles. Navigation is a separate next extraction.
[Evidence](development/COMPONENTS-2026-12-02.md#guide-extraction).

## 2026-12-02: Navigation lists and notifications

World alone constructs `components/navigation/component.gd`. Its only imports are
`content/screens.gd` and `content/ladder.gd`, both dependency-free metadata/pure
validation modules. Domain paths remain compatibility facades. The owner exposes
detached pins/access/fresh projections, entitlement/marker queries, pin/seen actions,
opening notifications, separate tolerant restore points, encode/restore and
unlock/retention/no-op clock queries. No Session or sibling implementation imports.

Existing Ladder guardian queries and earned-before migration stay in place;
notifications receive the same declared opening IDs. Aggregate persistence keeps
all three top-level keys and restores them at the same original points. Session
holds one Navigation provider instead of three arrays. The only prestige edit
updates KEPT.session classification to that provider; pay/reset/floor rules remain
untouched and prestige extraction is still deferred. UI uses public projections
and unchanged Game actions. Eighteen owners/support imports, recognized state/
alias/reflection/legacy bypasses and production cycles are enforced.
[Compatibility evidence](development/COMPONENTS-2026-12-02.md#navigation-extraction).

## 2026-12-02: Automatons state and primitive work step

World alone constructs `components/automata/component.gd`. Allowed imports are
own `content/automata.gd`, existing Automata balance, core RNG and core Saved.
Own content imports only Automata balance; the domain Swarm path is stateless
metadata/static geometry compatibility. Private state includes Cogs/fraction,
count/upgrades, owned/worn shells, clock, persistent routes/RNG and transient hits.
Public numeric/copied queries, purchases, work preparation/step, reward credit,
clock/hit recording, encode/restore and unlock/retention queries expose the owner.

Session preserves its ordered per-unit mining loop and supplies nodes, seed,
interval and effort as primitives. Travel still consumes one tick while wind-up
uses effort. Each unit still reads a fresh interval after earlier effects; the
owner imports no Mining, Session or sibling implementation. Missing producer data
cannot invent a strike. Aggregate save delegates the unchanged section and passes
existing floor/node bounds to tolerant work restore. Cog rewards route through
saturating public credit without changing statistics timing. Reforge's only edit
reads upgrade getters for existing loss text; reset/pay/floor logic stays put.
The unchanged screen unlock query now takes primitive pickaxe damage/Reforges.
Nineteen owners/support imports, recognized state/alias/reflection/legacy bypasses
and production cycles are enforced.
[Evidence](development/COMPONENTS-2026-12-02.md#automatons-extraction).

## 2026-12-02: Forge stock ownership and ore debit capability

World alone constructs `components/forge/component.gd`. Allowed imports are shared
Materials, Progression balance, own `content/forge.gd` and core Saved. Own Forge
content imports nothing; `contracts/ore_stock.gd` imports only StockPayment. The
owner exposes copied stocks/batch, numeric timer/configuration queries, add/check/
take-stock, room/start, alloys, advance, effect configuration, encode/restore and
unlock/retention queries. It imports no Mining, Session or sibling implementation.

World binds the ore snapshot and atomic whole-cost-set debit to current legacy
Mining. Missing/refusing providers cannot consume ore or start a batch. Existing
bar payments use the Forge stock contract. Session keeps bonus composition and
statistics at their original points; Forge owns conversion, timing and validation.
Modern and legacy single-material save decoding delegate without changing keys,
versions or restore order. Reforge changes only a stock projection and its factory
call; pay/reset/floor rules are not extracted.

Order deviation: full Mining also owns floor/deepest/ceiling and can_descend, which
are part of the explicitly reserved final floor-limit checkpoint. Independent
boundary review recommends leaving Mining pending and doing Forge and other
unblocked owners first. No Mining rules or floor-limit state moved. Stage 2 remains
incomplete. Twenty owners/support imports, recognized private/legacy/reflection/
alias bypasses and production cycles are enforced.
[Compatibility evidence](development/COMPONENTS-2026-12-02.md#forge-extraction).

## 2026-12-02: Bastion private combat package

World alone constructs `components/bastion/component.gd`. Its private Model owns
mutable combat/permanent state and its private RunCodec owns run validation.
The public owner imports only these package helpers, own Bastion content, core
Saved and existing Mine balance for the unchanged bar-funded power action. Model
imports only own content. RunCodec imports own schema, private Model metadata and
shared Tactics content. Own combat content imports only Tactics content; schema
content imports nothing. Domain Prototype/RunCodec paths are stateless metadata/
dispatch compatibility. No component imports another component implementation.

Public numeric/copied queries, original actions, Marks credit/debit, raid credit,
effect/loadout configuration, bar-funded power payment and saved-section methods
replace every production state access. Session keeps phase/event/statistics order;
legacy Tactics uses only these public operations. Save wallet/defense/run restore
points remain identical. Reforge only reads the existing first-wave gate through
a public projection; no prestige or mine floor-limit rules move.

White-box combat fixtures belong to `components/bastion/testing.gd`. Only root
suites through tests/component_fixture use its patch/phase API; it exposes no model
or live collection. Production imports of this harness fail architecture tests.
All imports of private Model/RunCodec outside the owning package also fail, and
negative fixtures prove both restrictions. A public standalone suite, historical
whole-save traces and pacing provide external evidence independently of this
harness. The manifest recognizes private support modules separately from the
21 owners; unknown component modules still fail. Dynamic import checks distinguish
real load/preload from the public reload query. Copied query results are not
mistaken for aliases to an owner.

Guardians is deferred with Mining: its beaten/ceiling and legacy floor-migration
authority belong to the reserved final checkpoint. Next: Tactics and aggregate
persistence, then the explicit floor-limit/prestige checkpoint. Stage 2 remains
incomplete. [Evidence](development/COMPONENTS-2026-12-02.md#bastion-extraction).

## 2026-12-02: Tactics primitive context

World constructs the private Tactics owner and its stateless legacy adapter.
Allowed owner imports are own Tactics content, Chance, Saved, unlock balance and
TacticsContext. The context imports only immutable Bastion content for absent-
provider presentation defaults; content remains acyclic. It exposes live primitive
observations, Marks debit, guaranteed synchronous reward delivery after readiness,
and target/perk/raid actions. No owner imports Session or another implementation.

Target and preset assignment precede the live targeting callback; raid start sees
the existing seal and current kit before success spends the seal. Missing reward
readiness returns before any wave mutation. Paid research appends only after
successful debit. All public collections are detached. Save restoration retains
its existing merges, appends, oversized readable presets and grandfathered cards.
Root fixtures restore a fresh owner and rebind its legacy adapter through World.
Architecture checks cover 22 owners, private/raw access and alias bypasses.
[Evidence](development/COMPONENTS-2026-12-02.md#tactics-extraction).

## 2026-12-02: Guardians and remaining migration authorization

The owner's newer instruction to continue without asking supersedes the earlier
reserved approval checkpoint for behavior-identical Stage 2 ownership moves.
It does not authorize Stage 3 features or gameplay changes. Persistence still
contains Mining/Prestige restore logic; finish those serializers first, then move
the aggregate codec/IO and away coordinator. Guardians moves before Mining to
remove their implementation dependency safely. Stage 2 remains incomplete.

World alone constructs the private Guardians owner and its stateless legacy
adapter. Allowed imports are own guardian content/balance, shared immutable Mine
health metadata/material IDs, Large, Saved and GuardianFrame. Guardian content
imports shared Mine/material/balance data only; Mine content imports Mine balance.
GuardianFrame imports nothing. Grid's static curve functions are compatibility
wrappers around that same shared metadata. Guardian health still uses the base
curve; rock overrides/percentage remain separate.

Combat consumes primitive strike/interval/depth and Bench/Farm bonus facts. World
preflights required providers before deriving them; an absent producer suspends
the tie before fight mutation. Session still awards existing rewards and screen
openings at the original defeat phase. Public queries and armour configuration
replace production field access. Restore retains partial readable fields and
legacy passed-by migration even when unreadable damage reports failure. Owner
fixtures restore a fresh provider/rebind the legacy facade; no debug setter added.
Architecture checks cover 23 owners, dependencies, private/raw access and aliases.
[Evidence](development/COMPONENTS-2026-12-02.md#guardians-extraction).

## 2026-12-02: Mining ownership and live per-hit contracts

World constructs Mining. The owner imports own Mine/upgrade/swing content and
balance, shared Material IDs, Large/Saved and MiningContext only. Mine metadata
also reads the existing Farm critical multiplier; no component implementation is
imported. Upgrade content imports Material IDs/upgrade balance; swing content
imports Chance/Mine balance. Legacy Grid/Upgrades/Swing paths are metadata facades.

MiningContext supplies live primitive effects/gates/stock, Farm rolls/ore filters,
atomic stock/Marks payment, goal restriction and synchronous hit/respawn callbacks.
World composes existing chest/drop/XP/stat/venture effects immediately after each
accepted hit. Later splash hits see any resulting changes. Readiness preflights
all producers used by reward/effect callbacks before mutation; purchases additionally
require payment and effect-rebuild callbacks. Missing ties cannot debit bars first.

The owner owns Grid state and formerly Session-held damage, tool levels, critical
stream, auto entitlement/on/timer and refill timer. Detached queries, semantic
configuration/actions and aggregate ore-cost operations replace all production
state access. The ore aggregation is the former Forge payment validation moved
behind the provider, not Stage 3 crafting or a new receipt system. Flat saved keys
and restoration fragments remain at the original codec phases. Grid-only Reforge
reset keeps owner identity; damage, timers and transient levels reset at their old
later points, retaining critical counts, automation and Workshop levels.

Synthetic edge fixtures use the Mining package's test-only patch/path/edit API.
Production imports fail architecture checks, as do recognized private/raw/alias
accesses. The manifest covers 24 owners and private support modules. The Guardian
adapter skips snapshot construction only when both fight and cooldown are zero;
that original tick has no mutation. Remaining Session state is Prestige/Bench/
Heirlooms and monotonic simulation clocks; aggregate persistence/away composition
remains pending. Stage 2 is incomplete.
[Evidence](development/COMPONENTS-2026-12-02.md#mining-extraction).

## 2026-12-02: Bench separate from Prestige

The proposed Prestige/Heirlooms/Bench group is refined into separate Bench and
Prestige owners so each system owns its state and can run alone. World constructs
Bench; allowed imports are own Bench content, Prestige balance, Saved and the
existing CurrencyPort. Content imports Prestige balance and immutable Level
metadata. The legacy Bench path exposes stateless metadata. Production uses
copied levels/scalar queries, existing actions and record_reforge(now).

Purchases preflight price, live held Temper and the supplied existing gate, then
debit before incrementing. No bonus refresh is added. World temporarily binds the
Temper port to legacy Prestige state; the subsequent Prestige extraction replaces
that binding. Missing gate providers disable purchases. The same bench save block
retains tolerant merges, legacy floor fallback, optional explicit level target,
wait rounding and permissive noncanonical timestamp acceptance. Reforge changes
only its since write to the public operation at the original point.

Synthetic Bench setup stays in its package-owned test harness, forbidden to
production. Architecture checks cover 25 owners and recognized alias/private
bypasses. [Evidence](development/COMPONENTS-2026-12-02.md#bench-extraction).

## 2026-12-02: Prestige and ordered reset composition

World constructs Prestige. Allowed owner imports are own Reforge/Heirloom content,
shared Bench presentation/Level metadata through content, Prestige/Automata/unlock
balance, Saved and PrestigeContext. Heirloom content imports Saved/Prestige balance;
Reforge content imports Level, Heirlooms, Bench and Prestige/Automata balance only.
The old domain paths are stateless metadata and Session dispatch adapters. No
owner imports Session, World, Save, UI or another component implementation.

Private Temper/count/ownership/seed state replaces five Session fields. Public
copies/scalar queries, purchase/seed actions, Temper debit, unlock query and own
flat serializer/restore expose one interface. Bench's existing CurrencyPort now
binds to that debit. Context supplies primitive live gate, level, stock/loss and
Bench facts plus guaranteed synchronous effects/reset/Bench-restore callbacks.
Readiness covers all callback producers before paying or resetting. A missing
seed/epoch producer disables dependent ports, including already-bound Tactics
wave ports, without mutating progress or cancelling/refunding paid research.

Apply commits Temper/count before World performs the exact existing sequence:
statistics, Goals, Grid/Forge/Market resets, pickaxe damage, Bench wait, guardian
stop, XP/refill/crew/automatic clocks and transient levels, then bonus rebuild.
Queue epoch reads remain live. All five revision fields remain, including held
Temper; the old contrary comment was corrected without changing behavior.

Restore preserves Heat, early modern seed assignment before Bench/budget checks,
Great ownership dropping and its lower-bound exception, then final assignment.
Unavailable foreign Bench restoration refuses before touching seed. Flat keys,
types and version stay identical. Pure RNG uses the same engine generator and
seed formula. Production cannot import the package test harness; recognized
private/raw/alias bypasses fail architecture checks across 26 owners.
[Evidence](development/COMPONENTS-2026-12-02.md#prestige-extraction).

## 2026-12-02: Clock and missing time-provider boundaries

World constructs Clock, whose owner has no imports. Private total/away counters
expose scalar queries, nonnegative advancement, away credit, detached view and
canonical string serialization/tolerant restore. There is no new counter cap.
World binds time facts into existing contexts; components never access Clock via
Session. Persistence still owns UTC cursors and restores envelope counters after
aggregate restoration, with no additional Statistics settlement.

Missing Clock disables tick actions, timed Goals/Tactics, automatic-Reforge due
queries and saving/catch-up before consuming budgets or advancing UTC cursors.
Read-only projections use safe empty time facts. Reforge keeps Clock. Package-only
fixtures remain forbidden in production; architecture checks cover 27 owners.
Completion projection, preferences, persistence and final shared coordination are
still pending. [Evidence](development/COMPONENTS-2026-12-02.md#clock-extraction).

## 2026-12-02: Device preferences boundary

World alone constructs Preferences. The owner imports content/preferences only;
that metadata imports nothing. Its persisted state is the separate device file,
with no gameplay cache. Public read/write and pure encode/restore expose existing
JSON, matching-type filtering, unknown-key write preservation and file-size budget.
The legacy persistence path forwards through World. Reforge and game time have
no operation on device state. Device display choices retain their existing UI
path; gameplay actions still use Game.act. There are 28 declared owners.
No UI source, saved screen ID or save-slot schema changes.
[Evidence](development/COMPONENTS-2026-12-02.md#preferences-extraction).

## 2026-12-02: Completion as a pure projection

World creates Completion on demand and supplies detached primitive facts from
public providers: progress counts, copied levels/holdings and unlocked tier. An
absent neighbor supplies zero/empty facts. Completion imports own completion
metadata only; that metadata imports immutable Mine/Guardians/upgrade/research/
skill/automata/Bastion/Heirloom/Bench/Goal/venture tables and existing balance data.
The architecture manifest lists each exact dependency. No implementation cycle.

The legacy Completion facade imports formatting metadata only and forwards areas
through Session.completion_areas to World. This keeps World→legacy Goals→Completion
acyclic without caching a Session in the projection. The 17-area order, cap and
integer averaging are unchanged. This derived owner has no persistent section,
tick or Reforge mutation; encode is empty and optional restoration is ignored.
There are 29 declared owners. Shared orchestration and aggregate persistence
remain pending. [Evidence](development/COMPONENTS-2026-12-02.md#completion-extraction).

## 2026-12-02: Persistence and transient aggregate contracts

World constructs Persistence. Allowed imports are own persistence metadata,
shared pure save-envelope metadata and SaveContext. Persistence metadata imports
immutable Bastion metadata for its existing record bound; Envelope and SaveContext
import nothing. The owner privately holds revision and accounted-until. Public
queries, monotonic cursor acknowledgement, tolerant metadata restore and IO/away
operations expose that state. Existing on-disk keys, types and versions are kept.
The metadata view is not another disk section; revision remains in the envelope
and the live UTC cursor remains launch-local. Reforge keeps both.

SaveContext is supplied per operation. It offers a primitive snapshot, aggregate
restore, opaque record clock restoration/query, live clock/offline-limit facts,
away enter/leave, fixed-tick advance/credit and file copy/move capabilities.
Only World interprets the opaque loaded payload; owner and contract traversal of
.session fails an architecture negative test. No callbacks are retained by the IO
owner across Reforge/provider replacement. Legacy Save exposes compatibility
methods and forwards its virtual copy/move hooks, preserving existing failure
fixtures and callers. UI acknowledges UTC through a public action, not field writes.

World dispatches the exact original flat serializer/restore order through public
owner APIs. A supplied Session factory avoids a constructor import cycle. Stats
settle still occurs before envelope counters override Clock; no second settlement.
Absent live providers suspend saving/catch-up before consuming budget/cursor.
An already failed normal write still advances its cursor and keeps revision as
before. Backup and recovery precedence/order remain unchanged.

Architecture checks cover 30 owners, dependencies/cycles, production harness
imports, private metadata/reflection/recognized aliases and opaque record access.
Session phase/effects coordination, Ventures aggregation and shared unlock
predicates still need final consolidation. Stage 2 remains incomplete.
[Evidence](development/COMPONENTS-2026-12-02.md#persistence-extraction).

## 2026-12-02: Stage 2 final composition and allowed dependencies

The active game now has 30 declared components, including the stateless Completion
projection and device-file Preferences owner. World is the sole constructor and
connection point. Session holds provider handles and one-way forwarding methods;
an architecture test rejects orchestration in those methods. Game retains command
validation, action sequence/save-request bookkeeping and foreground command/event
dispatch. It invokes public composition interfaces and does not own domain stocks.
UI/art retain presentation and Game.act routing; saved screen IDs stay unchanged.

World now contains the original fixed phase order, guardian/cache/geode/crew/
Bastion reward dispatch and effect rebuild. The move preserves each arithmetic
expression, rounding boundary and callback phase. Haste still repeats only early
and late world phases; Clock/jobs/guardians/Goals/Farm run once. Foreground Game
still adds Bastion and at most one automatic-Reforge action in the original order;
away bypasses foreground actions. No scheduler or gameplay-clock redesign.

Ventures is a presentation/wiring facade. Its effect cache is a derived Dictionary
in World, recomputed at the original provider-change/changed/restore points. Public
source capabilities expose provider interfaces, never their state. Injected weak
callbacks avoid a facade self-cycle. Goals still receives an event before Finds;
Finds/wallet/ranks/jobs/Farm restore before cached effects, then Goals restores.
Temporary meal/spell ore shares the original cap; existing combined bonuses retain
all previous integer arithmetic. Missing effect providers suspend rebuilds before
partial derived writes. No new generic effect/event registry or production loop.

Shared legacy Job cost adapters and Skills/Ladder/Unlock predicates forward through
Session to World. Existing job cost checking/pay ordering is preserved; Stage 3
atomic multi-input receipts are not implemented. The checked cost port still
preflights current providers, including after binding. A missing producer refuses
before debit. The legacy static APIs remain usable by existing UI/tools/tests.

Allowed owner imports are exhaustive below; package-private Bastion support is
available only within its package. No owner imports Session, World, UI, Save, Game
or a sibling implementation. Immutable content, core helpers and primitive
contracts are the only shared dependencies. Support-module imports are explicitly
listed in the SUPPORT manifest in tests/component_architecture.gd and validated
alongside this owner list; dated boundary sections above describe those contracts.

| Owner | Allowed imports |
|---|---|
| `components/persistence/component.gd` | `content/persistence.gd`, `content/save_envelope.gd`, `contracts/save_context.gd` |
| `components/completion/component.gd` | `content/completion.gd` |
| `components/preferences/component.gd` | `content/preferences.gd` |
| `components/clock/component.gd` | None |
| `components/prestige/component.gd` | `content/reforge.gd`, `content/heirlooms.gd`, `content/bench.gd`, `content/balance/prestige.gd`, `content/balance/automata.gd`, `content/balance/unlocks.gd`, `core/saved.gd`, `contracts/prestige_context.gd` |
| `components/bench/component.gd` | `content/bench.gd`, `contracts/currency_port.gd`, `core/saved.gd`, `content/balance/prestige.gd` |
| `components/mining/component.gd` | `content/materials.gd`, `content/mine.gd`, `content/mining_upgrades.gd`, `content/mining_swing.gd`, `content/balance/upgrades.gd`, `core/large.gd`, `core/saved.gd`, `contracts/mining_context.gd`, `content/balance/mine.gd`, `content/region_gates.gd` |
| `components/guardians/component.gd` | `content/mine.gd`, `content/guardians.gd`, `contracts/guardian_frame.gd`, `content/materials.gd`, `core/large.gd`, `core/saved.gd`, `content/balance/guardians.gd`, `content/region_gates.gd` |
| `components/tactics/component.gd` | `content/tactics.gd`, `core/chance.gd`, `core/saved.gd`, `contracts/tactics_context.gd`, `content/balance/unlocks.gd` |
| `components/bastion/component.gd` | `components/bastion/model.gd`, `components/bastion/run_codec.gd`, `content/bastion.gd`, `core/saved.gd`, `content/balance/mine.gd` |
| `components/forge/component.gd` | `content/materials.gd`, `content/balance/progression.gd`, `content/forge.gd`, `core/saved.gd` |
| `components/automata/component.gd` | `content/automata.gd`, `content/balance/automata.gd`, `core/rng.gd`, `core/saved.gd` |
| `components/navigation/component.gd` | `content/screens.gd`, `content/ladder.gd` |
| `components/guide/component.gd` | `content/guide.gd`, `core/saved.gd` |
| `components/skills/component.gd` | `content/skills.gd` |
| `components/level/component.gd` | `content/level.gd`, `core/saved.gd` |
| `components/research/component.gd` | `content/research.gd`, `core/saved.gd`, `contracts/research_context.gd` |
| `components/market/component.gd` | `content/market.gd`, `content/materials.gd`, `core/saved.gd`, `content/balance/progression.gd`, `contracts/market_context.gd` |
| `components/farm/component.gd` | `content/farm.gd`, `core/chance.gd`, `content/materials.gd`, `core/saved.gd`, `contracts/farm_context.gd`, `contracts/resource_ledger.gd`, `contracts/resource_lane.gd` |
| `components/jobs/component.gd` | `content/jobs.gd`, `core/saved.gd`, `contracts/job_context.gd` |
| `components/goals/component.gd` | `content/goals.gd`, `core/saved.gd`, `core/large.gd`, `contracts/goals_frame.gd`, `contracts/currency_port.gd` |
| `components/statistics/component.gd` | `core/saved.gd`, `content/statistics.gd`, `contracts/statistics_frame.gd` |
| `components/ranks/component.gd` | `core/saved.gd`, `content/ranks.gd`, `contracts/job_costs.gd`, `contracts/rank_frame.gd` |
| `components/finds/component.gd` | `core/saved.gd`, `core/chance.gd`, `contracts/currency_port.gd`, `content/finds.gd`, `content/balance/unlocks.gd` |
| `components/wallet/component.gd` | `content/wallet.gd` |
| `components/veins/component.gd` | `core/saved.gd`, `content/materials.gd`, `content/veins.gd`, `content/balance/drops.gd`, `contracts/stock_payment.gd` |
| `components/regions/component.gd` | `core/saved.gd`, `content/region_gates.gd` |
| `components/kegs/component.gd` | `core/saved.gd`, `core/chance.gd`, `core/large.gd`, `contracts/keg_effects.gd`, `content/kegs.gd`, `content/balance/drops.gd` |
| `components/lodes/component.gd` | `core/saved.gd`, `core/chance.gd`, `content/lodes.gd`, `content/balance/drops.gd` |
| `components/geodes/component.gd` | `core/saved.gd`, `core/chance.gd`, `content/geodes.gd`, `content/balance/drops.gd` |
| `components/chests/component.gd` | `core/saved.gd`, `content/chests.gd`, `content/balance/drops.gd` |

Production package testing helpers are forbidden. Private/raw state, recognized
aliases/reflection and opaque save-payload traversal have negative fixtures.
Unknown dynamic reflection cannot be completely proven by a static scanner;
standalone capability tests and runtime ownership validation complement it. Every
active component has public save/restore or an explicitly stateless projection;
all original aggregate keys/types remain. Own time/Reforge operations and missing
neighbor behavior are covered by the owner suites.

Dormant simulation/state.gd, simulation/scheduler.gd, simulation/commands.gd and
domains/mining/state.gd are test-only architectural spikes, not active gameplay owners.
They remain covered by their existing suites and excluded from the live-owner
inventory. Content registries are immutable metadata; legacy UI projections and
Game launch bookkeeping do not create extra stock owners.

The final Stage 2 report records exact execution, historical snapshots and remaining
limits. Stage 3 and the separately queued currency/bridge feature remain gated
behind this Stage 2 handoff. No feature work is included here.
[Final report](development/COMPONENT-STAGE2-2026-12-02.md).

## 2026-12-04: Kept openings

The navigation owner also holds the kept list of opened screen and ladder ids,
with a tolerant restore that drops unknown and repeated ids. World reads it in
`screen_open`, `ladder_has` and `venture_unlocked`, and writes the optional
`opened` key. Its dependencies are unchanged.

## Stage 3 resource contract

`contracts/resource_ledger.gd` is the single payment engine for Jobs and the Farm
bench; it works over narrow `contracts/resource_lane.gd` ports and owns no stock,
recipe, price or clock. World builds the lanes from the existing owners (Mining ore,
Forge bars/alloys, Wallet currencies, Automata Cogs, Farm crops and stocked items)
and injects the ledger; components never reach each other through Session, and the
Forge stays the only ore-to-bar action. Ids are `ore`, `ore:N`, `barN`, `cogs`,
`crop:ID`, `item:ID` or a wallet currency name. Payment aggregates repeated ids,
checks every line, then takes with rollback; a refused call changes nothing.

The Farm queue entry may carry an optional `paid` receipt (ids, amounts, epoch and
per-input retention, amounts as canonical strings). Refunds read the receipt, not
current prices: kept inputs return once, inputs a Reforge reset never return, and a
refund that cannot be paid in full changes nothing and keeps the receipt. Legacy
entries without `paid` keep the old refund. No saved key, version (7), envelope (1)
or content (15) changes. A missing or damaged receipt cancels as plain work, and a
tampered save can inflate its amounts; both are accepted trade-offs recorded in the
report. Currency separation and the Bastion bridge are untouched.
[Stage 3 report](development/COMPONENT-STAGE3-2026-12-02.md).

## 2026-12-04: Bastion tiers 11 to 20 behind guardian ranks

`content/bastion.gd` keeps two bounds. `MAX_TIER` (20) is every tier whose rules,
records and saves exist; restore and the record arrays size to it. `OPEN_TIERS`
(10) is what a game with no guardian rank may play. `open_tiers_for(rank)` opens
two more per rank, clamped to 10..20, and each tier still needs wave 25 on the one
below. World pushes the rank in `session_apply_bonuses` and again after a guardian
win through `configure_rank`; the open count is derived, never saved, so Reforge
(which keeps the rank) and old saves need no migration. Tiers past ten pay the wave
10 and 50 Marks milestones times `tier * (5 + tier) / 5`, and roll the tier-gated
`marksman` threat, appended last so earlier spawn rolls do not move. No saved key,
version or envelope changes.

## 2026-12-05: Unlock registry

`content/unlocks/registry.gd` lists every permanent unlockable as one row,
`{id, region, family, kind, max, gate, live}`, read from the tables that already
define it (workshop tracks, Lode, Bastion workshop and tiers, Heirlooms, bench,
finds, ranks, automata, goals, tactics, farm, research, skills, guardians, and
the Hollow's region-gate tables). A point is one level kept for good; the target
across nine regions is `TARGET` (10,000). Ids are made by rule as
`region.family.row`, never from a list position, so later rows can be added
without moving earlier ones. Region rows whose tables exist but that nothing
plays yet are `live = false`: they count towards the target, not towards what
can be had now. The registry reads only; it saves nothing and changes no rule.
`tests/unlock_registry.gd` checks the row shape, gate kinds and ranges, and that
every entry of every source table is a row.

Owned points: `World.unlock_levels(s)` maps every row id to the level the
session holds, read only from kept state (workshop, Lode, Bastion workshop and
open tier, Heirlooms, bench, finds, ranks, automata, goals, tactics cards,
modules, drills, earned powers and rings, farm entries the deepest floor has
opened, research, skills, guardians). `Registry.owned(rows, levels)` sums them,
holding each level between 0 and the row's max. `Session.unlock_points()` gives
`{owned, live, total, target}`, and the completion screen shows it as "Unlock
points: N of 10,000". Nothing new is saved, so old saves load unchanged and a
Reforge never lowers the count. Run perks are left out: they last one run.
The pacing tool's `days` mode prints `unlock_points` (owned) in each day's
`end_of` row.

## 2026-12-05: auto-carve (Heirloom tier II action)

The tier II Heirloom `chisel` (kind `carve`) adds an action instead of a
percentage. Owning it shows a switch on the Reforge page; the switch is the
action `set_auto_carve` and is off by default. While it is on,
`session.advance()` calls `veins.auto_tick(interval)` each tick: every
`Heirlooms.carve_interval(level)` ticks (30 s at level 1, 1.2 s less per level,
12 s at level 15) the cheapest vein kind the held stock can pay for is carved.
It never takes the veins a survey not yet made still needs (`veins.kept_back(kind)`: 15 of the ore before it, 10 of each part of an alloy), so it cannot strand a survey; carving by hand may still take them. When the wait is over and no kind can be paid, it tries again every tick. The prestige component saves `auto_carve` only when
it is on, so older saves load with it off. Coarse offline catch-up asks the
veins component whether it is quiet and skips its wait in one step, so a long
time away gives the same carvings as tick by tick unless stock runs out in the
middle of a coarse step.

## 2026-12-05: keg auto-throw (Heirloom tier IV action)

The tier IV Heirloom `fuse` (kind `throw`) works like the chisel: owning it
shows a switch on the Reforge page (action `set_auto_throw`, off by default,
saved as `auto_throw` only when on). While it is on, `session.advance()` throws
a keg at the end of any tick on which the keg store is full and a throw is
allowed, so refill time is never lost. Its levels add 10% keg damage each
through `prestige.tier_percent("throw")`, applied last in `keg_damage()` and
exactly neutral at level 0. Coarse catch-up stops one tick before the store
fills (`kegs.until_full()`), so it throws as often as tick-by-tick play.

## 2026-12-05: Regions

`components/regions/component.gd` imports only `core/saved.gd` and
`content/region_gates.gd`. It keeps how many regions are open, which Works are
done (a Work latches once done), and per region the counted clears, Reforges and
the ore and bar totals at the moment it opened. It reads no other owner: World
passes plain facts (ore, bars, deepest floor, guardians beaten, best Bastion
waves) to `evaluate` and `progress`. World alone constructs it. Reforge keeps it.
A save with no `regions` block derives the Hollow counts from the prestige
count and best floor, and the block is written only when it differs from a
fresh start.

