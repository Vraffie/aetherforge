# Level extraction — 2026-12-02

Stage 2 component fifteen, baseline `496d5b7`. Level privately owns XP hundredths.
Its interface exposes numeric total/level, capped synchronous gain, numeric encode,
tolerant restore, reset and unlock/retention/step queries. World alone constructs
it. Guardian earning limits remain in their original Session query and are supplied
as primitive levels. The old static domain path forwards unchanged metadata to
own content, including the balance-override-aware cumulative XP table.

Gain retains the exact clamp-before-add arithmetic and returned award, including
negative/zero and int64-sized inputs. Already-earned XP above today's earning cap
or maximum level is kept. The saved top-level `xp` remains numeric, optional and
bounded by Saved.HELD_MAX, not today's earning cap. Whole floats are accepted;
strings, bools, fractions, negative and excessive values leave existing state alone.
No version, saved keys/types, costs, XP rewards, limits, gates or UI layouts change.
Reforge's only edit delegates the existing zeroing point to `xp.reset()`; prestige
ownership, pay, price, retention classification and floor-limit rules do not move.

UI/HUD and pacing snapshots use numeric projections. Existing fixtures set XP
through tolerant restore; malformed saved dictionaries remain numeric test inputs.
The architecture manifest adds this owner, its content imports, state/reflection/
alias guards and provider replacement negative fixtures. No shared contract was
needed: the sole dependency is the primitive earning limit.

Nine actual pre-change save traces cover normal/boundary/missing/whole-float XP,
fractions, negatives, strings, booleans and grandfathered XP at the corruption
bound. All 66 historical traces compare whole saves through production, reload,
Reforge and time away. Standalone tests cover every level boundary, saturating
awards, negative input, override cache rebuild, tolerant restore and reset.

Seed-77 handoff pacing to level 30 is byte-identical: 15.2 and 7.0 simulated minutes.
All 75 required checks (import, 73 suites, startup) passed on official Godot 4.4.1.
Independent actual-code review approved; reviewer ran no suites.
[Exact checks and hashes](evidence/level-component-checks-2026-12-02.json).
All engine runs use temporary HOME/XDG and synthetic saves. Fresh/progressed mine
phone 1206×2622 (390 logical width) and desktop captures remain outside the repo.
No physical-device test, human pacing study or multi-day simulation. Software
OpenGL reports its existing V-Sync warning. No push, PR or merge. Next: Skills,
then Guide/navigation. Stage 2 remains incomplete; prestige/floor-limit extraction
is last and requires owner permission. New chains remain deferred.
