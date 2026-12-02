# Market extraction — 2026-12-02

Stage 2 component thirteen, baseline `64ba301`. Market now privately owns Gold,
gear, contract count and wanted material, with its original four-field saved
section. Quote/sale, purchases, effects, contract rotation, tolerant merge restore,
no-op time step and full run reset policy belong to the owner. Existing portions,
Gold ceiling and price/effect curves are unchanged; metadata is in own content,
with numbers still supplied by the existing progression balance layer.

`contracts/market_context.gd` imports only StockPayment. World binds live ore
counts/stocks, the two existing sale effects, current deepest tier, atomic ore
debit and the existing Forge stock-payment capability. Missing/refusing providers
cannot advance owned Gold/contracts. The owner receives no Session or sibling
implementation. The old Market file is a stateless adapter preserving call
signatures and metadata; UI, Ledger and reset text use public detached queries.

Quote still caps ore against pre-bonus Gold room, then performs its two original
integer rounding steps. Sell-all processes tiers sequentially and recalculates
room each time. The unusual zero-Gold offer still consumes its quoted ore, as
before. Contract fill debits the original bar cost, increments its count, then
uses current deepest tier to choose the next wanted material. Both Mining and
Forge must be present before that debit. Gear above today's cap remains owned;
contracts/wanted retain their coupled restore validation. No signal changes the
original Session bonus/event callback point.

World creates both the initial and reset Market. Reforge's only dependency edits
are removal of the old constructor import, calling Session's public factory reset
at the same existing reset point, and querying Gold publicly in its text. No
prestige logic, prices, payout, retention policy, floor limits or saved keys move.
This is Market construction wiring; the deferred prestige extraction still needs
owner permission. No currency, exchange, new recipe or gameplay is added.

The architecture manifest covers thirteen owners and support modules, recognized
raw/reflective/aliased Market access and production import cycles. Fixtures use
fresh public World composition/serializers. The live resource audit anchors moved
to the actual owner. Five pre-change traces cover active, absent, malformed,
grandfathered and saturated states; fifty-one historical whole-save traces now
match through actions, production, Reforge and time away. The standalone suite
covers caps/rounding, sequential sales, refused debits, live contract ordering,
copy isolation, huge portions, tolerant saves and absent actual providers.
Seed-77 two-cycle level-30 handoff pacing is byte-identical: 15.2 and 7.0 minutes.
Independent actual-code review approved the change and ran no suites.
Official Godot 4.4.1 (49a5bc7b6): import, all 71 suites and startup pass (73/73).
[Exact check results and hashes](evidence/market-component-checks-2026-12-02.json).

All runs use temporary HOME/XDG, never player saves. Market fresh/progressed phone
1206×2622 (390 logical width) and desktop captures are outside the repository;
fresh below-gate views are fixture-rendered without changing normal navigation.
No physical-device test, human pacing study or multi-day simulation. Software
OpenGL reports its existing V-Sync warning. No push, PR or merge. Next: Research;
Stage 2 remains incomplete and new supply chains stay deferred.
