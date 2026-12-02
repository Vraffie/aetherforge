# Jobs extraction — 2026-12-02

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
Seed-77 two-cycle level-30 handoff pacing is byte-identical: 15.2 and 7.0 minutes.
Independent actual-code review found and verified missing-provider guards, then
approved the final diff; the reviewer ran no suites.

All runs use temporary HOME/XDG, never player saves. Supplies and Arcanum phone
(1206×2622, 390 logical width) and desktop captures are outside the repository.
Fresh below-gate projections are rendered directly for fixture review; production
navigation/gates are unchanged. No physical-device test, human pacing study or
multi-day simulation. Software OpenGL reports its existing V-Sync warning.
No push, PR or merge. Next: Farm. Stage 2 remains incomplete; final prestige/
floor-limit migration still needs owner permission, and new chains remain deferred.
