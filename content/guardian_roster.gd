extends RefCounted
## Visual/content roster only. Combat availability is owned by Guardians/Grid.
const COUNT: int = 90
const FAMILIES: Array[String] = ["Stone sentinel", "Iron scarab", "Tunnel wyrm", "Vault moth", "Antlered warden", "Coiled watcher", "Furnace golem", "Split-crowned hydra", "Crystal weaver", "Armoured ram", "Scythe keeper", "Walking bastion", "Cavern bat", "Deep leviathan", "Forge titan"]
const ACTIVE_FAMILIES: Array[int] = [0, 6, 2, 9, 1, 12, 14, 11, 8, 13]
const NAMES: Array[String] = [
	"Rubble Warden", "Ledger Golem", "Seam Stalker", "Lodestone Brute", "Gearjaw", "Lamp Eater", "Clockwork Sentinel", "Deep Colossus", "Cinder Matriarch", "Heart of the Hollow", "Slag Reaper", "Gateback", "Bellwing", "The Buried Wake", "The First Anvil",
	"Basalt Marshal", "Graveplate", "The Fault Eater", "Shroudwing", "Thorn Regent", "The Silver Spiral", "Crucible Keeper", "Threefold Hunger", "Shard Matron", "The Broken Helm", "Ore Scythe", "Rampart Walker", "Vaultshriek", "The Sunken Spine", "The Hollow Colossus",
	"Obsidian Justiciar", "The Rivet King", "The Underjaw", "Mourning Mantle", "The Ironwood Crown", "The Black Helix", "Furnace Magistrate", "The Divided Throne", "Prism Widow", "Siegehorn", "The Pale Harvester", "Citadel of Feet", "Cathedral Wing", "The Mantle Swimmer", "The Molten Sovereign",
	"The Unbroken Watch", "Dreadcarapace", "Worldroot Devourer", "The Hanging Shroud", "The Crown of Knives", "The Endless Constrictor", "The Walking Foundry", "The Discordant Crown", "The Diamond Brood", "The Mountain's Brow", "The Last Harvest", "The Marching Keep", "The Vault Eclipser", "The Abyssal Procession", "The Iron Patriarch",
	"The Sepulchral Guard", "The Black Carapace", "Bedrock Hunger", "The Great Unravelling", "The Thorn Cathedral", "The Coil Beneath", "Heart of the Crucible", "The Many-Mouthed King", "The Weaver of Faults", "The Siege of Stone", "The Continental Blade", "The Buried Fortress", "The Wing That Seals", "The Trench Sovereign", "The Forge Eternal",
	"The Final Sentinel", "The Armoured Night", "The World Beneath", "The Last Eclipse", "The Crown Below All", "The Coil Around the World", "The Furnace Without End", "The Ninetyfold Hunger", "The Loom of Bedrock", "The Horn That Splits Mountains", "The Scythe of Ages", "The Citadel at the Root", "The Sky Beneath", "The Sleeper Under Everything", "Aetherforge, the Last Titan"
]

static func entry(index: int) -> Dictionary:
	var id := clampi(index, 0, COUNT - 1)
	var family: int = ACTIVE_FAMILIES[id] if id < ACTIVE_FAMILIES.size() else id % FAMILIES.size()
	return {"id":id, "name":NAMES[id], "floor":(id+1)*3, "family":family, "kind":FAMILIES[family], "rank":id / FAMILIES.size(), "presence":float(id) / (COUNT-1)}
