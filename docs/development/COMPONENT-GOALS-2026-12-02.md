# Goals extraction — 2026-12-02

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
