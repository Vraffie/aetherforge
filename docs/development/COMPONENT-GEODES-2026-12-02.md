# Geodes extraction — 2026-12-02

Stage 2 component three, baseline `3e3a84d`. The Geodes owner now lives in
`components/geodes/component.gd`, constructed only by World. It owns attempt,
find/open and both pity counters; rock notifications/open results; its original
encode/tolerant restore; unlock/action query, no-op clock step and complete
Reforge retention. Counts and views are detached public projections. The legacy
Session still grants returned rewards at the same action point. No new sources,
bar bypasses, odds, gates or rewards are introduced.

Geodes previously also hosted stateless draw and probability helpers used by
other systems. Their exact implementations move to `core/chance.gd`; Kegs, Lode,
Swing, Farm, Finds and Tactics now import this core utility, preserving stream
names, counters, call order and hash math. Own `content/geodes.gd` holds the same
reward categories and displayed long-run grade proportions. UI needs only core
and content for odds. No production caller imports the owner implementation
except World; architecture tests enforce that boundary and private counter access.

Save key `geodes` and its fields/types are unchanged. Corrupt optional sections
still leave defaults (or existing owner state on explicit restore), with the same
pity clamps and whole-section validity checks. Maximum attempts still prevent
another roll. The saved seed remains supplied as a primitive input; the owner
never reads Session. Time alone produces no attempts; original explicit rock
notifications work online and away. All state stays kept at Reforge.

Opening-only tests previously invented finds without corresponding rock rolls.
Their fixture helper now prepares valid saved sections with those same pending
finds; this does not change production state, opening indices or expected rewards.
No private production setters were added.

Verification: official Godot 4.4.1 (49a5bc7b6), import + all 61 workflow suites +
startup = 63/63 passing. Standalone tests cover known rock sequence, next-result
save round-trip, both pity limits, missing neighbors, detached data, malformed
restore, retention and maximum attempt count. Existing fixed-result/long-run odds,
Farm/Tactics/Lode/Keg and save suites pass. Three pre-change Geodes save traces
(pending pity, missing, malformed) match through opening, production, Reforge and
away time. Together with earlier fixtures eight whole-save traces now match.
Seed-77 level-30 handoff pacing is byte-identical before/after (15.2 and 7.0 minutes).
Independent read-only code review found no blockers and did not run suites.
[Checks and pacing hashes](evidence/geodes-component-checks-2026-12-02.json).

All runs used temporary HOME/XDG; no player saves. Existing layout/action suites
were adapted to public queries and fixture restore. Geodes was captured and
visually inspected at 1206×2622 using the 390-wide logical canvas, outside the
repository. No physical-device test, human pacing playtest or multi-day run.
Software OpenGL capture emitted only a V-Sync support warning. No push, PR or
merge. Next: Lode. Final prestige/floor-limit migration still needs permission;
Stage 3 and new chains remain deferred.
