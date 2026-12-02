# Automatons extraction — 2026-12-02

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
