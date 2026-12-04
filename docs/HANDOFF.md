# Handoff

Read this, `AGENTS.md`, `docs/GAME_DESIGN.md` and `docs/ARCHITECTURE.md` before
editing. Agent roles are in `.claude/agents/`. Update this file when a stage ends
or when you stop partway.

Next AI: read [the current state and staged plan](development/CURRENT-STATE-2026-12-02.md)
for status, verification, queued stages and the separate bridge task.

Current component work: 2026-12-02, `design/component-supply-chains`: Stage 2 is
complete after final verification. Read the [final report](development/COMPONENT-STAGE2-2026-12-02.md).
All work is local. Stop before Stage 3 or the separately queued bridge feature;
no new feature, push, PR or merge is authorized by this completion report.

Historical release note: 2026-11-30, on `progression/world1`: the shared UI design
(`docs/UI_DESIGN.md`), Forge-only smelting, saved Bastion runs with pause, resume
and recovery, Settings, Open all, veins, and Bastion tiers that can all be
cleared. Progression work is limited to World 1 and follows
`docs/PROGRESSION_PLAN.md`: phase 1 is built, phases 2-6 are not. Godot checks
run on the pull request in CI (4.4.1).

## 2026-12-01: Stage 2 authorized, local prerequisite integration

Owner said “go” after the separately approved level-based Reforge change. That
change (`22895bc`) replaces the old floor-pay-anchor prerequisite and is applied
here as its own local commit before extraction. Combined import, all 56 suites
and startup passed on official Godot 4.4.1 (58/58 checks), with isolated saves.
Main is still `b24b937`; this is
a local prerequisite integration, not a push/merge. Preserve Stage 0/1 documents
and audit suite while also running the new level-Reforge suite. The approved
component layout is unchanged; the reward/progress fact now uses current player
level. Recipes/new features remain proposals until Stage 2 is complete and the
owner authorizes the next stage. Prestige/floor-limit component migration remains
last and requires separate permission. Keep all work local.

## 2026-12-01: local component audit and design, stopped after Stage 1

This branch `design/component-supply-chains` is based on main `b24b937` and has
no gameplay changes. Stage 0 audit commit is `e4c2032`; Stage 1 is document only.
The owner explicitly requires **local commits only**, no push/PR/merge, and a
stop after Stage 1. Do not begin Stage 2 without a new instruction. Stage 2 also
requires a separate Reforge pay-anchor change, which is absent on this baseline;
Reforge/floor-limit movement must be last and needs separate permission.

Read [the live audit](development/COMPONENT-AUDIT-2026-12-01.md) and
[the component/chain proposal](development/COMPONENT-CHAIN-DESIGN-2026-12-01.md).
The tool maps 152 resource identities and 600 operations; resource IDs in its
report are audit labels, not renamed save keys. Stage 0 passed import, all 55
suites and startup under official Godot 4.4.1 with scratch HOME/XDG directories.
The proposal is not approval of recipes, batching, installation timers or
save compatibility changes. It ends with owner decisions and measurement risks.
Existing Reforge/guardian/XP/floor/unlock/save behavior is unchanged. The separate
unfinished mixed-ore work is outside this worktree and is not part of this task.
## 2026-12-01: local current-level Reforge change

On `fix/level-reforge`, based on main `b24b937`: owner changed Reforge to current
player level, approved level15/8Temper → level30/16 with continued growth and
existing first Bastion-wave requirement. This replaces the previously proposed
floor-pay anchor. Prices, XP costs, floors, guardian rewards and owned progress
are unchanged. Optional Bench level target preserves legacy floor payload.
[Rules, save compatibility and measurements](development/LEVEL-REFORGE-2026-12-01.md).
Local commits only: no push/PR/merge. The component-plan worktree remains separate;
this is not Stage 2 extraction. Older readers may reject newly earned level pay.

## 2026-12-01: newer integration checkpoint

This dated section supersedes the older status paragraph above. The minimum
World 1 systems, cultivation, Bastion tactics, completion, stepped catch-up,
large-decimal health, balance registries and the phone panel changes are now
on main through PRs #43 and #44. World 1 still ends at floor 30.

PR #45 merged distinct ore identities, random saved automaton
travel and direct Guardian access from the mine. The browser audio prototype is
`tools/hollow_soundboard.html`; open it directly and enable audio. It is not yet
connected to Godot gameplay. Its registries, controls and JSON export are all
self-contained. The default activity pace was slowed after owner feedback.

