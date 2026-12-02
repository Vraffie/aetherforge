# Next AI handoff — 2026-12-02

The owner requested: open the game, then create a handoff so another AI can
continue. The component refactor is finished. This task does not start new
features, authorize publication or reopen the completed refactor.

## Start here

- The source checkout is the existing `aetherforge-components` worktree on branch
  `design/component-supply-chains`. Locate it with `git worktree list`. Continue
  there only if it is assigned to you; otherwise use your own checkout based on
  the final component/handoff commit. Do not switch or modify another agent's
  unrelated worktree, and do not assume main contains this unmerged work.
- Verified gameplay commit: **`6c3d63a`**, `refactor: complete component composition
  and Stage 2 audit`. A later handoff-only commit may follow it.
- Stage 0: `e4c2032`; Stage 1: `c840b2d`; approved behavior baseline: `9640c55`.
  The baseline includes the separately approved level-based Reforge correction.
- Stage 2 is complete: **30 components**, one composition point, unchanged
  gameplay and saved representation. All work is local; nothing was pushed,
  merged or submitted as a PR. Do not assume this branch is on main.
- Read `AGENTS.md`, `MASTER_PROMPT.md`, `docs/IMPLEMENTATION.md`,
  `docs/development/WORKFLOW.md`, `RELEASE_GATES.md`, `docs/UI_DESIGN.md`,
  `docs/GAME_DESIGN.md` and `docs/ARCHITECTURE.md`. Read dated additions: older
  paragraphs in these documents are historical, not the current status.
- Then read [the final Stage 2 report](COMPONENT-STAGE2-2026-12-02.md),
  [the original resource audit](COMPONENT-AUDIT-2026-12-01.md), and
  [the chain proposal](COMPONENT-CHAIN-DESIGN-2026-12-01.md).

## What exists now

`components/` contains owners for Mining, Forge, Automatons, Bastion, Tactics,
Guardians, Prestige/Heirlooms, Bench, Jobs, Farm, Ranks, Wallet, Finds, Goals,
Research, Market, Skills, Level, Guide, Navigation, Statistics, Chests, Geodes,
Lodes, Kegs, Veins, Clock, Preferences, Completion and Persistence.

- `simulation/world.gd` alone creates and connects them. It supplies primitive
  facts, public capabilities, effects/reward/event coordination and flat save
  dispatch. It is deliberately large after the behavior-identical move; avoid
  casually redistributing it into multiple undeclared composition roots.
- `domains/excavation_session.gd` holds provider handles and forwards to World.
  An architecture test rejects orchestration in its methods.
- Legacy `domains/` APIs remain compatible presentation/forwarding facades.
  Component implementations never receive Session or import sibling owners.
- `contracts/` contains narrowly scoped primitive/callback interfaces. Missing
  neighbors disable ties before mutation. Do not bypass the checked cost ports.
- Each stateful component owns its serializer/tolerant restore. World preserves
  aggregate ordering and existing saved keys. Completion is a stateless derived
  projection; Preferences owns its separate device file.
- `simulation/game.gd` retains `Game.act`, command sequencing, foreground event
  dispatch and save-request bookkeeping. Player gameplay actions go through it.
- `tests/component_architecture.gd` declares exact allowed owner/support imports,
  checks production import cycles, constructor location, known raw/alias/reflection
  bypasses and opaque save-payload traversal. Update it when a real contract changes.
- `tests/component_composition.gd` proves phase order, aggregate effect/event/
  restore timing and already-bound cost-port missing-provider preflight.
- `tests/component_equivalence.gd` compares **180** recorded pre-change game/IO
  traces and **9** device-file traces. Fixtures and matching probes live under
  `tests/fixtures/` and `tools/`.

## Preserved behavior and traps

- Reforge is based on **current player level**, not current/best floor. Current
  gate is level 15; the first Reforge also requires tier-1 Bastion wave 1. Do not
  alter its payout, prices or gates as part of the chain work.
- Scope is World 1, floors **1–30**. Do not implement the floor-250 proposal or
  add worlds, screens or bottom-bar entries.
- State version **7**, envelope format **1**, content **15** are unchanged.
  Known fields/types and tolerant legacy restore must remain compatible.
- Statistics settlement occurs before envelope clock restoration; do not add a
  second settlement as an incidental cleanup.
- Partial catch-up advances total ticks. Away ticks are credited exactly once
  when catch-up completes. Its initial budget stays fixed even if research
  completes during catch-up. Do not increase the offline limit without asking.
