# Veins extraction — 2026-12-02

Stage 2 component six, baseline `d143eb2`. The owner now lives in
`components/veins/component.gd` and keeps all stocks, surveys, carvings, per-kind
misses, per-form pity, seen bits, fractions, roll/find counters and transient news
privately. Public scalar/list-value queries and detached views replace direct
reads. Charm is configured through a public method and remains unsaved. Own
encode and tolerant per-field restore preserve all original keys and types.
Reforge keeps everything it kept before; no price, reward, chance or cap changes.

Pure catalog/cost/rarity functions and lookup membership move unchanged to own
`content/veins.gd`. Returned cache/tier arrays are detached. World alone constructs
the owner. It imports only core Saved, Materials/own/drops content and the narrow
stock-payment contract. The existing ladder-access fact supplies its unlock
query; no floor or gate rules are moved. No rock notification means no production,
independently of online/away clock steps. Collection hash streams, form ordering,
pity, fractional yield and news prioritization remain identical.

The old survey directly subtracted bars from the Forge's live array. The real tie
now uses `contracts/stock_payment.gd`: copied cost rows pass to can_pay/pay
Callables, with missing callbacks returning false. World binds the Forge's public
can_take_stock/take_stock methods. Veins checks its own costs and bar availability,
pays bars, then deducts its own veins and marks the survey, preserving original
order. Failed payment leaves its state unchanged. The Forge checks the whole set
before any debit; duplicate rows are aggregated and integer overflow rejected.
This consumes existing bars only and introduces no production bypass. No new
recipe or generic currency/receipt engine is implemented; those remain Stage 3.

Legacy Session orchestrates events/effects and supplies a fresh payment port for
the active Forge, including after Reforge replaces it. UI uses public queries and
that port for affordability. The remaining legacy Forge retains its other API
until its own move. Callback binding creates no owner import cycle or shared
mutable stock. Synchronous simulation introduces no check/payment interleaving.

Focused standalone, architecture, twenty historical save traces, resource-map,
Veins, retuned-save, updated screen-actions and Farm checks passed on official
Godot 4.4.1 (49a5bc7b6). New tests cover missing/refusing providers, payment failure,
stock-set atomicity/overflow, detached arrays, rock/form pity, news, reload and
retention. Four new pre-change saves (survey/pity, absent section, partial corrupt
arrays, grandfathered carvings) match through surveys/carving, production,
Reforge and away time, including news. All earlier traces match. Seed-77 two-cycle
level-30 handoff pacing is byte-identical (15.2 and 7.0 minutes). Independent
actual-code review found no blockers; reviewer did not run suites. Full workflow
passed: import + 64 suites + startup = 66/66.
[Check evidence](evidence/veins-component-checks-2026-12-02.json).

All runs used temporary HOME/XDG; no player saves. Existing action/layout tests
were updated to the public interface. A 1206×2622 Veins view on the 390-wide
logical canvas was captured and visually inspected outside the repo. No physical
device, human pacing playtest or multi-day simulation. Software OpenGL capture
reported a V-Sync warning with no script errors. No push, PR or merge. Next:
venture Wallet, then Finds, Ranks and Goals individually. Final prestige/floor-limit
migration still needs permission; Stage 3 and new chains remain deferred.
