# Navigation extraction — 2026-12-02

Stage 2 component eighteen, baseline `7f2e844`. Navigation privately owns pinned
screens, retained legacy unlock access and unseen-screen markers. World alone
constructs it. Own dependency-free Screens/Ladder content holds unchanged IDs,
tables and pure validation; the old domain paths remain metadata facades. Existing
Ladder guardian queries and legacy earned-before migration stay in place. The
component has no Session or sibling implementation dependency.

Public methods expose detached pins/access/fresh lists, entitlement/marker queries,
pin and seen actions, opening notifications, separate restore points, encode/restore
and unlock/retention/no-op step queries. Guardian rewards supply the same opening
IDs at the original point, suppressing notifications for legacy-entitled IDs and
deduplicating screens in order. Session and Game delegate the same player actions.
Pin validation and unchanged-selection refusals remain identical. UI layout,
normal navigation, screen IDs and pin capacity are unchanged.

Saves keep the same top-level `pins`, `access` and `fresh` arrays. Pins restore at
the original point: missing/non-array uses defaults, while [] is a deliberate
empty bar. Access restores at its original later point: only an absent key invokes
existing earned-before migration; malformed explicit access filters to empty.
Fresh filters known unique screens without the pin cap. Reforge keeps all three.
Its sole edit replaces the three old field names with Navigation in KEPT.session
classification. No prestige pay, reset, retention behavior or floor-limit logic
moves; this is dependency bookkeeping, not the deferred prestige extraction.

UI and save encoding use copied public lists; fixtures use tolerant restore.
The old default-array test now mutates a detached view, alongside standalone
copy-isolation tests. Architecture tests cover eighteen owners, allowed support
imports, recognized private/reflection/alias and legacy state bypasses, and cycles.
Six actual pre-change traces cover normal/empty pins, missing/explicit malformed
access, retained entitlement and uncapped fresh lists. All 86 historical whole-save
traces match through notifications, actions, production, reload, Reforge and away.
Standalone checks cover validation, copy isolation, save restoration, notification
suppression/deduplication, one-time seen actions and retained state without a clock.

Seed-77 level-30 handoff pacing is byte-identical: 15.2 and 7.0 simulated minutes.
All 78 required checks (import, 76 suites, startup) passed on official Godot 4.4.1.
Independent actual-code review approved; reviewer ran no suites.
[Exact checks and hashes](evidence/navigation-component-checks-2026-12-02.json).
All runs use temporary HOME/XDG and synthetic saves. Fresh/progressed menu phone
1206×2622 (390 logical width) and desktop captures remain outside the repository.
No physical-device test, human pacing study or multi-day simulation. Software
OpenGL reports its existing V-Sync warning. No push, PR or merge. Next: Automatons.
Stage 2 remains incomplete; prestige/floor-limit extraction is last and requires
owner permission. No new features or chains.
