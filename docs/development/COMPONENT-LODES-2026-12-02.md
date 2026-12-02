# Lode extraction — 2026-12-02

Stage 2 component four, baseline `e623291`. `components/lodes/component.gd` owns
stock, upgrade levels, per-slot break counters and both pity counters. Public
queries expose counts, upgrade level/cost/effect and detached collection views;
public actions retain original buy/collect behavior. Own encode/restore preserves
all original keys, strings and tolerant field-by-field loading. Every counter,
stock and upgrade remains kept at Reforge. No new recipe, cost, effect or cap.

Own `content/lodes.gd` gets the slot count directly from existing
`MineBalance.ROCKS_PER_SCREEN`, exactly the same value Grid already used. This
removes an implementation import without changing hash numbering, layout or
floor-limit code. Only World constructs the owner. Allowed imports: core chance,
core Saved, own content and drops balance. Kegs' legacy concrete Lode type import
is removed; it still queries the same public bonus interface until Kegs migrates.
Session still dispatches collection and uses effects at the same points. The
unlock query now belongs to Lode and preserves research-percent > 0 or held > 0.

Completion and UI read public projections; fixture-only setup uses saved sections.
Views and encoded mutable collections are copied. A missing research provider
supplies zero chance, disables collection and leaves stock/slot state untouched.
There is no independent production clock: online and away rock notifications
remain the source. Invalid slot inputs are unchanged no-ops. Restore keeps valid
fields alongside malformed optional fields, with original pity clamps and saved
upgrade limits above today's purchase caps. Saturating collection returns the
same nominal payment as before, even when stock has no remaining room.

Focused standalone, save/action trace, existing Lode, completion, retuned-save,
resource-map and architecture checks passed on official Godot 4.4.1 (49a5bc7b6).
Four synthetic pre-change saves (pending pity, missing section, partial corruption,
grandfathered levels) match whole-save hashes through upgrade, keg throw,
production, Reforge and away time. All earlier fixture traces still match.
The seed-77 two-cycle level-30 handoff pacing output is byte-identical (15.2 and
7.0 minutes). Independent actual-code review found no blockers; reviewer did not
run tests. The restarted full workflow passed: import + 62 suites + startup = 64/64.
[Check evidence](evidence/lodes-component-checks-2026-12-02.json).

All execution used temporary HOME/XDG; no player saves. The first full run was
interrupted by a server restart and is not counted as passed. Lode's 1206×2622
phone view was captured and visually inspected on the 390-wide logical canvas,
outside the repo. No human pacing playtest, multi-day simulation, physical-device
touch or safe-area verification. Software OpenGL capture reported a V-Sync
support warning, with no script errors. No push, PR or merge. Next: Kegs, then
Veins; final prestige/floor-limit migration still needs permission. Stage 3 and
new supply chains remain deferred.
