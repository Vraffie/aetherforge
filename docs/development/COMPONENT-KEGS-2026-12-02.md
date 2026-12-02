# Kegs extraction — 2026-12-02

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
