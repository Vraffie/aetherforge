extends RefCounted
## Every unlock from floor 1 to floor 250, as data. Placeholders: the numbers are untested
## and nothing here is wired to the game yet. Permanent unlocks come from guardians (one
## each, floors 3 to 249; the first ten are the ladder in content/ladder.gd). Run boons are
## the temporary kind: one opens at the first floor of each subtheme, and a boon lasts only
## until the next Reforge. Backdrops are the art unlocked with each subtheme.
## Generated once from the design plan; edit the rows by hand from here.

const LAST_FLOOR: int = 250
const KINDS: Array[String] = ["research", "skill", "vein", "heirloom", "bench", "bastion", "keystone"]
const REGIONS: Array[Dictionary] = [
	{"name": "Hollow", "key": "hollow", "first": 1, "last": 30},
	{"name": "Emberdeep", "key": "ember", "first": 31, "last": 60},
	{"name": "The Forgotten Reach", "key": "reach", "first": 61, "last": 90},
	{"name": "Resonant Expanse", "key": "resonant", "first": 91, "last": 120},
	{"name": "Astral Vault", "key": "astral", "first": 121, "last": 150},
	{"name": "Aether Rift", "key": "rift", "first": 151, "last": 180},
	{"name": "Clockwork Dominion", "key": "clockwork", "first": 181, "last": 210},
	{"name": "Origin", "key": "origin", "first": 211, "last": 240},
	{"name": "The Last Forge", "key": "forge", "first": 241, "last": 250},
]

