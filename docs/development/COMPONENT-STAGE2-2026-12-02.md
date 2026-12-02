# Stage 2 final report — 2026-12-02

The active World 1 game is separated into 30 components. Each stateful owner has
private state, public rules/actions/queries and tolerant own serialization; pure
Completion and device-file Preferences explicitly document their different
lifecycles. World alone constructs/connects owners and joins their primitive
capabilities. Session is a forwarding facade. No recipe, chain, currency, bonus,
screen, progression gate, price, pay, floor/level limit or save format was added.

This final composition commit follows the thirty individual owner commits. The
last five are Clock `8a30fd9`, Preferences `d4d9fd0`, Completion `01fa00c`,
Persistence `0e42796` and the final composition commit containing this report.
The approved behavior baseline is `9640c55`, which includes the separately
approved level-based Reforge correction. That prerequisite was integrated locally;
it is not claimed merged onto main. All commits remain local on the existing
isolated component branch. No push, PR, merge, stash or history rewrite.

Changed boundaries: components/, primitive contracts/, copied content metadata,
World composition, Session and legacy domain facades, aggregate persistence,
public UI counter/cursor bindings, tests/probes/fixtures, workflow and dated docs.
The [complete owner/dependency inventory](../ARCHITECTURE.md) lists all allowed
owner imports. The [dependency audit](evidence/stage2-dependency-audit-2026-12-02.json)
finds 30 owners, 624 literal production import edges and no import cycle.
Dormant simulation spikes are explicitly excluded; Game retains command/event
orchestration and launch bookkeeping, not domain stocks. Static checks cover
recognized private/alias/reflection bypasses, not arbitrary computed reflection.

The final move preserves early/late haste phases, Clock/jobs/guardian/Goals/Farm
ordering, reward rounding, seeded work/drop streams and foreground/away behavior.
Ventures totals and temporary-ore cap are derived in World at their old update
points. Goals receives events before Finds; cached effects rebuild before Goals
restore. Weak callback ports avoid introducing a facade self-cycle. Existing cost
ports retain live missing-provider preflight. Individual components still consume
only declared primitive contracts and immutable metadata, never Session or peers.

Ten actual pre-change composition traces cover Farm, Jobs, Mining, Prestige and
Tactics states through effects, unlocks, foreground actions, away, Reforge and
reload. All 180 historical game/IO traces and nine device-file traces match their
recorded pre-change results. Existing save/run/tolerant-restoration suites pass;
known saved keys/types and envelope content/version remain unchanged. No real
player saves were read. The finite fixtures do not exhaust every possible edited
or corrupted save. The code's legacy Stats-settlement timing is preserved, as
recorded in earlier reports; comments that implied otherwise were not treated as
behavior requirements.

All 91 required checks (import, 89 suites, startup smoke) passed on official Godot
4.4.1.stable.official.49a5bc7b6, plus git diff --check. Every suite finished within
the workflow's 60-second limit. [Exact results/hashes](evidence/composition-component-checks-2026-12-02.json).
Seed 77, handoff policy, level-30 target, two cycles: 15.2 and 7.0 simulated minutes.
The final pacing file is byte-identical to the original pre-Statistics Stage 2
baseline, not just the preceding owner. No human playtest, physical-device test,
performance benchmark or multi-day chain simulation was performed. No new chains
exist yet, so new-chain time-to-upgrade and idle-period measurements do not apply.

Independent actual-code review approved the final inventory and implementation;
the reviewer ran no suites. Review caught a cost-port wrapper bypass; it was
restored and an already-bound port now refuses missing Mining/Forge/wallet owners
without debit. Focused validation also caught a naming collision, dynamic-return
type inference and a strong facade callback cycle; each was corrected before the
complete final run. No failed attempt is reported as passing.

Fresh/progressed Mine and Bench captures were inspected at phone 1206×2622 (390
logical width) and desktop 1440×810. Files stay outside the repository: final
composition-mine-1206.png, composition-mine-fresh-1206.png, composition-bench-1206.png
and composition-bench-fresh-1206.png, with corresponding desktop files. Earlier
owner reports record their affected views. The software OpenGL driver emits the
existing V-Sync warning. All game/test/capture processes used temporary HOME/XDG.

Deviations and history: Bench and Prestige were split into separate owners as
documented. Final shared coordination is one integration commit after individual
owner moves. The owner's later continue-without-asking instruction superseded the
reserved approval checkpoint for the last behavior-identical Reforge/floor-limit
moves; pay/limits stayed unchanged. Historical Mining tip `4b6e7b0` had a removed
metadata alias that broke the balance suite; Bench `bca1fbe` restored it and reran
the affected checks. Bench's staged EOF whitespace failure was corrected in
Prestige `2446ab0`. Those intermediate commits were not rewritten. Current full
checks pass; the reports preserve those verification mistakes rather than
claiming every historical tip passed independently.

Stage 2 is complete. No unresolved product decision blocks this refactor. Stop at
this handoff before Stage 3 or any new feature. Multi-input crafting, fuel/sinks,
planning and the separately queued C0/C1 currency/bridge task have not started.
The existing Bastion bar payout and already bar-paying jobs remain unchanged.
