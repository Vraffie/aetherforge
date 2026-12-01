# Guardian roster and integration

The roster contains 90 named procedural guardians, one every third floor from
floor 3 through floor 270. The current Hollow remains 30 floors: the first ten
fight using the existing rules; later guardians are viewable future encounters.
Combat statistics, unlocks and rewards for unbuilt floors are intentionally absent.

## Runtime interface

- `content/guardian_roster.gd`: `COUNT`, `NAMES`, and pure `entry(index)` metadata.
- `art/guardian_portrait.gd`: instantiate `GuardianPortrait.new()`, add to a Control
  container, then call `show_guardian(index, defeated, damage_fraction)`. It uses
  the shared palette. There are no raster runtime assets or simulation dependencies.
- `GuardianPortrait.geometry(index)` returns cached, deterministic polygon parts
  for inspection. Shared framing increases width and height at each successive index.
- Fifteen silhouette families have six escalating structural ranks. The first ten
  names match the existing guardian ladder; stable combat/unlock IDs are unchanged.
- `ui/guardian_screen.gd` reads the session and emits `challenge_requested`;
  `ui/main.gd` dispatches `Game.act` only while the shown guardian is the next one.
  It opens from the guardian panel and the Guardians page, never by itself.
  Browsing and resize operations never write progression.

## Review captures

[Desktop encounter](previews/guardian-desktop.png) ·
[Phone](previews/guardian-390.png) · [Tablet](previews/guardian-820.png) ·
[Tablet landscape](previews/guardian-1180.png) · [Final design](previews/guardian-final.png) ·
[Guardian list](previews/guardian-list-390.png)

Phones are portrait only, so there is no phone landscape capture.

| Sheet | Guardian numbers | Floors |
| --- | --- | --- |
| [Sheet 1](previews/roster-01.png) | 1–10 | 3–30 |
| [Sheet 2](previews/roster-02.png) | 11–20 | 33–60 |
| [Sheet 3](previews/roster-03.png) | 21–30 | 63–90 |
| [Sheet 4](previews/roster-04.png) | 31–40 | 93–120 |
| [Sheet 5](previews/roster-05.png) | 41–50 | 123–150 |
| [Sheet 6](previews/roster-06.png) | 51–60 | 153–180 |
| [Sheet 7](previews/roster-07.png) | 61–70 | 183–210 |
| [Sheet 8](previews/roster-08.png) | 71–80 | 213–240 |
| [Sheet 9](previews/roster-09.png) | 81–90 | 243–270 |

## Named encounters

