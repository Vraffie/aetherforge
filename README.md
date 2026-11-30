# aetherforge
## Genre and positioning
Aetherforge is an incremental strategy game combining excavation, automatic tower defense, extensive research, resource collection and multi-layered prestige progression. Balance active gameplay with idle advancement as you unlock deeper regions and increasingly powerful upgrades.
Primary genres: incremental, idle, tower defense. Secondary: strategy, automation, resource management, collection. Dark fantasy is the setting and visual direction. RPG is not an official genre or marketing tag; progression mechanics alone do not define the game as an RPG.

## Play the current build

Run `godot --path .` from the repository root. CI uses Godot 4.4.1. See [setup and headless checks](docs/BOOTSTRAP.md).

New games open with an optional eight-step **Getting started** guide. Mine and refine your first bar, upgrade the pickaxe, claim an automaton, defend the Bastion, open a cache, research automatic mining and read the Reforge preview. Each objective advances when you do it, and the guide remembers your place when you close the game. Use **Pause getting started** in the Excavation Tools drawer to play freely and **Resume getting started** to return. Hover the current objective for instructions; its arrow opens the relevant screen or drawer. Older saves can opt in.

The Hollow has 30 floors, ten ores and their bars, and four alloys. Hold a rock to mine, refine your ore, then spend bars on your pickaxe. Start a tier 1 Bastion run and clear wave 1. Reach floor 15 to make your first Reforge, which pays 8 Temper there and 16 at floor 30. You can continue digging before you reset to earn more Temper. One Temper buys the Founder’s Maul, which improves the next dig.

The Swiss Industrial Workshop shell opens on Excavation: a seven-pillar desktop rail and a fixed **Mine / Forge / Bastion / Research / More** mobile bar. Secondary screens and Settings live in **Archive** (desktop) or **More** (mobile); future discoveries and their requirements remain in its catalog. Garden is visibly locked until cultivation is implemented. Earlier saved pin preferences are preserved for compatibility. The first automaton is free. The automatic pickaxe is a separate unlock costing ten Marks.

Excavation uses a 40 px HUD, an icon-only desktop rail and compact purchase rows
with funding fills, exact costs and quantified deltas. The 35% workshop inspector
becomes a scrollable drawer on phones. Excavation uses native geometric vector art, with **Tools / Finds / Crew** in its contextual inspector or mobile drawer. Refining is available in Tools and Forge. See the [desktop preview](docs/design-kit/previews/excavation-desktop.png), [phone preview](docs/design-kit/previews/excavation-mobile.png), and [future UI design contract](docs/UI_DESIGN.md). Secondary pages retain their existing components inside the shared shell.

### Saves and time away

The game saves to `excavation_save.json`: the version 6 game state inside a checked envelope. It keeps the previous save and four older backups spaced by ten minutes of simulated time. Saves of versions 1–6 made before the envelope are read when there is no newer save, and are never rewritten, so a build from before the envelope keeps its own save and does not see later progress. A later build's save with a newer format or content version is left alone, and saving is off until the game is updated. Returning after ten minutes advances mining and refining by five minutes of simulation, provided the relevant production was active. Up to four hours of absence counts per return; research and the Night Lantern raise that to eight at most. An active Bastion battle ends when the process closes. Permanent Bastion rewards survive a save.

### Development

The next playtest follows a fresh player through the first Reforge and the first purchase with Temper. Check whether they discover the Bastion requirement and understand what they will keep before confirming. The [design history](docs/GAME_DESIGN.md) covers earlier iterations and future regions. The [headless workflow](.github/workflows/headless.yml) lists the automated suites.

## Development entry points
- [Master directive](MASTER_PROMPT.md)
- [Active implementation plan](docs/IMPLEMENTATION.md)
- [Expansion roadmap](docs/EXPANSIONS.md)
- [The Hollow backlog](docs/releases/R0-THE-HOLLOW.md)
- [Commerce](docs/COMMERCE.md)
- [Release gates](docs/development/RELEASE_GATES.md)
- [UI design contract and visual checks](docs/UI_DESIGN.md)