## Guardians 11 to 83 (index 10 to 82). Guardians 1 to 10 open what content/ladder.gd says.
const PERMANENT: Array[Dictionary] = [
	{"guardian": 10, "floor": 33, "kind": "research", "id": "ember.ore", "title": "Emberdeep Survey", "text": "ore from every rock", "amount": 4},
	{"guardian": 11, "floor": 36, "kind": "research", "id": "ember.damage", "title": "Emberdeep Edge", "text": "pickaxe damage", "amount": 4},
	{"guardian": 12, "floor": 39, "kind": "skill", "id": "ember.skill_points", "title": "Emberdeep Insight", "text": "one skill point", "amount": 1},
	{"guardian": 13, "floor": 42, "kind": "vein", "id": "ember.vein_slots", "title": "Emberdeep Seam", "text": "one more vein held at once", "amount": 1},
	{"guardian": 14, "floor": 45, "kind": "heirloom", "id": "ember.great_heirloom", "title": "Emberdeep Relic", "text": "a new Great Heirloom to level", "amount": 1},
	{"guardian": 15, "floor": 48, "kind": "research", "id": "ember.refine", "title": "Emberdeep Draught", "text": "less refining time", "amount": 3},
	{"guardian": 16, "floor": 51, "kind": "bench", "id": "ember.bench_setting", "title": "Emberdeep Hammer", "text": "a new setting for the Bench", "amount": 1},
	{"guardian": 17, "floor": 54, "kind": "bastion", "id": "ember.bastion_cap", "title": "Emberdeep Bulwark", "text": "Bastion workshop levels limit +1", "amount": 1},
	{"guardian": 18, "floor": 57, "kind": "research", "id": "ember.cogs", "title": "Emberdeep Gears", "text": "Cogs", "amount": 5},
	{"guardian": 19, "floor": 60, "kind": "keystone", "id": "ember.region_keystone", "title": "Emberdeep Keystone", "text": "the region's keystone upgrade", "amount": 1},
	{"guardian": 20, "floor": 63, "kind": "research", "id": "reach.ore", "title": "Forgotten Reach Survey", "text": "ore from every rock", "amount": 8},
	{"guardian": 21, "floor": 66, "kind": "research", "id": "reach.damage", "title": "Forgotten Reach Edge", "text": "pickaxe damage", "amount": 8},
	{"guardian": 22, "floor": 69, "kind": "skill", "id": "reach.skill_points", "title": "Forgotten Reach Insight", "text": "one skill point", "amount": 1},
	{"guardian": 23, "floor": 72, "kind": "vein", "id": "reach.vein_slots", "title": "Forgotten Reach Seam", "text": "one more vein held at once", "amount": 1},
	{"guardian": 24, "floor": 75, "kind": "heirloom", "id": "reach.great_heirloom", "title": "Forgotten Reach Relic", "text": "a new Great Heirloom to level", "amount": 1},
	{"guardian": 25, "floor": 78, "kind": "research", "id": "reach.refine", "title": "Forgotten Reach Draught", "text": "less refining time", "amount": 6},
	{"guardian": 26, "floor": 81, "kind": "bench", "id": "reach.bench_setting", "title": "Forgotten Reach Hammer", "text": "a new setting for the Bench", "amount": 1},
	{"guardian": 27, "floor": 84, "kind": "bastion", "id": "reach.bastion_cap", "title": "Forgotten Reach Bulwark", "text": "Bastion workshop levels limit +1", "amount": 1},
	{"guardian": 28, "floor": 87, "kind": "research", "id": "reach.cogs", "title": "Forgotten Reach Gears", "text": "Cogs", "amount": 10},
	{"guardian": 29, "floor": 90, "kind": "keystone", "id": "reach.region_keystone", "title": "Forgotten Reach Keystone", "text": "the region's keystone upgrade", "amount": 1},
	{"guardian": 30, "floor": 93, "kind": "research", "id": "resonant.ore", "title": "Resonant Expanse Survey", "text": "ore from every rock", "amount": 12},
	{"guardian": 31, "floor": 96, "kind": "research", "id": "resonant.damage", "title": "Resonant Expanse Edge", "text": "pickaxe damage", "amount": 12},
	{"guardian": 32, "floor": 99, "kind": "skill", "id": "resonant.skill_points", "title": "Resonant Expanse Insight", "text": "one skill point", "amount": 1},
	{"guardian": 33, "floor": 102, "kind": "vein", "id": "resonant.vein_slots", "title": "Resonant Expanse Seam", "text": "one more vein held at once", "amount": 1},
	{"guardian": 34, "floor": 105, "kind": "heirloom", "id": "resonant.great_heirloom", "title": "Resonant Expanse Relic", "text": "a new Great Heirloom to level", "amount": 1},
	{"guardian": 35, "floor": 108, "kind": "research", "id": "resonant.refine", "title": "Resonant Expanse Draught", "text": "less refining time", "amount": 9},
	{"guardian": 36, "floor": 111, "kind": "bench", "id": "resonant.bench_setting", "title": "Resonant Expanse Hammer", "text": "a new setting for the Bench", "amount": 1},
	{"guardian": 37, "floor": 114, "kind": "bastion", "id": "resonant.bastion_cap", "title": "Resonant Expanse Bulwark", "text": "Bastion workshop levels limit +1", "amount": 1},
	{"guardian": 38, "floor": 117, "kind": "research", "id": "resonant.cogs", "title": "Resonant Expanse Gears", "text": "Cogs", "amount": 15},
	{"guardian": 39, "floor": 120, "kind": "keystone", "id": "resonant.region_keystone", "title": "Resonant Expanse Keystone", "text": "the region's keystone upgrade", "amount": 1},
	{"guardian": 40, "floor": 123, "kind": "research", "id": "astral.ore", "title": "Astral Vault Survey", "text": "ore from every rock", "amount": 16},
	{"guardian": 41, "floor": 126, "kind": "research", "id": "astral.damage", "title": "Astral Vault Edge", "text": "pickaxe damage", "amount": 16},
	{"guardian": 42, "floor": 129, "kind": "skill", "id": "astral.skill_points", "title": "Astral Vault Insight", "text": "one skill point", "amount": 1},
	{"guardian": 43, "floor": 132, "kind": "vein", "id": "astral.vein_slots", "title": "Astral Vault Seam", "text": "one more vein held at once", "amount": 1},
	{"guardian": 44, "floor": 135, "kind": "heirloom", "id": "astral.great_heirloom", "title": "Astral Vault Relic", "text": "a new Great Heirloom to level", "amount": 1},
	{"guardian": 45, "floor": 138, "kind": "research", "id": "astral.refine", "title": "Astral Vault Draught", "text": "less refining time", "amount": 12},
	{"guardian": 46, "floor": 141, "kind": "bench", "id": "astral.bench_setting", "title": "Astral Vault Hammer", "text": "a new setting for the Bench", "amount": 1},
	{"guardian": 47, "floor": 144, "kind": "bastion", "id": "astral.bastion_cap", "title": "Astral Vault Bulwark", "text": "Bastion workshop levels limit +1", "amount": 1},
	{"guardian": 48, "floor": 147, "kind": "research", "id": "astral.cogs", "title": "Astral Vault Gears", "text": "Cogs", "amount": 20},
	{"guardian": 49, "floor": 150, "kind": "keystone", "id": "astral.region_keystone", "title": "Astral Vault Keystone", "text": "the region's keystone upgrade", "amount": 1},
	{"guardian": 50, "floor": 153, "kind": "research", "id": "rift.ore", "title": "Aether Rift Survey", "text": "ore from every rock", "amount": 20},
	{"guardian": 51, "floor": 156, "kind": "research", "id": "rift.damage", "title": "Aether Rift Edge", "text": "pickaxe damage", "amount": 20},
	{"guardian": 52, "floor": 159, "kind": "skill", "id": "rift.skill_points", "title": "Aether Rift Insight", "text": "one skill point", "amount": 1},
	{"guardian": 53, "floor": 162, "kind": "vein", "id": "rift.vein_slots", "title": "Aether Rift Seam", "text": "one more vein held at once", "amount": 1},
	{"guardian": 54, "floor": 165, "kind": "heirloom", "id": "rift.great_heirloom", "title": "Aether Rift Relic", "text": "a new Great Heirloom to level", "amount": 1},
	{"guardian": 55, "floor": 168, "kind": "research", "id": "rift.refine", "title": "Aether Rift Draught", "text": "less refining time", "amount": 15},
	{"guardian": 56, "floor": 171, "kind": "bench", "id": "rift.bench_setting", "title": "Aether Rift Hammer", "text": "a new setting for the Bench", "amount": 1},
	{"guardian": 57, "floor": 174, "kind": "bastion", "id": "rift.bastion_cap", "title": "Aether Rift Bulwark", "text": "Bastion workshop levels limit +1", "amount": 1},
	{"guardian": 58, "floor": 177, "kind": "research", "id": "rift.cogs", "title": "Aether Rift Gears", "text": "Cogs", "amount": 25},
	{"guardian": 59, "floor": 180, "kind": "keystone", "id": "rift.region_keystone", "title": "Aether Rift Keystone", "text": "the region's keystone upgrade", "amount": 1},
	{"guardian": 60, "floor": 183, "kind": "research", "id": "clockwork.ore", "title": "Clockwork Dominion Survey", "text": "ore from every rock", "amount": 24},
	{"guardian": 61, "floor": 186, "kind": "research", "id": "clockwork.damage", "title": "Clockwork Dominion Edge", "text": "pickaxe damage", "amount": 24},
	{"guardian": 62, "floor": 189, "kind": "skill", "id": "clockwork.skill_points", "title": "Clockwork Dominion Insight", "text": "one skill point", "amount": 1},
	{"guardian": 63, "floor": 192, "kind": "vein", "id": "clockwork.vein_slots", "title": "Clockwork Dominion Seam", "text": "one more vein held at once", "amount": 1},
	{"guardian": 64, "floor": 195, "kind": "heirloom", "id": "clockwork.great_heirloom", "title": "Clockwork Dominion Relic", "text": "a new Great Heirloom to level", "amount": 1},
	{"guardian": 65, "floor": 198, "kind": "research", "id": "clockwork.refine", "title": "Clockwork Dominion Draught", "text": "less refining time", "amount": 18},
	{"guardian": 66, "floor": 201, "kind": "bench", "id": "clockwork.bench_setting", "title": "Clockwork Dominion Hammer", "text": "a new setting for the Bench", "amount": 1},
	{"guardian": 67, "floor": 204, "kind": "bastion", "id": "clockwork.bastion_cap", "title": "Clockwork Dominion Bulwark", "text": "Bastion workshop levels limit +1", "amount": 1},
	{"guardian": 68, "floor": 207, "kind": "research", "id": "clockwork.cogs", "title": "Clockwork Dominion Gears", "text": "Cogs", "amount": 30},
	{"guardian": 69, "floor": 210, "kind": "keystone", "id": "clockwork.region_keystone", "title": "Clockwork Dominion Keystone", "text": "the region's keystone upgrade", "amount": 1},
	{"guardian": 70, "floor": 213, "kind": "research", "id": "origin.ore", "title": "Origin Survey", "text": "ore from every rock", "amount": 28},
	{"guardian": 71, "floor": 216, "kind": "research", "id": "origin.damage", "title": "Origin Edge", "text": "pickaxe damage", "amount": 28},
	{"guardian": 72, "floor": 219, "kind": "skill", "id": "origin.skill_points", "title": "Origin Insight", "text": "one skill point", "amount": 1},
	{"guardian": 73, "floor": 222, "kind": "vein", "id": "origin.vein_slots", "title": "Origin Seam", "text": "one more vein held at once", "amount": 1},
	{"guardian": 74, "floor": 225, "kind": "heirloom", "id": "origin.great_heirloom", "title": "Origin Relic", "text": "a new Great Heirloom to level", "amount": 1},
	{"guardian": 75, "floor": 228, "kind": "research", "id": "origin.refine", "title": "Origin Draught", "text": "less refining time", "amount": 21},
	{"guardian": 76, "floor": 231, "kind": "bench", "id": "origin.bench_setting", "title": "Origin Hammer", "text": "a new setting for the Bench", "amount": 1},
	{"guardian": 77, "floor": 234, "kind": "bastion", "id": "origin.bastion_cap", "title": "Origin Bulwark", "text": "Bastion workshop levels limit +1", "amount": 1},
	{"guardian": 78, "floor": 237, "kind": "research", "id": "origin.cogs", "title": "Origin Gears", "text": "Cogs", "amount": 35},
	{"guardian": 79, "floor": 240, "kind": "keystone", "id": "origin.region_keystone", "title": "Origin Keystone", "text": "the region's keystone upgrade", "amount": 1},
	{"guardian": 80, "floor": 243, "kind": "research", "id": "forge.ore", "title": "Last Forge Survey", "text": "ore from every rock", "amount": 32},
	{"guardian": 81, "floor": 246, "kind": "bastion", "id": "forge.bastion_cap", "title": "Last Forge Bulwark", "text": "Bastion workshop levels limit +1", "amount": 1},
	{"guardian": 82, "floor": 249, "kind": "keystone", "id": "forge.region_keystone", "title": "Last Forge Keystone", "text": "the region's keystone upgrade", "amount": 1},
]

