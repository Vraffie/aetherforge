# Stage 4 — supply chains (in progress) — 2026-12-02

Narrow chain approved as drafted: three stocks (Mossbinder, Vent jackets, Banked
fuel), an optional +24% Combustion tuning track over 24 levels, installation clocks
of 8 h first and 4 h later, no batching, forward-compatible saves only. The bridge
work stays on hold. Each step is one verified commit; values live in
`content/balance/chains.gd`.

| Step | What | State |
|---|---|---|
| 4a | Mossbinder on the Farm bench | done, below |
| 4b | Vent jackets in Jobs | done, below |
| 4c | Banked fuel and the Automatons tank | done, below |
| 4d | Combustion tuning | done, below |

## 4a — Mossbinder

- **Recipe:** 2 Lampmoss and 20 Cinderite make 4 Mossbinder in 10 minutes
  (12000 ticks) on the one serial bench queue. It uses the Stage 3 `inputs` recipe
  form, so payment is atomic and cancel refunds from the receipt.
- **Gate:** a Reforge done, Great Heirlooms reached (`heirlooms.great`) and an owned
  crew. `World.chain_open` is the one definition; the Farm sees it as the `chain`
  fact. Until it is true the Materials section is not shown, the craft is refused and
  a new game shows nothing different. Ordinary mining, guardians and Reforge never
  need the chain.
- **Stock:** held like the other bench items (limit 20 counting the queue, and a run
  counts its whole yield against that room). It is a `material` slot, so it cannot be
  used alone and has no timed effect. Reforge keeps it. It has no use yet; the
  Vent jackets use it.
- **Screen:** a separate Materials section on the Farm screen with cost, time, yield
  and a Craft button. It does not touch the meal/tonic/flask slots.
- **Save:** version 7, envelope 1, content stays 15. Nothing is reinterpreted, only an
  optional held id is added. An older build ignores the unknown id and so loses the
  stock; this is the approved forward-compatible-only rule.

## 4b — Vent jackets

- **Recipe:** 2 Mossbinder and 100 Cogs make 1 jacket, as a Jobs work entry in the
  Workshop machines section (Supplies screen). It uses the `inputs` form, so the
  payment is atomic. One more install may queue behind a running one; there is no
  repeat and no batching.
- **Clocks:** the first install takes 8 hours (576000 ticks), every later one 4 hours
  (288000). "Later" means the job has finished a run before, so the rule survives a
  save and a Reforge (Jobs keep their run counts). Time away counts half, as for
  every job.
- **Gate:** the same `World.chain_open`. Jobs read it as the `chain` fact; until it
  is true the row is hidden and the start is refused with nothing paid.
- **Stock:** the jackets are a new wallet currency (`jackets`), kept through a
  Reforge like the other venture currencies. Nothing uses them yet, so the resource
  map lists them as awaiting Banked fuel (4c). An older build drops the unknown
  currency, the same forward-compatible-only rule as 4a.
- **Code:** chain jobs are built on demand from `content/balance/chains.gd`
  (`Jobs.chain_jobs()`), not stored in the constant table, so tools can change a
  number. The `JOBS` table and its bytes are untouched.
- **Save:** version 7, envelope 1, content 15, no new key.

## 4c — Banked fuel and the tank

- **Recipe:** 1 basic fuel, 1 Mossbinder and 1 Vent jacket make 1 Banked fuel in 2
  hours (144000 ticks), in the Supplies fuel section, behind the same chain gate.
  Payment is atomic (the `inputs` form); one more run may queue, no batching.
- **Tank:** the Automatons hold at most 8 Banked fuel (`banked_tank`). Held fuel plus
  every run still running, queued or waiting to collect must fit, or the run does not
  start and nothing is paid. Fuel held above the tank (a tuned-down tank) is never
  taken away. No capacity can be bought with Banked fuel.
- **Use:** Combustion tuning spends it (4d).
- **Save:** a new wallet currency `banked`, kept through a Reforge; an older build
  drops it. Version 7, envelope 1, content 15.
- **Check:** `tests/chain_banked.gd` (gate, payment, short inputs, tank, reload).

## Checks

New suite `tests/chain_mossbinder.gd` (4a) and `tests/chain_jackets.gd` (4b: gate pieces, both clocks, queue, payment, short inputs, save and reload): each missing gate piece, a fresh game, payment,
one tick short, the yield, the 20-item limit, short Lampmoss and short Cinderite
changing nothing, save and reload mid-run, cancel, and the stock after a save. Full
check PASS, 92 suites, Godot 4.4.1. Seed-77 two-cycle handoff pacing is identical to
the Stage 3 evidence (15.2 and 7.0 minutes). No human playtest, no device check.

## 4d — Combustion tuning

A chain job in the Workshop machines section, behind the same chain gate. Each run installs one level, one at a time, up to 24 levels. The first install takes eight hours and each later one four. The level is a wallet currency, `combustion`, so a Reforge keeps it and saves already carry it.

- **Cost of level L:** Banked fuel `1 + ceil(L/6)` (2 to 5, always within the tank of 8), Cinderite `ceil(L/3)`, Kilnsteel `ceil(L/8)`, and from level 7 a later alloy of `ceil(L/6)`: Gravebrass at 7–12, Wyrmglass at 13–18, Crownmetal at 19–24.
- **Effect:** automaton damage rises 1% per level, applied after every other damage factor. Level 0 is exactly neutral and level 24 gives +24%.
- **How it prices:** a `scaled` job entry asks `Chains.combustion_inputs(level + 1)`, counting runs still to collect. Payment, refunds and offline credit use the shared resource ledger.
- **Tunables:** `combustion_*` in `content/balance/chains.gd`.
- **Test:** `tests/chain_combustion.gd`.