- UTC cursor advances on the same failed-write paths as before; revision only
  increments after a successful final move. Preserve backup/recovery precedence.
- Goals sees an event before Finds. Venture cached effects rebuild before Goals
  restoration. World uses weak callback captures to avoid a facade self-cycle.
- Haste repeats early/late world phases, not Clock/jobs/guardians/Goals/Farm.
  Foreground Bastion/automatic-Reforge ordering is distinct from time away.
- `World.job_costs()` must call guarded `job_can_pay`, not the unguarded legacy
  helper. An already-bound port must still refuse a missing producer.
- Forge remains the action that makes new ore-to-bar conversions. Existing jobs
  and rewards that pay bars, including the Bastion milestone leak, were preserved.
  The audit lists those existing exceptions; do not invent another bypass.
- `Session.Upgrades` is still used by balance tooling. Removing that metadata
  alias once broke a historical intermediate commit; it has been restored.
- Package `testing.gd` files are synthetic fixture tools, forbidden in production.
  Do not add public debug setters to owner APIs.

## Verification and how to continue testing

The final refactor passed **91 required checks**: import, all **89** workflow
suites, and startup smoke, on **4.4.1.stable.official.49a5bc7b6**. All suites
finished inside the workflow's 60-second limit. See
[evidence](evidence/composition-component-checks-2026-12-02.json) and
[dependency audit](evidence/stage2-dependency-audit-2026-12-02.json): 30 owners,
624 literal production import edges, no import cycles.

Seed 77, handoff policy, level-30 target, two cycles: **15.2 / 7.0 simulated
minutes**. The final pacing file is byte-identical to the original pre-Statistics
baseline. These are automated policies, not human playtime or long-term balance.
Fresh/progressed phone 1206×2622 and desktop 1440×810 captures were inspected.
No physical-device, human playtest, performance benchmark or multi-day chain run.

For every gameplay commit, run what `.github/workflows/headless.yml` runs, plus
`git diff --check`. Use the exact required engine; inspect logs for script/parse/
runtime errors even if a suite prints `passed: true`. Discover the binary on this
machine rather than assuming the system `godot` has the right version. The
component work used the official 4.4.1 binary; the separately queued bridge task
specifies 4.7.2. Never claim a version was tested when it was not.

For comparable pacing, put a directory containing a `godot` executable or
wrapper for the chosen engine first on PATH:

```sh
tools/balance.sh pace "$OUTPUT_JSONL" basis=level policy=handoff seeds=77 hours=1 cycles=2 target=30
```

Use an output path outside the repository. The wrapper isolates its save profile.
The committed evidence contains the baseline hash. Temporary verification scripts
and logs may still exist on this machine, but they are not portable build inputs;
the workflow, probes, fixtures and committed evidence are authoritative.

## Next work: keep the stage boundary

The owner has not authorized new feature implementation by merely asking for this
handoff. Get an explicit choice to resume the next stage/task. Prior requests to
continue autonomously applied within the completed refactor; do not treat this
handoff as permission to cross its mandatory stop boundary.

The next supply-chain stage is **Stage 3: multi-input infrastructure, no new
content**. Extend the existing Jobs and Farm bench through shared resource
contracts. Costs must eventually address specific ore/bar/alloy IDs, venture
wallets, Cogs, crops and crafted intermediates; outputs may be stocked
intermediates. Preserve all existing recipes, numbers, behavior and save fields.
Atomic check/take/grant/cancel/refund must cover duplicate inputs, very large
amounts, missing providers, a mid-queue save/reload, time away and cancellation
after Reforge. Refunding across kept/reset ingredients must never duplicate
materials. Compare same-seed pacing before/after. Do not add the fuel content yet.
Stop if compatibility requires a save version/format bump or a product decision
is missing. Read the original stage specification and approved design before coding.

Later Stage 4 proposes existing basic fuel + Mossbinder + Vent jackets -> Banked
fuel, with an optional long automaton track and cross-system tank upgrades. Stage
5 adds long/repeatable sinks; Stage 6 adds bottleneck planning and longer earned
queues. Names/numbers in Stage 1 are proposals, not implemented balance. Required
progression must never depend on a new chain. No extra currencies or screens just
for their own sake. All new values belong in content/balance data with overrides.

## Separately queued bridge task