## Temporary: a run boon per subtheme, kept until Reforge. built = the backdrop exists in the game.
const BOONS: Array[Dictionary] = [
	{"id": "boon.cold_intake", "subtheme": "The Cold Intake", "region": 0, "first": 1, "last": 5, "backdrop": "backdrop.cold_intake", "built": true, "effect": "damage", "title": "Run damage: Cold Intake", "amount": 5},
	{"id": "boon.rootbound_gallery", "subtheme": "The Rootbound Gallery", "region": 0, "first": 6, "last": 10, "backdrop": "backdrop.rootbound_gallery", "built": true, "effect": "ore", "title": "Run haul: Rootbound Gallery", "amount": 6},
	{"id": "boon.quench_channels", "subtheme": "The Quench Channels", "region": 0, "first": 11, "last": 15, "backdrop": "backdrop.quench_channels", "built": true, "effect": "cogs", "title": "Run cogs: Quench Channels", "amount": 7},
	{"id": "boon.haulage_shaft", "subtheme": "The Haulage Shaft", "region": 0, "first": 16, "last": 20, "backdrop": "backdrop.haulage_shaft", "built": true, "effect": "xp", "title": "Run study: Haulage Shaft", "amount": 8},
	{"id": "boon.banked_furnaces", "subtheme": "The Banked Furnaces", "region": 0, "first": 21, "last": 25, "backdrop": "backdrop.banked_furnaces", "built": true, "effect": "refine", "title": "Run flame: Banked Furnaces", "amount": 9},
	{"id": "boon.throne_approach", "subtheme": "The Throne Approach", "region": 0, "first": 26, "last": 30, "backdrop": "backdrop.throne_approach", "built": true, "effect": "respawn", "title": "Run refill: Throne Approach", "amount": 10},
	{"id": "boon.stoking_halls", "subtheme": "The Stoking Halls", "region": 1, "first": 31, "last": 35, "backdrop": "backdrop.stoking_halls", "built": false, "effect": "armour", "title": "Run breaker: Stoking Halls", "amount": 10},
	{"id": "boon.bellows_gallery", "subtheme": "The Bellows Gallery", "region": 1, "first": 36, "last": 40, "backdrop": "backdrop.bellows_gallery", "built": false, "effect": "charge", "title": "Run charge: Bellows Gallery", "amount": 11},
	{"id": "boon.slag_runs", "subtheme": "The Slag Runs", "region": 1, "first": 41, "last": 45, "backdrop": "backdrop.slag_runs", "built": false, "effect": "lodes", "title": "Run lode: Slag Runs", "amount": 12},
	{"id": "boon.casting_floor", "subtheme": "The Casting Floor", "region": 1, "first": 46, "last": 50, "backdrop": "backdrop.casting_floor", "built": false, "effect": "gold", "title": "Run trade: Casting Floor", "amount": 13},
	{"id": "boon.chimney_roots", "subtheme": "The Chimney Roots", "region": 1, "first": 51, "last": 55, "backdrop": "backdrop.chimney_roots", "built": false, "effect": "damage", "title": "Run damage: Chimney Roots", "amount": 14},
	{"id": "boon.great_crucible", "subtheme": "The Great Crucible", "region": 1, "first": 56, "last": 60, "backdrop": "backdrop.great_crucible", "built": false, "effect": "ore", "title": "Run haul: Great Crucible", "amount": 15},
	{"id": "boon.broken_gate", "subtheme": "The Broken Gate", "region": 2, "first": 61, "last": 65, "backdrop": "backdrop.broken_gate", "built": false, "effect": "cogs", "title": "Run cogs: Broken Gate", "amount": 15},
	{"id": "boon.pennant_walk", "subtheme": "The Pennant Walk", "region": 2, "first": 66, "last": 70, "backdrop": "backdrop.pennant_walk", "built": false, "effect": "xp", "title": "Run study: Pennant Walk", "amount": 16},
	{"id": "boon.reliquary_shelves", "subtheme": "The Reliquary Shelves", "region": 2, "first": 71, "last": 75, "backdrop": "backdrop.reliquary_shelves", "built": false, "effect": "refine", "title": "Run flame: Reliquary Shelves", "amount": 17},
	{"id": "boon.toppled_colossi", "subtheme": "The Toppled Colossi", "region": 2, "first": 76, "last": 80, "backdrop": "backdrop.toppled_colossi", "built": false, "effect": "respawn", "title": "Run refill: Toppled Colossi", "amount": 18},
	{"id": "boon.sealed_tombs", "subtheme": "The Sealed Tombs", "region": 2, "first": 81, "last": 85, "backdrop": "backdrop.sealed_tombs", "built": false, "effect": "armour", "title": "Run breaker: Sealed Tombs", "amount": 19},
	{"id": "boon.empty_treasury", "subtheme": "The Empty Treasury", "region": 2, "first": 86, "last": 90, "backdrop": "backdrop.empty_treasury", "built": false, "effect": "charge", "title": "Run charge: Empty Treasury", "amount": 20},
	{"id": "boon.humming_flats", "subtheme": "The Humming Flats", "region": 3, "first": 91, "last": 95, "backdrop": "backdrop.humming_flats", "built": false, "effect": "lodes", "title": "Run lode: Humming Flats", "amount": 20},
	{"id": "boon.chime_galleries", "subtheme": "The Chime Galleries", "region": 3, "first": 96, "last": 100, "backdrop": "backdrop.chime_galleries", "built": false, "effect": "gold", "title": "Run trade: Chime Galleries", "amount": 21},
	{"id": "boon.string_chasm", "subtheme": "The String Chasm", "region": 3, "first": 101, "last": 105, "backdrop": "backdrop.string_chasm", "built": false, "effect": "damage", "title": "Run damage: String Chasm", "amount": 22},
	{"id": "boon.echo_wells", "subtheme": "The Echo Wells", "region": 3, "first": 106, "last": 110, "backdrop": "backdrop.echo_wells", "built": false, "effect": "ore", "title": "Run haul: Echo Wells", "amount": 23},
	{"id": "boon.shatterfield", "subtheme": "The Shatterfield", "region": 3, "first": 111, "last": 115, "backdrop": "backdrop.shatterfield", "built": false, "effect": "cogs", "title": "Run cogs: Shatterfield", "amount": 24},
	{"id": "boon.choir_spire", "subtheme": "The Choir Spire", "region": 3, "first": 116, "last": 120, "backdrop": "backdrop.choir_spire", "built": false, "effect": "xp", "title": "Run study: Choir Spire", "amount": 25},
	{"id": "boon.skylight_shafts", "subtheme": "The Skylight Shafts", "region": 4, "first": 121, "last": 125, "backdrop": "backdrop.skylight_shafts", "built": false, "effect": "refine", "title": "Run flame: Skylight Shafts", "amount": 25},
	{"id": "boon.chart_room", "subtheme": "The Chart Room", "region": 4, "first": 126, "last": 130, "backdrop": "backdrop.chart_room", "built": false, "effect": "respawn", "title": "Run refill: Chart Room", "amount": 26},
	{"id": "boon.orrery_hall", "subtheme": "The Orrery Hall", "region": 4, "first": 131, "last": 135, "backdrop": "backdrop.orrery_hall", "built": false, "effect": "armour", "title": "Run breaker: Orrery Hall", "amount": 27},
	{"id": "boon.fallen_stars", "subtheme": "The Fallen Stars", "region": 4, "first": 136, "last": 140, "backdrop": "backdrop.fallen_stars", "built": false, "effect": "charge", "title": "Run charge: Fallen Stars", "amount": 28},
	{"id": "boon.lens_galleries", "subtheme": "The Lens Galleries", "region": 4, "first": 141, "last": 145, "backdrop": "backdrop.lens_galleries", "built": false, "effect": "lodes", "title": "Run lode: Lens Galleries", "amount": 29},
	{"id": "boon.keystone_dome", "subtheme": "The Keystone Dome", "region": 4, "first": 146, "last": 150, "backdrop": "backdrop.keystone_dome", "built": false, "effect": "gold", "title": "Run trade: Keystone Dome", "amount": 30},
	{"id": "boon.first_tear", "subtheme": "The First Tear", "region": 5, "first": 151, "last": 155, "backdrop": "backdrop.first_tear", "built": false, "effect": "damage", "title": "Run damage: First Tear", "amount": 30},
	{"id": "boon.floating_shelves", "subtheme": "The Floating Shelves", "region": 5, "first": 156, "last": 160, "backdrop": "backdrop.floating_shelves", "built": false, "effect": "ore", "title": "Run haul: Floating Shelves", "amount": 31},
	{"id": "boon.runestone_circle", "subtheme": "The Runestone Circle", "region": 5, "first": 161, "last": 165, "backdrop": "backdrop.runestone_circle", "built": false, "effect": "cogs", "title": "Run cogs: Runestone Circle", "amount": 32},
	{"id": "boon.braided_currents", "subtheme": "The Braided Currents", "region": 5, "first": 166, "last": 170, "backdrop": "backdrop.braided_currents", "built": false, "effect": "xp", "title": "Run study: Braided Currents", "amount": 33},
	{"id": "boon.folded_halls", "subtheme": "The Folded Halls", "region": 5, "first": 171, "last": 175, "backdrop": "backdrop.folded_halls", "built": false, "effect": "refine", "title": "Run flame: Folded Halls", "amount": 34},
	{"id": "boon.open_wound", "subtheme": "The Open Wound", "region": 5, "first": 176, "last": 180, "backdrop": "backdrop.open_wound", "built": false, "effect": "respawn", "title": "Run refill: Open Wound", "amount": 35},
	{"id": "boon.winding_gate", "subtheme": "The Winding Gate", "region": 6, "first": 181, "last": 185, "backdrop": "backdrop.winding_gate", "built": false, "effect": "armour", "title": "Run breaker: Winding Gate", "amount": 35},
	{"id": "boon.gear_galleries", "subtheme": "The Gear Galleries", "region": 6, "first": 186, "last": 190, "backdrop": "backdrop.gear_galleries", "built": false, "effect": "charge", "title": "Run charge: Gear Galleries", "amount": 36},
	{"id": "boon.piston_banks", "subtheme": "The Piston Banks", "region": 6, "first": 191, "last": 195, "backdrop": "backdrop.piston_banks", "built": false, "effect": "lodes", "title": "Run lode: Piston Banks", "amount": 37},
	{"id": "boon.boiler_decks", "subtheme": "The Boiler Decks", "region": 6, "first": 196, "last": 200, "backdrop": "backdrop.boiler_decks", "built": false, "effect": "gold", "title": "Run trade: Boiler Decks", "amount": 38},
	{"id": "boon.assembly_line", "subtheme": "The Assembly Line", "region": 6, "first": 201, "last": 205, "backdrop": "backdrop.assembly_line", "built": false, "effect": "damage", "title": "Run damage: Assembly Line", "amount": 39},
	{"id": "boon.master_escapement", "subtheme": "The Master Escapement", "region": 6, "first": 206, "last": 210, "backdrop": "backdrop.master_escapement", "built": false, "effect": "ore", "title": "Run haul: Master Escapement", "amount": 40},
	{"id": "boon.blank_stone", "subtheme": "The Blank Stone", "region": 7, "first": 211, "last": 215, "backdrop": "backdrop.blank_stone", "built": false, "effect": "cogs", "title": "Run cogs: Blank Stone", "amount": 40},
	{"id": "boon.outline_halls", "subtheme": "The Outline Halls", "region": 7, "first": 216, "last": 220, "backdrop": "backdrop.outline_halls", "built": false, "effect": "xp", "title": "Run study: Outline Halls", "amount": 41},
	{"id": "boon.pattern_moulds", "subtheme": "The Pattern Moulds", "region": 7, "first": 221, "last": 225, "backdrop": "backdrop.pattern_moulds", "built": false, "effect": "refine", "title": "Run flame: Pattern Moulds", "amount": 42},
	{"id": "boon.gathering", "subtheme": "The Gathering", "region": 7, "first": 226, "last": 230, "backdrop": "backdrop.gathering", "built": false, "effect": "respawn", "title": "Run refill: Gathering", "amount": 43},
	{"id": "boon.last_steps", "subtheme": "The Last Steps", "region": 7, "first": 231, "last": 235, "backdrop": "backdrop.last_steps", "built": false, "effect": "armour", "title": "Run breaker: Last Steps", "amount": 44},
	{"id": "boon.first_light", "subtheme": "The First Light", "region": 7, "first": 236, "last": 240, "backdrop": "backdrop.first_light", "built": false, "effect": "charge", "title": "Run charge: First Light", "amount": 45},
	{"id": "boon.anvil_plateaus", "subtheme": "The Anvil Plateaus", "region": 8, "first": 241, "last": 245, "backdrop": "backdrop.anvil_plateaus", "built": false, "effect": "lodes", "title": "Run lode: Anvil Plateaus", "amount": 45},
	{"id": "boon.feeding_channels", "subtheme": "The Feeding Channels", "region": 8, "first": 246, "last": 250, "backdrop": "backdrop.feeding_channels", "built": false, "effect": "gold", "title": "Run trade: Feeding Channels", "amount": 46},
]

# Boons a run may carry: one for the Hollow, one more for each region reached.
static func boon_slots(deepest_floor: int) -> int:
	var slots := 0
	for region in REGIONS:
		if deepest_floor >= region.first:
			slots += 1
	return slots

# The boons open at a depth, in floor order.
static func boons_open(deepest_floor: int) -> Array[Dictionary]:
	var open: Array[Dictionary] = []
	for boon in BOONS:
		if boon.first <= deepest_floor:
			open.append(boon)
	return open

# The permanent unlocks held after beating this many guardians. The first ten are
# the ladder's; the rest are in PERMANENT.
static func permanent_after(beaten: int) -> Array[Dictionary]:
	var held: Array[Dictionary] = []
	for entry in PERMANENT:
		if entry.guardian < beaten:
			held.append(entry)
	return held

# The guardian whose floor holds this unlock, or -1.
static func guardian_for(id: String) -> int:
	for entry in PERMANENT:
		if entry.id == id:
			return entry.guardian
	return -1
