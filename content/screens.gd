extends RefCounted
# The game's screens and which of them are pinned to the bottom bar. Every screen
# that is not pinned is reached through the main menu. Ids are saved, so keep them.
const IDS: Array[String] = ["excavation", "bastion", "forge", "guardians", "market", "research", "automatons", "skills", "geodes", "lodes", "veins", "reforge", "collections", "supplies", "companions", "exploration", "cultivation", "provisions", "arcanum", "challenges", "mastery", "records", "tactics", "statistics", "settings", "effigies", "regions"]
const TITLES: Dictionary = {"excavation": "Excavation", "bastion": "Bastion", "forge": "Forge", "guardians": "Guardians", "market": "Market", "research": "Research", "automatons": "Automatons", "skills": "Skills", "geodes": "Geodes", "lodes": "Lode", "veins": "Veins", "reforge": "Reforge", "collections": "Collections", "supplies": "Supplies", "companions": "Companions", "exploration": "Exploration", "cultivation": "Cultivation", "provisions": "Provisions", "arcanum": "Arcanum", "challenges": "Challenges", "mastery": "Mastery", "records": "Records", "tactics": "Tactics", "statistics": "Statistics", "settings": "Settings", "effigies": "Effigies & Colossi", "regions": "Regions"}
# Pages of the mine. Each is its own screen, reached from the menu's "At the mine" group.
# They follow the menu page in the page list, are never pinned and are not saved.
const MINE: Array[String] = ["tools", "finds", "crew"]
const MINE_TITLES: Dictionary = {"tools": "Tools", "finds": "Finds", "crew": "Crew"}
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

# The page that shows a screen: its place in IDS, the menu page after them, then the mine's pages.
static func page_of(id: String) -> int:
	if MINE.has(id):
		return IDS.size() + 1 + MINE.find(id)
	return IDS.find(id) if IDS.has(id) else IDS.size()

# The screen on a page, or "" for the main menu.
static func id_at(page: int) -> String:
	if page >= 0 and page < IDS.size():
		return IDS[page]
	return MINE[page - IDS.size() - 1] if page > IDS.size() and page - IDS.size() - 1 < MINE.size() else ""

const BACK_WINDOW_MS := 2000

# What the Android Back button does: "menu" leaves a screen for the main menu, "leave" quits
# (a second press within the window), "again" asks for that second press.
static func back_action(id: String, last_back_ms: int, now_ms: int) -> String:
	if id != "" and not MINE.has(id):
		return "menu"
	return "leave" if last_back_ms >= 0 and now_ms - last_back_ms <= BACK_WINDOW_MS else "again"

static func title(id: String) -> String:
	return TITLES.get(id, MINE_TITLES.get(id, "More"))
