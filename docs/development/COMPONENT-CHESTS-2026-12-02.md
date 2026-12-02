# Chests and sigils extraction — 2026-12-02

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
