# aetherforge
## Genre and positioning
Aetherforge is an incremental strategy game combining excavation, automatic tower defense, extensive research, resource collection and multi-layered prestige progression. Balance active gameplay with idle advancement as you unlock deeper regions and increasingly powerful upgrades.
Primary genres: incremental, idle, tower defense. Secondary: strategy, automation, resource management, collection. Dark fantasy is the setting and visual direction. RPG is not an official genre or marketing tag; progression mechanics alone do not define the game as an RPG.

## Play the current build

Run `godot --path .` from the repository root. CI uses Godot 4.7.2. See [setup and headless checks](docs/BOOTSTRAP.md).

New games open with an optional eight-step **Getting started** guide. Mine and refine your first bar, upgrade the pickaxe, claim an automaton, defend the Bastion, open a cache, research automatic mining and read the Reforge preview. Each objective advances when you do it, and the guide remembers your place when you close the game. Use **Pause getting started** in the Excavation Tools drawer to play freely and **Resume getting started** to return. Hover the current objective for instructions; its arrow opens the relevant screen or drawer. Older saves can opt in.

The Hollow has 30 floors, ten ores and their bars, and four alloys. Hold a rock to mine, refine your ore, then spend bars on your pickaxe. Start a tier 1 Bastion run and clear wave 1. Reach player level 15 to make your first Reforge, which pays 8 Temper there and 16 at level 30. Rewards continue growing with level: 29 base Temper at level 55. The current run’s player level determines the reward; floor depth does not. One Temper buys the Founder’s Maul, which improves the next dig.

The Workshop shell has a seven-pillar desktop rail and a fixed phone bottom bar
with saved pins around Menu. Secondary screens and Settings remain accessible
from the menu. On phones, **At the mine** opens Tools, Finds or Crew as a panel;
Close returns to the mine. Desktop keeps the inspector beside the mine. Garden
opens with cultivation. The first automaton is free; the automatic pickaxe is a
separate research unlock costing ten Marks.

Each ore has its own silhouette and mineral structure, shared by the mine and
Forge. Automatons choose random live rocks and walk before mining; destinations,
travel and random state survive loading. The **Guardian** button on the mine
opens the existing encounter directly. See the [ore review sheet](docs/design-kit/previews/hollow-ores.png)
and [UI design contract](docs/UI_DESIGN.md).

The [procedural Hollow soundboard](tools/hollow_soundboard.html) opens directly
in a browser: one HTML file, no dependencies or audio files. Enable audio to
try floors 1–6 and export editable JSON recipes. This prototype is separate from
Godot gameplay audio. The [setting sample](docs/SETTING-SAMPLE.md) and
[full 510-floor atmosphere draft](docs/WORLD_ATMOSPHERE.md) describe proposed
setting and sound; later worlds are not playable content.

### Saves and time away

The game saves to `excavation_save.json`: the version 7 game state inside a checked envelope. It keeps the previous save and four older backups spaced by ten minutes of simulated time. Older saves made before the envelope are read when there is no newer save, and are never rewritten, so a build from before the envelope keeps its own save and does not see later progress. A later build's save with a newer format or content version is left alone, and saving is off until the game is updated. Returning after ten minutes advances mining and refining by five minutes of simulation, provided the relevant production was active. Up to four hours of absence counts per return; research and the Night Lantern raise that to eight at most. Active Bastion runs are saved and can be resumed, with no closed-app combat. Permanent Bastion rewards survive a save.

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
