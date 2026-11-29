# Reference A research
GameMaker data approximately 25.3 MB; native library 48.3 MB. Extracted 4,452 code identifiers, 16,761 indexed strings, 87 resource name candidates (including apparent placeholders), 45 save-key candidates and 152 selected native functions.
## Systems
Resource selection varies by zone; refining, cards, stars, superstars, pets, relics, artifacts, drones, workshop, fishing, prestige and offline progression have named logic. Candidate world unlock floors: 42, 72, 102; third world text indicates 30% speed reduction. Actual obtainable resource count and world modifiers need validation.
Completion function spans 29,676 bytes; named calls concern arcanist points, discovered idols, completed idol quests, owned and available cards. Exact weights and missing completion point unresolved.
Star appearance logic references multipliers, floor association, ownership and random chance. Star bonus calculation spans 26,384 bytes; appearance calculation 1,972 bytes; black-hole cost initialization 8,396 bytes. Standard prestige spans 8,576 bytes and point calculation 2,236 bytes; three challenge-related calls observed. These sizes do not establish formulas.
Save-key candidates cover currencies, upgrades, artifacts, relics, perks, seeds, items, pets, skins, quests, drones, bombs and workshop. Serialization not reconstructed.
## Next
Validate resource initialization, completion weights, star probabilities, prestige arithmetic and reset boundaries. Do not infer exact values from names alone.

## Phase 20 — Systems map (static)
The game logic is compiled ahead of time and the data file carries no script bytecode, so original scripts are not recoverable from this package. Native symbols show 103 objects with event routines and about 1,960 named routines after excluding anonymous, structure and third-party library symbols. This is a different counting method from the identifier total above.

### Rules stated in player-facing text
- The level of one central structure gates several subsystems. Attacking that structure requires a hit larger than its flat armor, checked before the critical multiplier; damage persists between attempts.
- A bonus resource is unlocked per type, can then appear alongside ordinary resources in its region, has two successive quality upgrade rolls, and is kept through prestige.
- Collectible cards drop from specific actions. Bulk actions scale the drop chance by the number of units, so yield bonuses also speed discovery. Duplicate-based tiers upgrade them.
- Building a permanent-bonus structure picks a random locked entry from a set. Cost rises with each build, building takes time, and payment can mix several currencies.
- Astronomical objects can be caught manually and also accrue offline, driven by upgrades, depth and automatic catch rate. Each has its own currency and level.
- Fuel adds running time to automated helpers; an unequipped helper keeps its fuel.
- An aquatic collection system runs continuously, processes missed ticks on return (described as equal to online play) and ignores the global speed modifier. Catch chance is assigned strength relative to a target rating. Rare targets also require collection progress and a minimum strength.
- A separate excavation-combat system keeps running with its menu closed. Offline it banks attacks at a fixed rate and processes them at login. It has freely resettable skill points and its own ascension.
- Bonuses from different menus are described as multiplying each other.
- Players may let timed buffs and helper fuel run during offline time to improve gains. There is an offline cap notification, and the game contacts a time server.

### Still unknown
Which reset layer clears which state (one reset message does not identify its layer), offline cap length, behavior without a time-server reply, and all cost, damage, drop and reward curves.
