# Statistics extraction — 2026-12-02

Stage 2 is in progress. This commit moves only Statistics; it adds no chain,
stock, screen, reward or progression rule. Baseline: local prerequisite `9640c55`.
The owner authorized Stage 2 and the separate level-based Reforge correction.
That prerequisite is integrated locally; it is not claimed to be on main.

`components/statistics/component.gd` owns counters, bests, cycle snapshots,
saturating income, serialization, tolerant restore and its retention declaration.
Its only production constructor lives in `simulation/world.gd`. It receives
primitive ticks/away/rocks facts through `contracts/statistics_frame.gd`; it never
receives Session. Missing facts disable cycle mutation. Queries return detached
views; income enters through `add`, and the existing Reforge caller supplies
explicit facts and best values at the same pre-reset point. Statistics has no
player mutation, RNG, production timer or unlock gate. Its step cannot invent
income. The existing screen still uses Game's action boundary for navigation.

Save key `stats`, all nested keys, integer strings, restore defaults and envelope
versions stay identical. Retention remains complete across Reforge. Save still
settles partial-cycle statistics at the original point, before envelope clocks;
the old comment implied a second settlement that the code never performed. The
code is the truth: this extraction preserves that legacy behavior rather than
fixing it. No Reforge/floor-limit implementation is moved.

Allowed imports: Statistics → core/saved, content/statistics, contracts/statistics_frame;
World → Statistics constructor and frame contract; frame/content → no owner.
Legacy Session, Reforge, Goals and Save call the public interface while they await
their own extraction. Existing public income callers remain Session, Farm and
Tactics. UI reads a detached view through Session's temporary projection. These
adapters are legacy callers, not claims that those systems are isolated.

`component_architecture` enforces the extracted-owner import allowlist, sole
production constructor location, no production import cycles, no Session-shaped
component access and recognized raw/aliased/reflective Statistics access. It is a
source-level guard with negative fixtures, not a complete GDScript compiler or
proof against arbitrary computed reflection. New owner files need a manifest entry.

Verification: official Godot 4.4.1 (49a5bc7b6), workflow import + 59 suites +
startup = 61/61 passing. Standalone tests cover missing facts, independent online/
away steps, retention, saturation, detached views and tolerant save round-trips.
Two synthetic pre-change saves (normal and partial-cycle) produce identical
whole-save hashes at five action/tick/Reforge/away checkpoints. A seed-77,
two-cycle handoff pacing run targeting level 30 is byte-identical before/after:
15.2 and 7.0 minutes. The equivalence fixture was captured before extraction.
See [check evidence](evidence/statistics-component-checks-2026-12-02.json) and
[pacing output](evidence/statistics-component-pacing-2026-12-02.jsonl).

All execution used temporary HOME/XDG directories; no real saves were read.
No human playtest, multi-day run or phone screenshot was performed. Screen layout
and copy did not change. No push, PR or merge. Later components still require
independent moves and checks; Reforge/floor-limit migration needs owner permission
last. Stage 3 and new chains remain unimplemented.
