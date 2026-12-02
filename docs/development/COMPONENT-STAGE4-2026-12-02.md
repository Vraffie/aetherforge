# Stage 4 — supply chains (in progress) — 2026-12-02

Narrow chain approved as drafted: three stocks (Mossbinder, Vent jackets, Banked
fuel), an optional +24% Combustion tuning track over 24 levels, installation clocks
of 8 h first and 4 h later, no batching, forward-compatible saves only. The bridge
work stays on hold. Each step is one verified commit; values live in
`content/balance/chains.gd`.

| Step | What | State |
|---|---|---|
| 4a | Mossbinder on the Farm bench | done, below |
| 4b | Vent jackets in Jobs | not started |
| 4c | Banked fuel and the Automatons tank | not started |
| 4d | Combustion tuning | not started |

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
  resource map lists it as awaiting one until 4b/4c.
- **Screen:** a separate Materials section on the Farm screen with cost, time, yield
  and a Craft button. It does not touch the meal/tonic/flask slots.
- **Save:** version 7, envelope 1, content stays 15. Nothing is reinterpreted, only an
  optional held id is added. An older build ignores the unknown id and so loses the
  stock; this is the approved forward-compatible-only rule.

## Checks

New suite `tests/chain_mossbinder.gd`: each missing gate piece, a fresh game, payment,
one tick short, the yield, the 20-item limit, short Lampmoss and short Cinderite
changing nothing, save and reload mid-run, cancel, and the stock after a save. Full
check PASS, 92 suites, Godot 4.4.1. Seed-77 two-cycle handoff pacing is identical to
the Stage 3 evidence (15.2 and 7.0 minutes). No human playtest, no device check.
