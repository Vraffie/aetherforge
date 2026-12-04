# Current state and staged plan — 2026-12-02

> Snapshot of 2026-12-02, kept for reference. It is out of date: Stage 3 and Stage 4
> were merged on 2026-12-04 (#48, #56), and later work is not covered here.

This replaces the old next-AI handoff. It is the one place that says what is done,
what is queued and what rules still apply. History stays in the stage reports and in
[the component reports](COMPONENTS-2026-12-02.md). Nothing here authorizes new work:
each stage and the bridge task need an explicit owner go-ahead.

## Stage table

| Stage | Scope | Status | Commit or PR | Report |
|---|---|---|---|---|
| 0 | Live resource and coupling audit | Done | `e4c2032` | [audit](COMPONENT-AUDIT-2026-12-01.md), [resource map](RESOURCE-MAP-2026-12-01.md) |
| 1 | Component and supply-chain proposal | Done, proposal only | `c840b2d` | [design](COMPONENT-CHAIN-DESIGN-2026-12-01.md) |
| 2 | 30 components, one composition point, no gameplay change | Done | verified gameplay `6c3d63a`; approved baseline `9640c55` | [final report](COMPONENT-STAGE2-2026-12-02.md), [per-component](COMPONENTS-2026-12-02.md) |
| 3 | Atomic multi-input recipe infrastructure, no new content | Done, reviewed | `ee6c2d2` + follow-up `2d5e462`, PR #48 (open, not merged) | [Stage 3](COMPONENT-STAGE3-2026-12-02.md) |
| 4 | Banked fuel chain and first new content | Approved narrow as drafted (2026-12-02), not started; branch `feat/stage4-banked-fuel` cut from Stage 3 | none | [design, Stage 4](COMPONENT-CHAIN-DESIGN-2026-12-01.md) |
| 5, 6 | Long or repeatable sinks; bottleneck planning and longer queues | Proposed only | none | same design |

Owner decision, 2026-12-02: Stage 4 is approved narrow as drafted: the three stocks
(Mossbinder, Vent jackets, Banked fuel), the optional +24% Combustion tuning track,
8h first / 4h later installation clocks, no batching yet, and forward-compatible
saves only (old builds drop the new fields). Planned order, one verified commit each:
4a Mossbinder on the Farm bench, 4b Vent jackets in Jobs, 4c Banked fuel and the
Automatons tank, 4d Combustion tuning. Every row is gated on `reforges > 0`,
`heirlooms.great` and an owned crew. Values go to `content/balance/chains.gd`.
Stage 4 proposes existing basic fuel + Mossbinder + Vent jackets -> Banked fuel,
with an optional long automaton track and cross-system tank upgrades. Names and
numbers in the design are proposals, not implemented balance. Required progression
must never depend on a new chain. No extra currencies or screens for their own
sake. New values belong in content/balance data with overrides.

## Stage 3 follow-ups (before the first shipped recipe moves to `inputs`)

From the independent review (details in the Stage 3 report):

1. Done (`2d5e462`): cancelling an `inputs` entry with no receipt is refused, so the
   work finishes instead of being dropped.
2. Partly done: the warning no longer promises a refund without a receipt; with a
   receipt it still reads the legacy view.
3. Bare wallet ids outside the known currencies have no refund room.
4. A crop held above its limit blocks the refund until it drops.
5. A recipe that lists its own output as an input understates item room by one.
6. An older build loading a new save drops `paid`.

## Queued bridge task C0/C1 (on hold by owner, 2026-12-02)

Separate from Stages 3 and 4. Use Godot 4.7.2 and a fresh worktree cut from the
then-latest main; confirm first whether PR #48 and the component work have merged.
Read the owner's private `~/game/maps/bastion-plan.md` sections 9, 2 and 8.8
before starting; private notes must never enter this repository.

- **C0:** currency rows for every Ledger id, one owning part per currency,
  static and runtime checks against cross-part spending, and proof that Reforge
  leaves Bastion state byte-identical. No behavior change, with same-seed proof.
- **C1:** replace the Bastion milestone bar payout with a permanent, derived,
  capped Excavation bonus shown with its source. Paid milestones and awarded bars
  stay. No refunds, double pay or bridge saved state. Read-only bonuses are
  log-scaled with a data-defined initial +50% total cap per direction. No currency
  exchange. Ventures stay excluded until the owner decides. Never change Bastion
  formulas, tiers, caps, curves, run codec or tactics. Stop after C1; C2-C4 are
  unauthorized.
- **Open conflict:** Marks still fund Mining automation and mine Research, and Forge
  bars still fund Bastion power. C0's exclusive-spending rule may clash with that
  no-behavior-change rule. Inventory the real main and get an owner decision; do
  not reprice or reassign currencies, or relabel the payment helper as the spender.
- Paths in the original bridge prompt predate the refactor; several domain files
  are now facades. Reconcile the touch list first.

## Behavior to preserve

- Reforge is level-based, gate 15; the first Reforge also needs tier-1 Bastion wave 1.
- Scope is World 1, floors 1-30. No floor-250 work, new worlds or screens.
- Save version 7, envelope 1, content 15 unchanged. `paid` is the only added field.
- Statistics settles before the envelope clock restore. No second settlement.
- Partial catch-up credits away ticks once, on completion. Do not raise the offline limit.
- Goals sees an event before Finds. Venture effects rebuild before Goals restore.
- `World.job_costs()` calls the guarded `job_can_pay`, never the unguarded helper.
- Forge is the only ore-to-bar action; existing bar-paying rewards, including the
  Bastion milestone, are the listed exceptions.
- Keep the `Session.Upgrades` alias. Production code must not use package `testing.gd`.
- `World` is the only composition point; components do not reach peers through Session.

## Verification

- Full check: `~/game/.claude/skills/aetherforge-checks/check.sh <checkout>`; single
  suites with `suites.sh`; `identity.sh <checkout>` as its own command before every commit.
- Stage 2 and Stage 3 trees: 91 required checks (import, suites, startup) on
  Godot 4.4.1. The bridge needs 4.7.2. Never claim a version that was not run.
- Evidence: 180 equivalence traces and 9 device-file traces
  ([component checks](evidence/composition-component-checks-2026-12-02.json),
  [dependency audit](evidence/stage2-dependency-audit-2026-12-02.json),
  [Stage 3 checks](evidence/resource-recipes-checks-2026-12-02.json)).
- Seed-77 handoff pacing stays 15.2 and 7.0 simulated minutes; the Stage 3 log is
  byte-identical to the baseline. These are automated policies, not playtests.
  Command: `tools/balance.sh pace "$OUT" basis=level policy=handoff seeds=77 hours=1 cycles=2 target=30`
  with the chosen `godot` first on PATH and `$OUT` outside the repository.
- Not covered yet: physical devices, human playtest, performance benchmark,
  multi-day chains.

## Working rules

Local commits only unless a push is asked for; no history rewrite; no bare stash.
Run everything under temporary HOME and XDG, never against real saves. Never stage
`.gd.uid` files. Keep private notes and local machine paths out of the repo, and
keep reference comparisons out of the public repositories. Do not touch other
agents' worktrees. Keep the systems ledger current per `AGENTS.md`.
