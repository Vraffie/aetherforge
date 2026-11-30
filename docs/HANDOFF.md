# Handoff

Read this, `AGENTS.md`, `docs/GAME_DESIGN.md` and `docs/ARCHITECTURE.md` before
editing. Agent roles are in `.claude/agents/`. Update this file when a stage ends
or when you stop partway.

Last updated: 2026-11-30, end of stage 1.

## Where things stand

The owner asked for every missing system to be added. The work is split into
stages, each its own branch and pull request.

| Stage | Content | Status |
|---|---|---|
| 1 | One entry point for player actions | Built (this change) |
| 2 | Stronger save format and time tracking | **Next** |
| 3 | Unlocks, statistics, navigation | |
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
  progress, five rotating backups, anomalies, astronomy, spellcraft,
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

## Open pull requests that touch the same code

As of this update, #25 (roadmap document), #26 (first-cycle and offline time
fixes) and #27 (guided start, stacked on #26) are open. They belong to other
work; check with the owner before merging or changing them. #22 is also open;
leave it alone.

A trial merge with stage 1 showed that #25 and #26 merge cleanly. **#27 needs
the steps below** after whichever side merges second. With them applied to a
trial merge of #27 at `f9f8b61`, all 24 test suites passed on Godot 4.7.2.
Import and startup were not checked separately on that trial merge.

1. `.github/workflows/headless.yml` is the only text conflict. Keep every suite
   name from both sides: `guided_start`, `screen_actions` and `actions`.
2. `tests/screen_actions.gd`: the guide saves whenever a step advances, which
   upsets the save counts. After `main.set_process(false)` add
   `main.session.guide.step = main.session.guide.DONE`.
3. `simulation/game.gd`: add `"set_guide_paused": {"on": TYPE_BOOL}` and
   `"finish_guide": {}` to `ACTIONS`, add both to `SAVE_NOW`, and handle them:

   ```gdscript
   "set_guide_paused":
   	s.guide.paused = args.on
   	return true
   "finish_guide":
   	if s.guide.step != s.guide.PREVIEW:
   		return false
   	s.guide.step = s.guide.DONE
   	return true
   ```

4. `tests/actions.gd`: add both to `SAVES`; add `"finish_guide": {}` to the
   requests in `_refusals()`; in `_play_everything()`, before the loop over
   `Game.ACTIONS`:

   ```gdscript
   run.call("set_guide_paused", {"on": true})
   s.guide.step = s.guide.PREVIEW
   run.call("finish_guide")
   ```

5. `ui/main.gd`: in `_toggle_guide`, replace the body with
   `_do("set_guide_paused", {"on": not session.guide.paused})`. In
   `_guide_action`, replace the two lines that set `guide.step` and save with
   `_do("finish_guide")`.

After these steps, `guide.update(session)` is still called from the screen's
refresh and advances the guide there. It is a good candidate to move into
`Game`.

## Next: stage 2

Strengthen the save format and time tracking. Start from
`persistence/excavation_save.gd` (save version 6, with older versions read once
and never rewritten) and the offline handling in `ui/main.gd`. Look at #26
first, because it changes how offline time is accounted for. The design document
asks for five rotating backups, and the v0.5 section of `docs/ARCHITECTURE.md`
describes the proposed offline and clock rules. Server time is an unsettled
owner decision: do not decide it in code.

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
- Should offline progress run at half speed? (Yes; check #26.)
- Does Excavation stay free of enemies? (Assumed so.)
- Should every purchase save at once? (Stage 1 keeps the earlier mix.)
- Is an alloy the intended two-ore bar, and is it fine that Palecopper and
  Duskcobalt are in no alloy?
- Balance and pacing numbers are placeholders.
