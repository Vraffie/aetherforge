# Handoff

Read this, `AGENTS.md`, `docs/GAME_DESIGN.md` and `docs/ARCHITECTURE.md` before
editing. Agent roles are in `.claude/agents/`. Update this file when a stage ends
or when you stop partway.

Last updated: 2026-11-30, end of stage 2.

## Where things stand

The owner asked for every missing system to be added. The work is split into
stages, each its own branch and pull request.

| Stage | Content | Status |
|---|---|---|
| 1 | One entry point for player actions | Merged (#28) |
| 2 | Stronger save format and time tracking | Built (this change) |
| 3 | Unlocks, statistics, navigation | **Next** |
| 4 | Player level and XP (first stage a player will notice) | |
| 5 | Earned-only random drops, shown odds, bad-luck limit | |
| 6 | Timed jobs | |
| 7 | Selling for gold, contracts | |
| 8 | Guardian fights | |
| 9 | Bombs and veins | |
| 10 | Rest of the prestige shop, automatic Reforge (Heirlooms are done) | |
| 11–17 | Remaining systems, listed below | |
| 18 | Written plan for payments and cloud saves; connect nothing | |

Stages 11–17 have not been split up yet. What they have to cover, beyond the
stages above:

- **Excavation side:** relics, idols, statues, stars, pets, fishing,
  archaeology, an arcanist, events, raids, rare visiting creatures, challenges,
  achievements, logs, and card collection.
- **Bastion side:** a second card system distinct from the first, labs,
  ultimate weapons, modules, perks, bots, tournaments, guilds, enemy variety,
  defense rings with sockets, and the Vault, Milestones, Daily, Presets and
  History screens.
- **Design doc gaps:** research graph, equipment, companions, longer offline
  progress, anomalies, astronomy, spellcraft,
  expeditions, sigils and artifacts.
- **Known conflicts to settle:** automation that is free at startup goes against
  the owner's direction, and two automatic miners overlap.

## Owner decisions that apply to later stages

- There are two card systems, and they are distinct from each other.
- Random drops are allowed only as rewards earned by playing. Odds are shown and
  bad luck has a limit. Nothing random is sold.
- Online features (store, accounts, cloud saves, guilds, tournaments) get a
  written plan. Connect nothing without the owner's approval.
- The game stays in world 1: floors 1–30.
- Skills are separate from prestige.
- Cleared floors repeat or advance according to the toggle, and earlier floors
  stay reachable.
- Original names and code-drawn art only (issue #19). No reference titles,
  assets or binaries in the repository.
- No ads and no pushed purchases (`docs/MONETIZATION.md`).

## Stage 1: what changed

Screens no longer change the game. They name an action and show the result.
Gameplay and the save format are unchanged. This covers part of issue #4; its
headless command-line runner is not done.

| File | Role |
|---|---|
| `simulation/game.gd` | `act(action, args)` and `step(ticks, run_speed)` |
| `simulation/ledger.gd` | Reads currency, ore and bar balances under stable ids and compares two readings |
| `domains/excavation_session.gd` | Gained `can_raise_power()` and `raise_power()` |
| `ui/main.gd` | All controls go through `_do()` |
| `tests/screen_actions.gd` | Every screen control, what saves at once, and a scan for screens that write to the game |
| `tests/actions.gd` | Bad requests, refusals, events, and every action succeeding |

### The interface

`Game.act(action, args)` returns `{ok, error, value, save, event}`.

- `error` is `""`, `"unknown_action"`, `"bad_argument"` or `"refused"`.
- A refused action changes nothing.
- `save` tells the caller to save now.
- `event` is `{sequence, action, args, value, lost, gained}`, and is also sent
  through the `acted` signal.

To add an action:

1. List it with its argument types in `ACTIONS`.
2. Handle it in `_run`.
3. Add it to `SAVE_NOW` if it must be saved at once. Add it to `SAVES` in
   `tests/actions.gd` too; the list is written twice on purpose.
4. Make it succeed in `_play_everything()` in `tests/actions.gd`. If the rules
   can refuse it, add it to `_refusals()`.
5. Call it from the screen with `_do()`.

### Limits to know about

- Each domain still changes its own balances. The ledger only observes them.
- Nothing stores events or listens for them yet. `sequence` restarts at each
  launch.
- Progress made by time passing (`step`) sends no events.
- `lost` and `gained` cover Marks, charge, Cogs, Temper, ore and bars only.
  Levels, skills and skill points, power, shells, automatons and Heirlooms are
  not listed, so some events have both empty.
- Loading and offline catch-up (`codec.catch_up` in `ui/main.gd`) still change
  the session outside `Game`.
- The scan of `ui/` and `art/` is a few regular expressions over known names.
  It cannot see a write through a local alias (`var m = session.mining`) or a
  rule it does not list, so review screen changes by hand.
- `domains/excavation_session.gd` is still the object that holds every domain,
  Bastion included.
- Which actions save at once is the same mix as before. Whether all purchases
  should is undecided.

## Merged alongside stage 1

#25 (release roadmap), #26 (first-cycle and offline time fixes) and #27 (guided
start) are on `main`. The guided start's buttons now go through `Game`.
`guide.update(session)` is still called from the screen's refresh and advances
the guide there; it is a good candidate to move into `Game`. #22 is still an open
draft with a failing check; leave it alone.

The roadmap added by #25 disagrees with two owner decisions above. Settle both
with the owner before relying on it:

- It gives The Hollow 15 floors and five ores, and proposes floors 16-30 for a
  later expansion. The owner locked the game to world 1 as floors 1-30, which the
  build ships.
- It defers expansion work until that release is active, and puts several systems
  from the stages above (relics, random equipment, companions, expeditions) in
  later releases. The owner asked for every missing system to be added.

## Stage 2: what changed

Details are in the dated save section of `docs/ARCHITECTURE.md`. This covers part
of issue #7; export and import are not done.

| File | Role |
|---|---|
| `persistence/save_envelope.gd` | Wraps and checks the save file |
| `persistence/excavation_save.gd` | `decode_file`, the save counter, five backups, offline tick count |
| `domains/excavation_session.gd` | `sim_ticks` and `offline_ticks` |
| `tests/save_file.gd` | Clock, damaged files, older saves, size, backups, recovery |

- `encode()` and `decode()` still handle the bare version 6 state. Only files on
  disk have the envelope. Add new saved fields to the state, and make them
  optional so existing saves still load.
- Raise `CONTENT` in the envelope when an older build could not load the new
  content.
- Migration: the game now writes `user://excavation_save.json`. The earlier
  `excavation_v6.json` is read until a new file exists, and is left unchanged.
- Downgrade: a build from before the envelope opens its own old file and does
  not see progress made afterwards. From this build on, a newer save is left
  alone and saving is off. That depends on raising `CONTENT` or `FORMAT`.
- Files over 65,536 bytes are rejected. A test keeps a game with very large
  numbers under half of that; check it when adding saved fields.
- A backup loads by itself only when every newer file is unreadable. Undoing a
  mistake means restoring one by hand; the game has no screen for it.
- A new `Reforge` field must be listed as reset or kept in
  `domains/prestige/reforge.gd`.

## Next: stage 3

Unlocks, statistics and navigation. `Game.acted` reports each successful action
and can feed statistics, but progress made by time sends no events and the
ledger covers currencies and materials only (see the stage 1 limits).
`sim_ticks` and `offline_ticks` give played and away time. The tab bar in
`ui/main.gd` is already full on a phone screen, so decide how new screens are
reached before adding any. Settle the roadmap disagreements above with the owner
first.

## How to test

Never run tests against your real save directory. Use a throwaway home:

```sh
export HOME="$(mktemp -d)"
export XDG_DATA_HOME="$HOME/data" XDG_CONFIG_HOME="$HOME/config" XDG_CACHE_HOME="$HOME/cache"
timeout 120 godot --headless --path . --import
timeout 90 godot --headless --path . --script res://tests/actions.gd
timeout 60 godot --headless --path . --quit-after 2
```

- The full suite list is in `.github/workflows/headless.yml`. A suite passes
  when it prints `"passed": true` with no error lines.
- A script error usually makes a suite hang, so keep the timeout.
- CI uses Godot 4.4.1. Stage 1 was developed on 4.7.2. Headless 4.4.1
  inflates line heights, so a layout check may need
  `root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED` (see
  `tests/automata.gd`).
- Numbers loaded from JSON are floats.

## Open questions for the owner

Suggested answers are in brackets. None of them is approved.

- Do the existing chests stay predictable, with random drops only from new
  sources? (Yes.)
- Should the existing 10-Mark research unlock the first automaton and replace
  the old automatic pickaxe, for new games only? (Yes.)
- Does Excavation stay free of enemies? (Assumed so.)
- Should every purchase save at once? (Stage 1 keeps the earlier mix.)
- Is an alloy the intended two-ore bar, and is it fine that Palecopper and
  Duskcobalt are in no alloy?
- Balance and pacing numbers are placeholders.
