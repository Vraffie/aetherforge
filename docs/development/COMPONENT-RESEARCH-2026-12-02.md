# Research extraction — 2026-12-02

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
Seed-77 two-cycle level-30 handoff pacing is byte-identical: 15.2 and 7.0 minutes.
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