| Guardian | Floor | Name | Availability |
| --- | --- | --- | --- |
| 1 | 3 | Rubble Warden | Current Hollow |
| 2 | 6 | Ledger Golem | Current Hollow |
| 3 | 9 | Seam Stalker | Current Hollow |
| 4 | 12 | Lodestone Brute | Current Hollow |
| 5 | 15 | Gearjaw | Current Hollow |
| 6 | 18 | Lamp Eater | Current Hollow |
| 7 | 21 | Clockwork Sentinel | Current Hollow |
| 8 | 24 | Deep Colossus | Current Hollow |
| 9 | 27 | Cinder Matriarch | Current Hollow |
| 10 | 30 | Heart of the Hollow | Current Hollow |
| 11 | 33 | Slag Reaper | Future floor |
| 12 | 36 | Gateback | Future floor |
| 13 | 39 | Bellwing | Future floor |
| 14 | 42 | The Buried Wake | Future floor |
| 15 | 45 | The First Anvil | Future floor |
| 16 | 48 | Basalt Marshal | Future floor |
| 17 | 51 | Graveplate | Future floor |
| 18 | 54 | The Fault Eater | Future floor |
| 19 | 57 | Shroudwing | Future floor |
| 20 | 60 | Thorn Regent | Future floor |
| 21 | 63 | The Silver Spiral | Future floor |
| 22 | 66 | Crucible Keeper | Future floor |
| 23 | 69 | Threefold Hunger | Future floor |
| 24 | 72 | Shard Matron | Future floor |
| 25 | 75 | The Broken Helm | Future floor |
| 26 | 78 | Ore Scythe | Future floor |
| 27 | 81 | Rampart Walker | Future floor |
| 28 | 84 | Vaultshriek | Future floor |
| 29 | 87 | The Sunken Spine | Future floor |
| 30 | 90 | The Hollow Colossus | Future floor |
| 31 | 93 | Obsidian Justiciar | Future floor |
| 32 | 96 | The Rivet King | Future floor |
| 33 | 99 | The Underjaw | Future floor |
| 34 | 102 | Mourning Mantle | Future floor |
| 35 | 105 | The Ironwood Crown | Future floor |
| 36 | 108 | The Black Helix | Future floor |
| 37 | 111 | Furnace Magistrate | Future floor |
| 38 | 114 | The Divided Throne | Future floor |
| 39 | 117 | Prism Widow | Future floor |
| 40 | 120 | Siegehorn | Future floor |
| 41 | 123 | The Pale Harvester | Future floor |
| 42 | 126 | Citadel of Feet | Future floor |
| 43 | 129 | Cathedral Wing | Future floor |
| 44 | 132 | The Mantle Swimmer | Future floor |
| 45 | 135 | The Molten Sovereign | Future floor |
| 46 | 138 | The Unbroken Watch | Future floor |
| 47 | 141 | Dreadcarapace | Future floor |
| 48 | 144 | Worldroot Devourer | Future floor |
| 49 | 147 | The Hanging Shroud | Future floor |
| 50 | 150 | The Crown of Knives | Future floor |
| 51 | 153 | The Endless Constrictor | Future floor |
| 52 | 156 | The Walking Foundry | Future floor |
| 53 | 159 | The Discordant Crown | Future floor |
| 54 | 162 | The Diamond Brood | Future floor |
| 55 | 165 | The Mountain's Brow | Future floor |
| 56 | 168 | The Last Harvest | Future floor |
| 57 | 171 | The Marching Keep | Future floor |
| 58 | 174 | The Vault Eclipser | Future floor |
| 59 | 177 | The Abyssal Procession | Future floor |
| 60 | 180 | The Iron Patriarch | Future floor |
| 61 | 183 | The Sepulchral Guard | Future floor |
| 62 | 186 | The Black Carapace | Future floor |
| 63 | 189 | Bedrock Hunger | Future floor |
| 64 | 192 | The Great Unravelling | Future floor |
| 65 | 195 | The Thorn Cathedral | Future floor |
| 66 | 198 | The Coil Beneath | Future floor |
| 67 | 201 | Heart of the Crucible | Future floor |
| 68 | 204 | The Many-Mouthed King | Future floor |
| 69 | 207 | The Weaver of Faults | Future floor |
| 70 | 210 | The Siege of Stone | Future floor |
| 71 | 213 | The Continental Blade | Future floor |
| 72 | 216 | The Buried Fortress | Future floor |
| 73 | 219 | The Wing That Seals | Future floor |
| 74 | 222 | The Trench Sovereign | Future floor |
| 75 | 225 | The Forge Eternal | Future floor |
| 76 | 228 | The Final Sentinel | Future floor |
| 77 | 231 | The Armoured Night | Future floor |
| 78 | 234 | The World Beneath | Future floor |
| 79 | 237 | The Last Eclipse | Future floor |
| 80 | 240 | The Crown Below All | Future floor |
| 81 | 243 | The Coil Around the World | Future floor |
| 82 | 246 | The Furnace Without End | Future floor |
| 83 | 249 | The Ninetyfold Hunger | Future floor |
| 84 | 252 | The Loom of Bedrock | Future floor |
| 85 | 255 | The Horn That Splits Mountains | Future floor |
| 86 | 258 | The Scythe of Ages | Future floor |
| 87 | 261 | The Citadel at the Root | Future floor |
| 88 | 264 | The Sky Beneath | Future floor |
| 89 | 267 | The Sleeper Under Everything | Future floor |
| 90 | 270 | Aetherforge, the Last Titan | Future floor |

## Verification

All 46 suites, the import and the startup check passed on Godot 4.7.2: the 44 branch
suites plus `guardian_encounter` and `workshop_scaling`. This merged version has not
been run on Godot 4.4.1 locally. The guardian suite checks all 90 names and polygons,
strictly increasing bounds, the screen at several window sizes, no changes while
browsing, a real fight and win, unavailable future entries and the portrait lock rule.
Rendering was reviewed on Linux. Physical Android and iOS testing remains outstanding.

Reproduce native captures with:

```sh
godot --path . --script res://tools/capture_guardians.gd -- /tmp/guardian-previews
```

## 2026-11-30: elements and motion

All 90 designs breathe and carry an element: the ten playable ones that of their
ore layer, the other 80 one of eight art-only themes, ten to each. Those themes add
no world, ore, stat or reward, and the 80 stay unavailable. The silhouettes are
unchanged. The tables and rules are in `docs/UI_DESIGN.md`, section "living
guardians".

## 2026-11-30: organic outlines

The designs are unchanged; only the way they are drawn is. `art/organic.gd` bows
every edge a little and unevenly, rounds every corner (sharp tips less, so thorns
and horns stay pointed) and gives each figure a slow sway, so legs, spines and
blades bend. Element shapes get the same treatment, and long strokes and injury
cracks no longer run straight. Everything stays flat polygons and lines in the
same colours. The bends depend only on the shapes themselves, so a guardian looks
the same every time. The outlines are worked out once per guardian and cached.
The guardian suite checks that every curved part of all 90 can be filled.