The owner also queued a **Bridge agent C0/C1** task after the component work. It
has not started. Do not silently combine it with Stage 3 or alter Bastion combat.
Use a fresh worktree/branch cut from the then-latest main, not this component
worktree. Verify whether the component branch has actually been integrated first;
this handoff is not merge authorization.

Before starting that task, read the owner's private `~/game/maps/bastion-plan.md`
sections 9, 2 and 8.8, plus Ledger, Bastion payouts, Heirlooms, Market, balance and
read-only Ventures code. Private notes have not been read for this task and must
not be copied into the public repository. Maps may only exist outside a fresh
worktree. Locate the explicitly requested aetherforge-checks skill and its scripts;
do not pretend to have used a missing skill.

C0: currency rows covering every Ledger ID, one owning part per currency,
static/runtime cross-part spending checks, and proof Reforge leaves Bastion state
byte-identical. No behavior change, with same-seed before/after proof.

A concrete reconciliation is needed if the bridge starts from this code: Marks
still fund Mining automation and mine Research, and Forge bars still fund Bastion
power. See Mining's unlock action and World's research payment/power dispatch.
Therefore do not assume the bar milestone is the only existing cross-part tie.
C0's exclusive-spending tests and no-behavior-change rule may conflict on that
baseline. Inventory the actual latest main and obtain an owner decision if these
paths remain; do not silently reprice, reassign currencies or make a check pass
by labelling the payment helper as the spender instead of its consuming system.

C1: replace the existing Bastion milestone bar payout with a permanent derived,
capped Excavation bonus shown with its source. Already paid milestones remain
paid; old awarded bars remain; no refunds or double pay. No bridge saved state.
Read-only bonuses are log-scaled, with a data-defined initial +50% total cap per
direction. No currency exchange/conversion or currency spendable in both parts.
Ventures is excluded until the owner decides. Mine inputs must survive Reforge.
Never change Bastion formulas, tiers, caps, curves, run codec or tactics. Stop after
C1; C2–C4 remain unauthorized. Respect parallel Bastion work and the specified merge
order if a merge is later explicitly authorized.

Bridge-specific checks: Godot 4.7.2, required skill `suites.sh` with
`CHECKOUT="$PWD"`, separate `identity.sh <dir>` command before each commit, noreply
identity and the owner's required Claude coauthor trailer. No subagents in that
task. No push, merge or PR without an explicit instruction. The full original
bridge prompt remains the authority where this summary is insufficient.

The original bridge paths/line numbers predate the refactor. If the component
branch is integrated before that work starts, several domain files are now
facades and the actual data/dispatch lives in content/components/World. Reconcile
the permitted touch list with the real checkout before editing; do not reach
through a component into private Bastion state or assume a facade owns its rules.

## Safety and working rules

- Local commits only. Never push, merge, open a PR, rewrite history or run a bare
  stash without new authorization. Check author/committer noreply identity as its
  own command before every commit; do not change global config.
- Never read or write real player saves. Run the game and every test under temporary
  HOME and XDG directories. Keep the interactive preview's test save separate too.
- Never stage `.gd.uid` files. Remove only untracked UID files generated by your
  own Godot runs. Generated font `.import` changes are not intended source changes.
- Preserve current saved screen IDs, use Game.act and the shared UI design, 48 px
  targets and phone layout tests. Attach screenshots outside the repository for
  UI changes.
- Add every new suite to the workflow; update dated design/architecture notes with
  corresponding behavior/contracts. Keep content original and private notes and
  local machine paths out of the public repository.
- Reports must distinguish executed tests from inherited evidence. Historical
  verification mistakes are documented in the Stage 2 report and were not erased
  by history rewriting.

## Interactive game opened for the owner

The component game at `6c3d63a` was launched on the desktop using official Godot
4.4.1, native Wayland and a fresh temporary HOME/XDG profile. Normal player saves
were untouched. The first X11 attempt could not authenticate; native Wayland
initialized the game with software OpenGL. The environment's audio drivers fell
back to the dummy driver, so this preview does not verify sound. No gameplay file
or saved progression was edited to launch it. The temporary preview process and
profile are local session artifacts; do not assume they survive an AI handoff.

## Handoff-only delivery verification

The documentation update reran all 91 workflow checks on official Godot 4.4.1;
see [the handoff check record](evidence/handoff-checks-2026-12-02.json). No gameplay
source changed. The game launch is a separate interactive preview with the audio
limitation above, not a claim that its desktop log is error-free. The full Stage 2
evidence and pacing remain the preceding verified results; pacing was not rerun
for this documentation-only change.
