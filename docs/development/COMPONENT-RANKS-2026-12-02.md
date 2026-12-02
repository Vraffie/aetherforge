# Permanent venture ranks extraction — 2026-12-02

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
