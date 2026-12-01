# Stage 0: live resources and coupling — 2026-12-01

Baseline: `b24b937` (main, after PR #46). This audit changes no gameplay,
prices, floors, unlocks, saved keys, save versions or UI. The separate unfinished
mixed-ore work is outside this branch. The live build has **30 floors and ten
materials, one material per three floors**, state version 7, envelope content 15.
`FLOORS_250.md` is a proposal and disagrees with those live limits; it is not
implemented by this task. Historical design sections are not the current rules.

## Reproduce and inspect

`python3 tools/resource_map.py json out.json --godot <engine>` or the same command
with `markdown`. The wrapper uses a temporary HOME and every XDG directory, reads
no player save, and emits only the requested report. The audit itself is native
GDScript and imports the live content and price functions. No external package.

The [complete resource index](RESOURCE-MAP-2026-12-01.md) and
[machine-readable evidence](evidence/resource-map-2026-12-01.json) list every
mapped stock, source, use, clock and Reforge disposition. The JSON also includes
literal import edges and cross-state access evidence with repository-relative
file names and line numbers. Re-run it after content changes; the checked-in
report is a dated snapshot, not a runtime registry.

Scope is economic stocks/claimables, earned equipment/find levels and derived
spendable entitlements: ores, bars/alloys, wallets, Cogs, Marks, Temper, Gold, XP,
kegs, Lode, vein stocks, crops, provisions, ready jobs, geodes, caches/coffers,
skill points, sigils, tactic cards/modules, raid seals and run Charge. Upgrade
levels, effect totals, unlock flags, progress counters and perk offers are
non-transferable endpoints/state rather than additional currencies. Their costs
and uses are represented by operations; this does not propose new resources.

Table recipes have exact base quantities and durations. Explicit rule-only edges
are **presence edges**, tagged `amount_mode`, with formula/evidence anchors;
a value of one in such an edge means a connection, not a quoted payout. Selectors
are `one_of` alternatives, never a request for every tier. Alternative cache and
geode outputs are identified in the notes. Event-dependent production has no
invented ETA. Fixed clocks are game ticks: 20 per active second, 10 per credited
second away, before applicable modifiers. Sources can be locked or exhausted;
existence is not proof that a particular player can currently access one.

## Problems found

| Problem | Live evidence | Consequence |
|---|---|---|
| Fragments have only 60 lifetime spending | `content/ranks.gd:study_skill`, five levels at 4 × next level | Old gallery/descent keep paying a stock with no use after the rank is complete. |
| Cogs have only finite retained purchases | `swarm.gd:buy_automaton,upgrade,buy_shell`; automata balance | Four units, three capped tracks and four shells eventually exhaust demand. |
| Lode and vein stocks have capped retained sinks | Lode upgrades; fourteen vein surveys/carvings | Discovery continues after completion. |
| Shards, Marks and Temper also have finite retained sinks | Find/rank limits; Bastion/tactics/research; prestige shops | Sources can outlast the shop. “Unbounded” find level uses a defensive one-million-level limit. |
| Generic ore costs chase deepest ore | `jobs.gd:_held,pay`; farm planting uses Jobs payment | They do not deliberately demand early ores in late play. |
| Alloys mainly fund finite retained upgrades | Workshop/research/vein surveys | Long stretches without Reforge have little alloy demand. |
| Some early bars already have recurring uses | Farm consumables explicitly spend bars 0–4 | Preserve these ties; adding replacements would crowd the early game. |
| Crew achievement is unreachable for a new save | `feat_crew` requires 5; `Swarm.MAX_COUNT` is 4 | Reported, not fixed in this audit. |

The generated report enumerates all resources with only one declared source
mechanism and all without repeatable or long-running uses. A single source is a
fragility signal, not necessarily a defect: an alloy intentionally has one Forge
recipe; a provision intentionally has one bench recipe. Passive equipment use
is classified as long-running, not as consuming its ownership. No mapped resource
has zero sources or zero uses; the new suite fails either condition and rejects
unknown resource IDs in recipes, including deliberate negative fixtures.

## Existing exceptions to Forge-only bars

These three existing jobs pay bars and remain unchanged:

| Job | Input | Base output | Active clock |
|---|---|---|---|
| Heavy crate (`crate`) | Free stock fill | 8 deepest-tier bars, 40 floor-scaled Cogs, 3 fuel | 2 hours |
| Long foundry (`foundry`) | 600 deepest-tier ore | 60 deepest-tier bars | 1 hour |
| Gallery survey (`survey`) | 2 scrip, two companions | 12 bars, 3 fuel, 4 scrip before team bonus | 1 hour, shared team |

There is also an existing indirect route: Assembler spends 100 ore + 1 scrip for
a keg; equipped Slag filling creates bars on a throw. Free keg refills can feed
that effect too. Caches, geodes, guardians and Bastion milestones award bars.
These are live exceptions to a literal Forge-only rule. **No new chain may
introduce another bypass.** Stage 2 must preserve the exceptions; changing an
existing one requires a separate product decision. New bar inputs must consume
already forged or already owned bars; no job accepts raw ore and grants bars.

## Clocks, retention and cancellation

- Forge converts an entire manually started batch in the time of one bar (base
  60 ticks), not one bar every three seconds. Alloys are an instant Forge action.
- Jobs range from 90-second casts through 2.5-minute kiln work, 15-minute parcels,
  one-hour survey/foundry and three-hour descents. Stock timers run independently;
  team/dig/spell pools serialize their own jobs. Outputs wait for collection.
- Basic fuel already exists: the kiln pays one per 2.5 minutes for 80 deepest ore;
  Stoke spends three for five minutes of +50% automaton damage. Shell ranks also
  spend it. The refined tier must keep this intact.
- Jobs support deepest-ore aliases, specific `barN` and venture wallets as inputs.
  Cogs and crops are not supported job inputs today. Jobs has no cancellation API.
- Jobs resolve cost ore at payment, but generic ore/bar rewards at collection.
  Cogs/XP rewards are floor-scaled. Stage 2 must preserve those resolution points.
- Five crops grow in 3–18 minutes before lamps. Ripe plots wait and never auto
  harvest/replant. Farm bench capacity is 1–3 serial queue entries, not parallel
  burners. Its 18 consumables already join multiple crops and sometimes bars.
- Farm and Research refunds depend on the Reforge epoch. They reconstruct current
  prices rather than holding immutable multi-owner receipts. Farm refunds crops
  after Reforge but not ore/bars; Research suppresses its whole refund, including
  Marks. These exact existing rules stay through Stage 2.
- Mining, Forge stocks/batch, Gold/market and run mining levels reset on Reforge.
  Ventures (wallets/jobs/farm/ranks/finds/goals), crew, Marks, research, geodes,
  Lode, kegs, veins, skills and permanent prestige purchases stay. Active trials
  stop; crew routes clear. Charge is run-scoped, not a Reforge currency.
- A **12-hour absence credits at most four hours initially and eight with existing
  upgrades**, at half speed: 2–4 effective hours. Queue coverage can make those
  credited hours productive. Twelve simulated hours cannot be promised under
  current rules. There is no approved offline-cap change in this task.

## Cycles and value creation

The declared instantaneous resource graph has no strongly connected set. That
is a structural check, not a formal proof of an entire economy. Alternatives,
conditions, event generation and effects need the rule review below.

- Survey spends 2 scrip and pays 4 after an hour; Descent spends 6 and pays 12
  after three hours. Both require companions, the one-team capacity and collection.
  These are positive **timed** production loops, not immediate arbitrage.
- Parcels, fishing, forage and free keg refill create income from clock/capacity.
  Slag and Coin fillings turn the finite rack/refill clock into other output.
- Ore → bar → provision → faster mining feeds back into ore. Crops/ore/time are
  consumed and bonuses are bounded (temporary ore 60%, pie ore 20%). It is not a
  reversible exchange of material for more of itself without work.
- No zero-time material-exchange exploit was found in the inspected rules. This
  audit does not establish exploit-free balance, overflow safety for every legacy
  job payout, or that no useful route is blocked for a particular build.

## How the code differs from the requested architecture

The current static literal import graph is acyclic, but components do not own
isolated interfaces. Session constructs systems and stores cross-system effects,
raw XP/upgrades/prestige state, reward distribution and most scheduling. Jobs,
Farm, Market, Research, Goals, Skills, Guardians and Tactics receive a session
and reach into other owners. Save knows nearly every raw field and restore order.
UI reads the live session. These are actual couplings, not merely file layout.

The generated `dependencies.session_access` evidence lists every syntactically
recognized `s/session/model.field` site; `kind` is a conservative hint, not dataflow
analysis. Aliases, implicit Session members and dynamic calls are manual-review
limits. `dependencies.imports` lists literal script loads. Runtime callback cycles
are declared separately; no claim of circular GDScript imports is made.

| Shared concern | Current owner / important paths |
|---|---|
| Composition and ordinary tick | `domains/excavation_session.gd` |
| Actions, Bastion stepping, automatic Reforge | `simulation/game.gd`, `simulation/commands.gd` |
| Mixed-owner cost/payment helper | `domains/ventures/jobs.gd:_held,can_pay,pay` |
| Effects, rates, damage and capacity | Session plus Ventures/Farm/Bastion effect functions |
| Event ordering | Session dispatch; Ventures calls Goals before table-ordered find/growth listeners |
| Reforge classification and reconstruction | `domains/prestige/reforge.gd` |
| Serialization and restore order | `persistence/excavation_save.gd`, run codec and each tolerant sub-restore |
| Time away | Save tick budget calls Session directly, at half pace; not Game.step |
| Unlocks/screens | `domains/unlocks.gd`, ladder and Ventures, partly UI-only |

Known callback cycles: Session → Jobs → Ventures → Session; Session → Farm →
Jobs/Forge/Kegs → Session; Session → Guardians → Session; Session → Ventures →
Goals → Session metrics; Session/Bastion → Tactics → Bastion/Statistics. The
composition hub connects almost every subsystem, so runtime state dependencies
must not be mistaken for an acyclic component contract.

Preserve exact phase order during extraction: clock; haste-eligible early
Research/Kegs; Jobs once; Guardians/rewards once; haste-eligible Forge/floor/crew/
automatic pick; Goals once; Farm last. Game.step then handles Bastion and optional
automatic Reforge. Offline calls Session only: no active Bastion run or auto
Reforge. Replacing this with an unordered component loop would change behavior.

**Stage 2 prerequisite is absent:** `Reforge.base_gain`, `most_floor_pay` and
`next_floor` still use `Grid.MAX_FLOOR`. A separate pay-anchor change must land
before Stage 2, and Reforge/floor-limit extraction still needs explicit permission.

## Verification boundary

The new resource-map suite exercises live cost aliases/payment, Forge conversion,
retention classifications, table coverage, graph validation, unknown IDs/orphans
and cycle detection. Official Godot 4.4.1 (`49a5bc7b6`): import, all 55 workflow suites and
startup smoke passed (57/57 checks). The check results are in
[evidence](evidence/components-stage0-checks-2026-12-01.json). `git diff --check`
passed before the stage commit. The delivery report records the commit. No player save, UI change, new gameplay or human/multi-day pacing claim is
part of Stage 0. Stage 1 may propose contracts; strict sibling-access enforcement
belongs to the approved extraction, with a shrinking legacy allowlist.
