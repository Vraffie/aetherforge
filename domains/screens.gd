extends RefCounted
# The game's screens and which of them are pinned to the bottom bar. Every screen
# that is not pinned is reached through the main menu. Ids are saved, so keep them.
const IDS: Array[String] = ["excavation", "bastion", "forge", "guardians", "market", "research", "automatons", "skills", "geodes", "lodes", "veins", "reforge", "collections", "supplies", "companions", "exploration", "cultivation", "provisions", "arcanum", "challenges", "mastery", "records", "tactics", "statistics", "settings"]
const TITLES: Dictionary = {"excavation": "Excavation", "bastion": "Bastion", "forge": "Forge", "guardians": "Guardians", "market": "Market", "research": "Research", "automatons": "Automatons", "skills": "Skills", "geodes": "Geodes", "lodes": "Lode", "veins": "Veins", "reforge": "Reforge", "collections": "Collections", "supplies": "Supplies", "companions": "Companions", "exploration": "Exploration", "cultivation": "Cultivation", "provisions": "Provisions", "arcanum": "Arcanum", "challenges": "Challenges", "mastery": "Mastery", "records": "Records", "tactics": "Tactics", "statistics": "Statistics", "settings": "Settings"}
const MAX_PINS: int = 3
const DEFAULT_PINS: Array[String] = ["excavation", "bastion", "forge"]

# Known screens, no more than the bar holds, none twice.
static func valid(ids: Array) -> bool:
	if ids.size() > MAX_PINS:
		return false
	var seen: Array = []
	for id in ids:
		if typeof(id) != TYPE_STRING or not IDS.has(id) or seen.has(id):
			return false
		seen.append(id)
	return true

# The screens named in a saved list, each once.
static func known(saved: Variant) -> Array[String]:
	var out: Array[String] = []
	if saved is Array:
		for id in saved:
			if typeof(id) == TYPE_STRING and IDS.has(id) and not out.has(id):
				out.append(id)
	return out

# A saved list with whatever this build cannot show left out. Anything that is not
# a list gives the starting pins. An empty list is a choice and is kept.
static func restore(saved: Variant) -> Array[String]:
	var out: Array[String] = []
	if not saved is Array:
		out.assign(DEFAULT_PINS)
		return out
	for id in saved:
		if out.size() < MAX_PINS and typeof(id) == TYPE_STRING and IDS.has(id) and not out.has(id):
			out.append(id)
	return out
