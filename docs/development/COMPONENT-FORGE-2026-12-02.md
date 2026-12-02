# Forge extraction — 2026-12-02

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