See [the integration evidence](development/INTEGRATION-2026-12-01.md) and
[the audio notes](development/AUDIO-PROTOTYPE.md). The prose setting sample is
[SETTING-SAMPLE.md](SETTING-SAMPLE.md); the [extended atmosphere draft](WORLD_ATMOSPHERE.md)
now covers all 510 floors, 102 areas and 170 guardian thresholds. It is proposed
setting and sound, not new playable content. Earlier stage notes below remain
historical and should not be used as a current missing-system checklist.

## 2026-12-01: local Reach and pacing follow-up

Reach now requires nearby rocks (1.5 logical grid spacings), so isolated distant
rocks require another walk. Prices and save formats are unchanged. Campaign
reports separate target floors and record before/after Reforge snapshots.
See [the pacing evidence](development/PACING-2026-12-01.md) for equal-hour
comparisons and remaining timing misses; these are automated policies, not a
human playthrough.

## Where things stand

The owner asked for every missing system to be added. The work is split into
stages, each its own branch and pull request.

| Stage | Content | Status |
|---|---|---|
| 1 | One entry point for player actions | Merged (#28) |
| 2 | Stronger save format and time tracking | Merged (#29) |
| 3 | Unlocks, statistics, navigation | Merged (#30, #31) |
| 4 | Player level and XP (first stage a player will notice) | Merged (#32) |
| 5 | Geodes: earned-only random drops, shown odds, bad-luck limits | Merged (#33) |
| 6 | Timed jobs (built as Research) | Merged (#34) |
| 7 | Selling for gold, contracts | Merged (#35) |
| 8 | Guardian fights | Merged (#36) |
| 9 | Bombs and veins (blast kegs and Lode) | Merged (#37) |
| 10 | Rest of the prestige shop (the Bench), automatic Reforge | Merged (#38) |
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
- A Reforge resets the player level.
- Locked features are shown greyed out, with the goal needed to unlock them.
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

The roadmap added by #25 disagreed with two owner decisions. On 2026-11-30 the
owner confirmed that those decisions stand: world 1 is floors 1-30, and every
missing system is to be added. See the dated correction at the end of
`docs/IMPLEMENTATION.md`.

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

## Stage 3: navigation, unlocks and statistics

### Navigation

The owner asked for a main menu button, three other
screens that can be pinned to the bottom bar and told apart by their icons, and
every other screen inside the main menu.

| File | Role |
|---|---|
| `domains/screens.gd` | Screen ids, titles, default pins and pin rules |
| `ui/nav_bar.gd` | Bottom bar: the pinned screens, then Main menu |
| `ui/menu_page.gd` | Lists unpinned screens and chooses the pins |
| `ui/screen_button.gd` | Icon, caption and note, used by both |
| `art/shapes.gd` | The `nav.*` icons |
| `tests/screens.gd` | Pin rules, saving and unlock goals |
| `tests/screen_actions.gd` | Bar and menu controls, and that the bar stays on screen |

To add a screen:

1. Add its id and title to `domains/screens.gd`.
2. Add its page in `_build_ui` in `ui/main.gd`, in the same order as `IDS` and
   before Main menu. The tab title must match.
3. Add a `nav.<id>` icon to `art/shapes.gd`, and list its id in `IDS` there. No
   point may be further than 1.2 from the centre.
4. The menu grid has three columns, and each tile is 132 high. Check the layout.
5. If it should start locked, add its rule and goal to `domains/unlocks.gd`.

Choices made while building it, which the owner has not confirmed: the default
pins are Excavation, Bastion and Forge; Main menu sits at the right end; new pins
go to the right; the bar may hold fewer than three; buttons show a caption under
the icon.

Each page scrolls when short of room. With the guide open in a new game on a
720 x 900 view (Godot 4.7.2), Excavation scrolls 62 units, Skills 21, Bastion 8
and Forge 5. With the guide paused, a game on floor 28 needs no scrolling. Touch
scrolling has not been tried on a device.

### Unlocks

`domains/unlocks.gd` holds every rule. Nothing about unlocking is saved: it is
worked out from the game, so a rule must never become false again. That includes
after a Reforge, which resets the pickaxe and the floor.

| Screen | Opens after | Goal shown |
|---|---|---|
| Automatons | The first pickaxe upgrade | Upgrade your pickaxe |
| Skills | The first Sigil Coffer (60 rocks) | Break 60 rocks, with progress |
| Reforge | Automatic mining or floor 15 | Research automatic mining, or reach floor 15 |

Every other screen is always open. A locked screen cannot be opened from the bar
or the menu, and cannot be newly pinned. One already on the bar stays there,
greyed, and can be taken off. This locks screens only, not controls inside a
screen.

### Statistics

| File | Role |
|---|---|
| `domains/statistics.gd` | Saved totals: ore, bars, Cogs, Marks and deepest floor ever |
| `ui/statistics_page.gd` | The screen; the other rows are read from the game |
| `tests/statistics.gd` | What counts, saving, Reforge and the screen |

- Totals are counted in `domains/excavation_session.gd` where the amounts are
  earned. They do not use `Game.acted`, which misses progress made by time.
  A new source of ore, bars, Cogs or Marks must call `stats.add`, or be left out
  on purpose.
- Salvage Cache supplies and the bars paid for Bastion milestones are not counted.
- Totals start at zero in earlier saves, and so do the two time rows in saves
  from before stage 2. The screen says so.
- "Time played" is simulated time, so developer speed counts ten times over.
- Reforge keeps all of it.

The thresholds, the rows shown and what counts were chosen while building and
the owner has not confirmed them.

## Stage 4: player level

The rules and numbers are in the dated player level sections of
`docs/GAME_DESIGN.md` and `docs/ARCHITECTURE.md`.

| File | Role |
|---|---|
| `domains/player_level.gd` | XP per rock and level costs |
| `domains/mining/upgrades.gd` | `unlock` levels, the three new tracks and the Field kit tab |
| `domains/excavation_session.gd` | `xp`, earning it and the new bonuses |
| `ui/main.gd` | Level bar, greyed waiting cards and the new tab |
| `tests/player_level.gd` | Rules, earning, gates, effects, Reforge and saves |
| `tests/screen_actions.gd` | Level bar, greyed cards and one row for each tab |

To add something that a level opens: give its track an `unlock` level. Do not use
the level for a screen or anything else that must stay open, because a Reforge
lowers it. A new track also needs an effect text in `ui/main.gd`, a place in
`Reforge.RESET` or `KEPT`, and a name in `LATER_LEVELS` in
`persistence/excavation_save.gd` so that older saves still load.

The new purchases have their own tab because six cards in two rows put the second
row below the fold. At 720 x 900 (Godot 4.7.2, a game with level 16 and deepest floor 28),
no shop tab scrolls with the guide paused, and each scrolls 32 units with it open.

The owner decided that a Reforge resets the level. These were chosen while
building and are not confirmed: the unlock levels, the three new purchases and
their effects and prices, which purchases need no level, the XP numbers, the tab
name, and having no level-up message (the bar names what opens next). Not tried
on a phone.

## Stage 5: Geodes

The rules and numbers are in the dated geode sections of `docs/GAME_DESIGN.md`
and `docs/ARCHITECTURE.md`.

| File | Role |
|---|---|
| `domains/vault/geodes.gd` | Finding, rarity, contents, both limits and saving |
| `domains/excavation_session.gd` | Rolls where a rock breaks; `open_geode()` and `geode_amount()` |
| `ui/geode_page.gd` | The Geodes screen |
| `art/chest_meter.gd` | The three meters on the mine floor |
| `tests/geodes.gd` | Pinned results, limits, online and offline, Reforge and saves |

To add a kind of reward, such as cards: add it to `KINDS`, handle it in
`geode_amount()` and `open_geode()`, and describe it in `ui/geode_page.gd`.
This changes the contents of geodes that existing saves have not opened.

A save from before geodes that also has no seed counts offline rocks before its
seed is picked. Opening a geode saves at once, which keeps the seed.

The owner approved earned-only drops, shown odds and a bad-luck limit. The name,
rarity levels, odds, limits and rewards were chosen while building and are not
confirmed. Not tried on a phone.

## Stage 6: Research

The projects and rules are in the dated research sections of
`docs/GAME_DESIGN.md` and `docs/ARCHITECTURE.md`.

| File | Role |
|---|---|
| `domains/research/research.gd` | Projects, queue, cancelling, progress and saving |
| `domains/excavation_session.gd` | Advances research and applies its bonuses |
| `persistence/excavation_save.gd` | `offline_limit()` and the optional field |
| `ui/research_page.gd` | The Research screen |
| `tests/research.gd` | Queue, prerequisites, refunds, effects, Reforge, saves and time away |

To add a project, add a line to `PROJECTS` after everything it needs. Never
rename or reuse an id: saves hold ids. A new kind of effect also needs words in
`EFFECT_TEXT` and a place in the session that reads `research.bonus()`.

"Timed jobs" in the stage plan had no definition. It was built as the design
document's research graph with a timed queue. Nothing here is confirmed by the
owner: the whole shape, the numbers, the floor 4 unlock and the refund rule.
Not tried on a phone.

## Stage 7: Market

Rules and numbers are in the dated Market sections of `docs/GAME_DESIGN.md` and
`docs/ARCHITECTURE.md`.

| File | Role |
|---|---|
| `domains/market/market.gd` | Prices, selling, gear, contracts and saving |
| `domains/excavation_session.gd` | The three actions and where the bonuses apply |
| `domains/prestige/reforge.gd` | Resets the market |
| `ui/market_page.gd` | The Market screen |
| `tests/market.gd` | Selling, gear, contracts, Reforge and saves |

To add gear, add a line to `GEAR` with an effect the session already reads. Saves
hold gear ids, so never rename one. Nothing here is confirmed by the owner. There
is no separate contract currency: a filled contract gives its bonus directly.
The balance has not been played through. Not tried on a phone.

## Stage 8: Guardians

Rules and numbers are in the dated Guardians sections of `docs/GAME_DESIGN.md` and
`docs/ARCHITECTURE.md`.

| File | Role |
|---|---|
| `domains/mining/guardians.gd` | Rules, fight, rewards and saving |
| `domains/mining/grid.gd` | The `ceiling` that stops the dig at a gate |
| `domains/excavation_session.gd` | The action, the tick and the reward |
| `domains/prestige/reforge.gd` | Keeps beaten guardians and stops a fight |
| `ui/guardian_panel.gd` | The panel on the mine floor |
| `art/mine_floor.gd` | `bottom_lane` keeps rocks and messages above the panel |
| `tests/guardians.gd` | Gate, fights, rewards, saves and Reforge |
| `tests/screen_actions.gd` | The panel, its button, the win message and its place |

The panel shows once the dig reaches an unbeaten guardian, on any floor after
that, until the guardian falls. It has no screen of its own and no statistics rows.

On the 720 by 900 view the mine floor is already at its smallest, so the rocks are
about a fifth smaller while the panel shows. The numbers are placeholders, the
balance has not been played through and the panel has not been tried on a phone.

## Stage 9: Lode and blast kegs

Rules and numbers are in the dated Lode sections of `docs/GAME_DESIGN.md` and
`docs/ARCHITECTURE.md`.

- Rules: `domains/mining/lodes.gd` and `kegs.gd`, covered by `tests/lodes.gd`.
- The Lode screen (`ui/lode_page.gd`) is locked until Lode reading is researched
  and shows the upgrades, kegs, chances and both limits.
- Marked rocks carry one, two or three crystals. A find of five or more is
  announced on the mine floor, but Lode gathered while away is not.
- The keg button sits in the Excavation crafting row and is greyed out with its
  goal before floor 6.

Not done: the balance has not been played through and nothing has been tried on a
phone.

## Stage 10: the Bench and automatic Reforge

Rules and numbers are in the dated Bench sections of `docs/GAME_DESIGN.md` and
`docs/ARCHITECTURE.md`.

- Rules: `domains/prestige/bench.gd`, covered by `tests/bench.gd`.
- The Bench is the third view of the Reforge screen (`ui/reforge_page.gd`).
- An automatic Reforge is announced on the mine floor and saved at once.

Not done: the balance has not been played through and nothing has been tried on a
phone.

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

## 2026-12-02: Stage 2 in progress — Statistics

Local component branch includes level-based Reforge prerequisite `9640c55`.
Statistics extraction retains saved keys and behavior; 61/61 official Godot 4.4.1
checks pass, synthetic before/after save traces and seed-77 two-cycle pacing match.
[Evidence and migration](development/COMPONENTS-2026-12-02.md#statistics-extraction).
Next: Chests, then remaining approved owners, one checked commit each. Reforge/
floor-limit migration remains last and requires permission. No Stage 3 features,
push, PR or merge.

## 2026-12-02: Stage 2 in progress — Chests

Statistics is local commit `d42da16`. Chests is extracted next with its original
saved section and reward behavior. Official Godot 4.4.1 import, 60 suites and
startup pass (62/62); pre-change save traces and same-seed pacing match.
[Review and evidence](development/COMPONENTS-2026-12-02.md#chests-and-sigils-extraction). Phone-size Finds/
Statistics captures inspected outside repo. Next: Geodes, including moving its
shared stateless draw out of the owner so other systems need not import it.
Stage 2 remains incomplete; no new chain features or push/PR/merge.

## 2026-12-02: Stage 2 in progress — Geodes

Chests is local commit `3e3a84d`. Geodes is extracted with shared draw/probability
math moved unchanged into core. Official Godot 4.4.1 import, 61 suites and startup
pass (63/63), eight historical whole-save traces match, and same-seed pacing is
byte-identical. [Review and evidence](development/COMPONENTS-2026-12-02.md#geodes-extraction).
Phone Geodes capture inspected outside repo. Next: Lode, then Kegs and Veins.
No new chains or push/PR/merge; final prestige/floor-limit move needs permission.

## 2026-12-02: Stage 2 in progress — Lode

Geodes is local commit `e623291`. Lode is extracted with unchanged slot numbering,
pity, effects and saved section. Four additional historical whole-save traces
match; pacing remains byte-identical. [Migration and check evidence](development/COMPONENTS-2026-12-02.md#lode-extraction).
Phone Lode capture inspected outside repo. Interrupted full verification was
restarted after server recovery; only the completed run may be counted. Next:
Kegs, using primitive Lode-effect facts, then Veins. No new chains or push/PR/merge.
Final prestige/floor-limit migration remains last and needs permission.

## 2026-12-02: Stage 2 in progress — Kegs

Lode is local commit `cc39eb4` (64/64 official Godot 4.4.1 checks). Kegs now owns
stock/refill/throw state and consumes primitive effect facts. Original Farm fills,
Jobs grants, saved types, RNG and scheduling remain. Four more pre-change traces
and same-seed pacing match. [Review and verification](development/COMPONENTS-2026-12-02.md#kegs-extraction).
Phone mine capture inspected outside repo. Next: Veins, including replacing its
live Forge-stock mutation with a narrow public stock-payment port. This is
existing survey behavior, not new recipes. No new chains or push/PR/merge.
Final prestige/floor-limit migration remains last and needs permission.

## 2026-12-02: Stage 2 in progress — Veins

Kegs is local commit `d143eb2` (65/65 official Godot 4.4.1 checks). Veins now owns
all its state and uses a narrow existing-stock payment port for original surveys.
Twenty historical whole-save traces/news match and pacing stays byte-identical.
[Migration and evidence](development/COMPONENTS-2026-12-02.md#veins-extraction). Phone Veins
capture inspected outside repo. Next: venture Wallet, then Finds, Ranks, Goals.
No new chain content or push/PR/merge. Stage 2 is not complete; final prestige/
floor-limit migration remains last and requires permission.

## 2026-12-02: Stage 2 in progress — venture Wallet

Veins is local commit `6475f49` (66/66 official Godot 4.4.1 checks). The venture
Wallet is extracted with unchanged IDs and nested saved data. Twenty-four
historical whole-save traces match and pacing stays byte-identical.
[Migration and evidence](development/COMPONENTS-2026-12-02.md#venture-wallet-extraction).
Next: Finds, then Ranks/Goals individually. No new chains or push/PR/merge.
Stage 2 remains incomplete; final prestige/floor-limit migration needs permission.

## 2026-12-02: Stage 2 in progress — Finds

Wallet is local commit `08b0300` (67/67 official Godot 4.4.1 checks). Finds now owns
its eight private fields and rules. Synchronous per-change signals preserve old
combined effect timing and Goals-first order. Twenty-eight historical whole-save
traces match and pacing remains byte-identical.
[Migration and evidence](development/COMPONENTS-2026-12-02.md#finds-extraction). Cards/Collections
phone captures inspected outside repo. Next: Ranks, then Goals individually. No
new chains or push/PR/merge; final prestige/floor-limit migration needs permission.

## 2026-12-02: Stage 2 in progress — permanent venture ranks

Finds is local commit `f1c512c` (68/68 official Godot 4.4.1 checks). Ranks now owns
its private level map, costs and prerequisite logic using detached facts and an
adapter to existing job payments. Import, 67 suites and startup pass (69/69);
thirty-two historical whole-save traces and same-seed pacing match.
[Migration and evidence](development/COMPONENTS-2026-12-02.md#permanent-venture-ranks-extraction). Phone rank rows
inspected outside repo. Next: Goals, including its trials and logs. No new chain
content or push/PR/merge. Final prestige/floor-limit migration needs permission.

## 2026-12-02: Stage 2 in progress — Goals

Ranks is local commit `ca13edb` (69/69 official Godot 4.4.1 checks). Goals now owns
its thirteen private fields, trial rules, claims and retained run history. World
binds primitive facts, currency/history capabilities and current-provider reset.
Import, 68 suites and startup pass (70/70), with thirty-six historical whole-save
traces and identical same-seed pacing. A monolithic check runner was interrupted;
the completed grouped rerun supplies the recorded results.
[Migration and evidence](development/COMPONENTS-2026-12-02.md#goals-extraction). Challenges and
Records phone/desktop projections inspected outside repo, fresh and progressed;
fresh views are fixture-rendered below their unchanged normal navigation gates.
Next: Jobs, then Farm, preserving wake/resume/pool and callback order. Stage 2 is
incomplete. No new chains or push/PR/merge. Final prestige/floor-limit migration
remains last and requires permission.

## 2026-12-02: Stage 2 in progress — Jobs

Goals is local commit `6496a28` (70/70 official Godot 4.4.1 checks). Jobs now owns
its six private fields, queues/repeats/pools, clocks, claims and spell effects.
World binds live primitive facts, the old cost adapter and preflighted ordered
reward/event delivery. Farm provisions call public timer/rest operations.
Import, 69 suites and startup pass (71/71); the resource-audit payout anchor was
updated and its failed check rerun. Forty historical whole-save/UI traces match;
seed-77 two-cycle handoff pacing remains byte-identical (15.2 and 7.0 minutes).
[Migration and evidence](development/COMPONENTS-2026-12-02.md#jobs-extraction). Supplies and
Arcanum phone/desktop projections inspected outside repo, fresh and progressed.
Existing crate/foundry/survey bar payouts remain unchanged; no new chains.
Next: Farm. Stage 2 remains incomplete. No push, PR or merge; final prestige/
floor-limit migration remains last and still needs permission.

## 2026-12-02: Stage 2 in progress — Farm

Jobs is local commit `3fb310c` (71/71 official Godot 4.4.1 checks). Farm now owns
its ten saved fields plus transient away/effect state. World supplies primitive
facts, existing payments, saved-tier refunds and existing provision actions.
Separate direct/combined effect signals preserve original callback timing.
Import, 70 suites and startup pass (72/72); one group's final suite was interrupted
and rerun after retaining its completed check results. Forty-six historical
whole-save/UI traces and seed-77 handoff pacing match (15.2 and 7.0 minutes).
[Migration and evidence](development/COMPONENTS-2026-12-02.md#farm-extraction). Phone/desktop
Cultivation and Provisions projections inspected outside repo, fresh/progressed.
Fixtures use World/serializers; no production state setters. New chains and Stage 3
remain deferred. Next: Market, then Research. Stage 2 remains incomplete. No push,
PR or merge; final prestige/floor-limit migration still requires permission.

## 2026-12-02: Stage 2 in progress — Market

Farm is local commit `64ba301` (72/72 official Godot 4.4.1 checks). Market now owns
four private fields and original sale/purchase/contract rules. World binds live
stock/effect facts and atomic debits; UI/Ledger use detached queries. The original
Reforge reset changes only its Market factory call and Gold projection, with no
prestige rules moved. Import, 71 suites and startup pass (73/73); fifty-one
historical whole-save/quote traces and seed-77 pacing remain identical.
[Migration and evidence](development/COMPONENTS-2026-12-02.md#market-extraction). Fresh/progressed
Market phone/desktop captures inspected outside repo. Next: Research; continue
without routine confirmations. No new features or push/PR/merge. Stage 2 remains
incomplete; prestige/floor-limit extraction stays last and requires permission.

## 2026-12-02 — Stage 2 Research owner

Fourteen existing systems extracted. Research owns finished projects, paid queue
and progress behind public projections and a World-bound payment/gate contract.
No behavior, numbers, save keys or types changed. Full 74/74 checks passed on
Godot 4.4.1; all 57 historical whole-save traces and seed-77 two-cycle pacing
match. Phone/desktop fresh/progressed captures inspected outside the repository.
See [Research report](development/COMPONENTS-2026-12-02.md#research-extraction).
Next: Level, Skills, Guide/navigation; Stage 2 remains incomplete. Prestige and
floor-limit ownership move last, with explicit permission. Local commits only.

## 2026-12-02 — Stage 2 Level owner

Fifteen existing systems extracted. Level owns numeric XP; guardian earning limits
and prestige rules remain in place. All 75 required checks passed on Godot 4.4.1,
66 historical whole-save traces match and seed-77 pacing is byte-identical.
Fresh/progressed phone and desktop mine captures inspected outside the repository.
See [Level report](development/COMPONENTS-2026-12-02.md#level-extraction). Next: Skills,
Guide/navigation. No new features; prestige/floor-limit extraction remains last.

## 2026-12-02 — Stage 2 Skills owner

Sixteen existing systems extracted. Skills owns the purchased tree; points remain
derived. No behavior or saved-format changes. All 76 required checks passed on
Godot 4.4.1; 73 historical whole-save traces and same-seed pacing match.
Fresh/progressed phone and desktop Skills captures inspected outside the repo.
See [Skills report](development/COMPONENTS-2026-12-02.md#skills-extraction).
Next: Guide, then navigation. Stage 2 remains incomplete; local commits only.

## 2026-12-02 — Stage 2 Guide owner

Seventeen owners extracted. Guide owns step/pause and observes primitive facts;
its UI-triggered advancement and saved map remain unchanged. All 77 required
checks passed on Godot 4.4.1; 80 whole-save traces and same-seed pacing match.
Fresh/progressed phone/desktop guide captures inspected outside the repository.
See [Guide report](development/COMPONENTS-2026-12-02.md#guide-extraction).
Next: navigation, then Automatons. Stage 2 remains incomplete; local commits only.

## 2026-12-02 — Stage 2 Navigation owner

Eighteen owners extracted. Navigation owns pins/access/fresh; saved keys, unlock
rules and migration order remain identical. Reforge only updates classification
metadata to name the retained owner. All 78 required checks passed on Godot 4.4.1;
86 whole-save traces and same-seed pacing match. Fresh/progressed phone/desktop
menu captures inspected outside the repo.
See [Navigation report](development/COMPONENTS-2026-12-02.md#navigation-extraction).
Next: Automatons. Stage 2 remains incomplete; prestige/floor-limit ownership last.

## 2026-12-02 — Stage 2 Automatons owner

Nineteen owners extracted. Automatons owns Cogs, upgrades, shells, routes/RNG and
movement clocks behind public methods. Saved sections, per-unit effect timing,
prices and walking behavior remain unchanged. All 79 final required checks passed
on Godot 4.4.1; 93 historical whole-save traces and same-seed pacing match.
Fresh/progressed phone/desktop captures inspected outside the repository.
See [Automatons report](development/COMPONENTS-2026-12-02.md#automatons-extraction).
Next: Mining, Forge and Guardians. Stage 2 remains incomplete; prestige/floor-limit
ownership stays last. Local commits only; no new features or supply chains.

## 2026-12-02 — Stage 2 Forge owner; floor-limit-dependent moves deferred

Twenty owners extracted. Forge owns stocks, batches/timer and alloys; an atomic
ore port wraps current legacy Mining. Saved keys/types and manual production
remain unchanged. All 80 required checks passed on Godot 4.4.1; 101 historical
whole-save traces and same-seed pacing match. Fresh/progressed phone/desktop Forge
captures inspected outside the repository.
See [Forge report](development/COMPONENTS-2026-12-02.md#forge-extraction).
Mining is pending because its state/policy overlaps the explicitly reserved final
floor-limit checkpoint. Independent review recommends completing other owners
first. Audit Guardians next for the same overlap, then Bastion/Tactics and aggregate
persistence. Stage 2 remains incomplete; no new features, pushes, PRs or merges.

## 2026-12-02 — Stage 2 Bastion private package

Twenty-one owners extracted. Bastion has a sole public interface with private
combat/codec helpers. Original math, schema, events and payouts remain unchanged.
Production cannot import its test harness or private helpers; existing white-box
scenarios use the package-owned test API. All 81 final checks passed on Godot 4.4.1;
109 whole-save traces and seed-77 pacing match. Phone/desktop fresh/progressed
Bastion captures inspected outside the repository.
See [Bastion report](development/COMPONENTS-2026-12-02.md#bastion-extraction).
Next: Tactics and unblocked persistence work. Mining/Guardians and prestige/floor-
limit ownership remain reserved for the explicit final checkpoint. Stage 2 is
incomplete; no new features, pushes, PRs or merges.

## 2026-12-02 — Stage 2 Tactics owner

Twenty-two owners extracted. Tactics state and rules use primitive live read,
payment, reward and action ports. Saves, drop streams and callback order remain
unchanged. All 82 required checks passed on official Godot 4.4.1; 115 historical
whole-save/action/view traces and seed-77 pacing match. Independent review approved;
fresh/progressed phone/desktop captures inspected outside the repository.
See [Tactics report](development/COMPONENTS-2026-12-02.md#tactics-extraction).
Next: persistence audit and remaining Stage 2 ownership. No new features,
pushes, PRs or merges. Stage 2 remains incomplete.

## 2026-12-02 — Stage 2 Guardians owner and remaining checkpoint waiver

Twenty-three owners extracted. Guardians owns combat/defeat state with primitive
facts and unchanged ceiling/reward/save rules. The newer instruction to continue
without asking authorizes remaining behavior-identical Stage 2 moves; the old
reserved checkpoint is superseded. Stage 3 is still gated. Persistence follows
Mining and Prestige serializers rather than introducing a partial IO layer first.
All 83 required checks passed on official Godot 4.4.1; 123 historical traces and
seed-77 pacing match. Independent review approved after a missing-provider fix.
Fresh/progressed phone/desktop roster and encounter captures inspected externally.
See [Guardians report](development/COMPONENTS-2026-12-02.md#guardians-extraction).
Next: Mining, Prestige including Bench/Heirlooms, aggregate persistence and clock/
away ownership audit. Stage 2 remains incomplete. No new chains, pushes or merges.

## 2026-12-02 — Stage 2 Mining owner

Twenty-four owners extracted. Mining owns rocks/ores/floors, pickaxe/tool levels,
critical stream, automatic mining and refill clocks. Live primitive contracts
preserve per-hit rewards/effects and existing phases; flat save fragments and
Reforge retention are unchanged. All 84 required checks passed on official Godot
4.4.1; 133 historical traces and seed-77 pacing match. Independent review approved
after completing missing-provider payment preflight. Fresh/progressed Mine/Forge
phone/desktop captures inspected externally.
See [Mining report](development/COMPONENTS-2026-12-02.md#mining-extraction).
Next: Prestige/Bench/Heirlooms and aggregate persistence/clock/away ownership audit.
Stage 2 is incomplete; Stage 3 remains gated. No pushes, PRs or merges.

## 2026-12-02 — Stage 2 Bench owner

Twenty-five owners extracted. Bench upgrades/settings have private state and
public payment/timing/save interfaces; Reforge pay remains level-based and all
behavior stays unchanged. All 85 required checks passed on official Godot 4.4.1;
139 historical traces and seed-77 pacing match. Independent review approved and
fresh/progressed phone/desktop Bench captures inspected outside the repository.
See [Bench report](development/COMPONENTS-2026-12-02.md#bench-extraction).
Next: Temper/Heirlooms/Reforge, aggregate persistence/clock/away ownership, final
architecture audit. Stage 2 is incomplete; no features, pushes, PRs or merges.

## 2026-12-02 — Stage 2 Prestige owner

Twenty-six owners extracted. Temper/Heirlooms/Reforge use private state, primitive
facts and ordered World reset callbacks. Pay stays level-based; saved data, RNG,
prices and reset order match. Missing epoch/seed providers safely disable dependent
ties. All 86 required checks passed on official Godot 4.4.1; 149 historical traces
and seed-77 pacing match. Independent review approved and fresh/progressed phone/
desktop Reforge/Heirloom captures inspected externally.
See [Prestige report](development/COMPONENTS-2026-12-02.md#prestige-extraction).
Next: monotonic clock, aggregate persistence/away composition and final ownership
and dependency audit. Stage 2 is incomplete. No features, pushes, PRs or merges.

## 2026-12-02 — Stage 2 Clock owner

Twenty-seven owners extracted. Clock owns monotonic total/away ticks; UTC cursors
remain persistence. Saved bytes, completion credit and Reforge retention match.
All 87 checks passed on official Godot 4.4.1; 157 historical traces and seed-77
pacing match. Independent review approved; fresh/progressed Statistics/Bench
phone/desktop captures inspected externally.
See [Clock report](development/COMPONENTS-2026-12-02.md#clock-extraction).
Next: preferences, persistence, Completion projection, shared composition and final
audit. Continue autonomously within Stage 2; stop before new features. No pushes,
PRs or merges.

## 2026-12-02 — Stage 2 Preferences owner

Twenty-eight owners extracted. Device preferences have independent IO and tolerant
JSON restoration, preserving defaults and their separate file. Independent review
approved. Full check/pacing results are recorded in the linked report.
See [Preferences report](development/COMPONENTS-2026-12-02.md#preferences-extraction).
Continue with Completion projection, persistence and final shared composition;
Stage 2 remains incomplete. No new features, pushes, PRs or merges.

## 2026-12-02 — Stage 2 Completion projection

Twenty-nine owners declared. Completion is a stateless projection of detached
facts, shared by the existing Statistics/Records facades. Weighting, clamping and
rounding match; no save section or screen added. Independent review approved.
See [Completion report](development/COMPONENTS-2026-12-02.md#completion-extraction).
Continue with aggregate persistence and final shared composition; Stage 2 remains
incomplete. No new features, pushes, PRs or merges.

## 2026-12-02 — Stage 2 Persistence owner

Thirty owners declared. Persistence owns IO/recovery/revision/UTC budgets; World
owns unchanged flat dispatch through transient ports. No saved schema changes.
Independent review approved after extending private/alias/opaque payload guards.
See [Persistence report](development/COMPONENTS-2026-12-02.md#persistence-extraction).
Continue with final Session/venture effects/events/unlock composition audit.
Stage 2 remains incomplete; no new features, pushes, PRs or merges.

## 2026-12-02 — Stage 2 complete

Thirty component boundaries and final World composition are complete. Session is
a forwarding facade; effects/events/costs/unlocks/restore dispatch retain original
order. No new features, currencies, screens, save keys or progression changes.
All 91 required checks passed on official Godot 4.4.1; 180 historical game/IO traces
and nine device traces match. Seed-77 pacing is byte-identical to the original
Stage 2 baseline (15.2/7.0 minutes). Independent review approved. Fresh/progressed
phone/desktop Mine/Bench captures inspected outside the repository.
See [final report](development/COMPONENT-STAGE2-2026-12-02.md) for exact evidence,
known historical verification mistakes and limits. No real saves accessed. No
push, PR or merge. Stop here before Stage 3 or queued currency/bridge features.
