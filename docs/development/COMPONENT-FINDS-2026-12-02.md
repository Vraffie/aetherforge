# Finds extraction — 2026-12-02

Stage 2 component eight, baseline `08b0300`. `components/finds/component.gd` owns
owned/equipped items, tries/misses/finds, event counts, acquisition history and
growth. It owns drop/growth/equip/upgrade rules, its item effects, primitive-seed
events, unlock query, read-only clock step, encode/tolerant restore and Reforge
retention. Private fields replace raw access; views, effects and serializers copy
collections. Pure lookup/catalog helpers and existing limits move to own content.
No new resource, price, chance, gate, screen or progression effect is introduced.

World alone constructs/binds the owner. `contracts/currency_port.gd` exposes
held/give/take Callables backed by the existing Wallet. Missing/refusing providers
disable the tie; no unsuccessful grant is announced. A real Wallet's void grant
return remains successful, preserving existing duplicate-at-top shard/log pay.
The component never receives Session, a sibling implementation or live state.

Event order is explicit: legacy Goals.event first; then Finds increments the event
count and walks groups in original table order, growing equipped items before
rolling that group. Each growth/find updates item effects and emits a synchronous
signal immediately. World connects that to the legacy adapter's combined rank/
Farm totals, then to Session.apply_bonuses. Nothing is batched to the event's end.
A duplicate at its top grants a shard and logs it without an effect-change signal,
as before. Legacy Goals writes reward history through public record_note.

The eight saved fields remain flattened under `ventures`; no new save section or
version. Restore preserves the original distinction: owned/equipped/history/
growth merge or append, while tries/found/counts replace from known keys. Dry
counts retain per-key tolerance and clamps; saved levels above current caps remain
owned. Restore emits no signals. Independent Finds fields restore together before
Wallet/Rank/Jobs/Farm; combined totals still refresh before Goals restore. Existing
pre-change traces verify the resulting whole saved state and subsequent actions.

The code is the truth for another legacy detail: contract events count during play
but are not declared find sources, so the old restore filter drops that counter.
This is preserved. Fixture-only replacement composes a fresh owner via World and
replays no-listener notifications to preserve such live counters; it does not add
raw setters or change production loading. The legacy Ventures adapter still owns
remaining unextracted owners, combined effects and structured screen projections;
it is not claimed isolated. Finds rules contain no UI import or Session access.

Architecture enforcement now also lists allowed imports for the extracted owners'
content/contracts and shared chance helper, preventing helpers from concealing a
forbidden implementation import. New contracts require a manifest entry. Source
inspection remains a recognized-pattern guard, not a complete alias/reflection
compiler. Independent actual-code review found no blockers and ran no suites.

Focused standalone, architecture, historical traces, Ventures, actions, screen
bindings, Chests, Skills, Goals, Farm and completion checks pass on official Godot
4.4.1 (49a5bc7b6). Tests prove immediate signal order, growth-before-roll, shard
payment, missing providers, detached data, restore's distinct semantics and
retention. Four new pre-change saves cover growth/pity, missing/malformed fields
and capped duplicates; twenty-eight whole-save traces now match. Seed-77 two-cycle
level-30 handoff pacing is byte-identical (15.2 and 7.0 minutes). Full workflow
passed: import + 66 suites + startup = 68/68.
[Check evidence](evidence/finds-component-checks-2026-12-02.json). Resource-audit anchors follow the moved rules.

Runs used temporary HOME/XDG; no real saves. Existing screen/layout tests were
adapted to public fixture composition. Collections/cards were captured and
visually inspected at 1206×2622 on the 390-wide logical canvas, outside the repo.
No physical-device test, human pacing playtest or multi-day simulation. Software
OpenGL reported a V-Sync warning with no script errors. No push, PR or merge.
Next: Ranks, then Goals. Final prestige/floor-limit migration still needs
permission; Stage 3 and new supply chains remain deferred.
