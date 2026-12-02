extends RefCounted
# The engine behind the smaller systems listed in content/ventures.gd. It keeps
# what they hold, applies their rules and describes their screens. Everything is
# earned by playing and stays through a Reforge.
const Saved = preload("res://core/saved.gd")
const Content = preload("res://content/ventures.gd")
const Chance = preload("res://core/chance.gd")
const Jobs = preload("res://domains/ventures/jobs.gd")
const Ranks = preload("res://domains/ventures/ranks.gd")
const Goals = preload("res://domains/ventures/goals.gd")
const Farm = preload("res://domains/ventures/farm.gd")
const FarmContent = preload("res://content/farm.gd")
const UnlocksBalance = preload("res://content/balance/unlocks.gd")

const WalletContent=preload("res://content/wallet.gd")
const CURRENCIES: Array[String]=WalletContent.CURRENCIES
const LIMIT: int = 9223372036854775807
const LEVEL_LIMIT: int = 1000000 # For items without a top level.
const LOG_SIZE: int = 30
const UPGRADE_SHARDS: int = 2 # Shards for each level an item already has.

var owned: Dictionary = {} # Item id to level.
var equipped: Array[String] = [] # Items working in a group with slots.
var tries: Dictionary = {} # Group id to events rolled.
var dry: Dictionary = {} # Group id to empty rolls since the last find.
var found: Dictionary = {} # Group id to finds.
var _wallet # Public wallet port, injected only by composition; no live balance map.
var counts: Dictionary = {} # Event name to times it happened.
var history: Array[String] = [] # The latest finds, oldest first.
var growth: Dictionary = {} # Item id to events counted towards its next level.
var jobs = Jobs.new()
var ranks = Ranks.new()
var farm = Farm.new()
var _totals: Dictionary = {} # Effect to total, worked out from the above.
var goals = Goals.new() # Trials, tasks, mastery and records.

func _init(wallet = null) -> void:
	_wallet=wallet
func wallet_view() -> Dictionary:
	return _wallet.view() if _wallet!=null else {}
func spend(currency: String, amount: int) -> bool:
	return _wallet!=null and _wallet.take(currency,amount)

static func group_of(item: String) -> Dictionary:
	for group in Content.GROUPS:
		for entry in group.items:
			if entry.id == item:
				return group
	return {}

static func item(id: String) -> Dictionary:
	for group in Content.GROUPS:
		for entry in group.items:
			if entry.id == id:
				return entry
	return {}

# What every working item, rank and running job adds to this effect. Ore from
# spells is temporary and counts in temporary_ore() instead.
func bonus(effect: String) -> int:
	var running: int = 0 if effect == "ore" else jobs.running_bonus(effect)
	return _totals.get(effect, 0) + running + goals.bonus(effect)

# Ore from spells and meals together, as its own multiplier with a cap.
func temporary_ore() -> int:
	return mini(FarmContent.TEMPORARY_ORE_CAP, jobs.running_bonus("ore") + farm.effect("ore"))

func level(id: String) -> int:
	return owned.get(id, 0)

func held(currency: String) -> int:
	return _wallet.held(currency) if _wallet!=null else 0

func count(event: String) -> int:
	return counts.get(event, 0)

# Items owned in a group, and their levels added up.
func owned_in(group_id: String) -> int:
	return _group(group_id).items.filter(func(entry: Dictionary): return level(entry.id) > 0).size()

func levels_in(group_id: String) -> int:
	var total := 0
	for entry in _group(group_id).items:
		total += level(entry.id)
	return total

static func _group(id: String) -> Dictionary:
	for group in Content.GROUPS:
		if group.id == id:
			return group
	return {"items": []}

# Whether one of the engine's screens is open. A screen never locks again.
func screen_open(s, screen: String) -> bool:
	if UnlocksBalance.screen_floors.has(screen):
		return s.best_floor() >= UnlocksBalance.screen_floors[screen]
	for group in Content.GROUPS:
		if group.screen == screen and owned_in(group.id) > 0:
			return true
	return false

func give(currency: String, amount: int) -> void:
	if _wallet!=null: _wallet.give(currency,amount)

func _refresh_totals() -> void:
	_totals.clear()
	for group in Content.GROUPS:
		for entry in group.items:
			if level(entry.id) == 0 or (group.slots > 0 and not equipped.has(entry.id)):
				continue
			_totals[entry.effect] = _totals.get(entry.effect, 0) + entry.step * level(entry.id)
	ranks.add_to(_totals)
	if farm.eaten > 0:
		_totals["ore"] = _totals.get("ore", 0) + farm.eaten

# The groups an event concerns, in table order. Every broken rock asks.
static var _listeners: Dictionary = {}

static func _listening(name: String) -> Array:
	if not _listeners.has(name):
		_listeners[name] = Content.GROUPS.filter(func(group: Dictionary) -> bool: return group.sources.has(name) or (group.has("grows") and group.grows.event == name))
	return _listeners[name]

# One thing that happened in the game.
func event(s, name: String) -> void:
	goals.event(s, name)
	counts[name] = count(name) + mini(1, LIMIT - count(name))
	for group in _listening(name):
		if group.has("grows") and group.grows.event == name:
			_grow(s, group)
		if group.sources.has(name):
			_roll(s, group)

# An equipped item of a group that grows gains from what happens around it.
func _grow(s, group: Dictionary) -> void:
	for entry in group.items:
		var held_level := level(entry.id)
		if not equipped.has(entry.id) or held_level >= _top(entry):
			continue
		growth[entry.id] = growth.get(entry.id, 0) + 1
		if growth[entry.id] >= group.grows.per * held_level:
			growth.erase(entry.id)
			owned[entry.id] = held_level + 1
			_note("%s grew to level %d" % [entry.title, held_level + 1])
			changed(s)

func _roll(s, group: Dictionary) -> void:
	var id: String = group.id
	tries[id] = tries.get(id, 0) + 1
	dry[id] = dry.get(id, 0) + 1
	if dry[id] < group.limit and Chance.draw(s.heirloom_seed, "find." + id, tries[id]) >= group.percent:
		return
	dry[id] = 0
	found[id] = found.get(id, 0) + 1
	var pool: Array = group.items.filter(func(entry: Dictionary): return level(entry.id) == 0)
	if pool.is_empty():
		pool = group.items
	var entry: Dictionary = pool[Chance.draw(s.heirloom_seed, "which." + id, found[id]) % pool.size()]
	var before := level(entry.id)
	if before >= _top(entry):
		give("shards", 1)
		_note("%s again: +1 shard" % entry.title)
		return
	owned[entry.id] = before + 1
	_note("%s, level %d" % [entry.title, before + 1])
	changed(s)

static func _top(entry: Dictionary) -> int:
	return entry.max if entry.max > 0 else LEVEL_LIMIT

func _note(words: String) -> void:
	history.append(words)
	if history.size() > LOG_SIZE:
		history.remove_at(0)

# Something that gives an effect changed.
func changed(s) -> void:
	_refresh_totals()
	s.apply_bonuses()

func slots_used(group: Dictionary) -> int:
	return group.items.filter(func(entry: Dictionary): return equipped.has(entry.id)).size()

# Puts an owned item in a free slot, or takes it out.
func equip(s, id: String) -> bool:
	var group := group_of(id)
	if group.is_empty() or group.slots == 0 or level(id) == 0:
		return false
	if equipped.has(id):
		equipped.erase(id)
	elif slots_used(group) < group.slots:
		equipped.append(id)
	else:
		return false
	changed(s)
	return true

# Shards for the next level of an owned item, or -1 when none is sold.
func upgrade_price(id: String) -> int:
	var entry := item(id)
	if entry.is_empty() or level(id) == 0 or level(id) >= _top(entry):
		return -1
	return UPGRADE_SHARDS * level(id)

func upgrade(s, id: String) -> bool:
	var price := upgrade_price(id)
	if price < 0 or held("shards") < price:
		return false
	if not spend("shards",price): return false
	owned[id] = level(id) + 1
	changed(s)
	return true

# What a screen shows: {"intro", "sections": [{"title", "note", "rows":
# [{"title", "text", "buttons": [{"text", "enabled", "action", "args"}]}]}]}.
func view(s, screen: String) -> Dictionary:
	if Goals.Content.SCREENS.has(screen):
		return goals.view(s, screen)
	if Content.FARM_SCREENS.has(screen):
		var farming: Array = farm.view(s, screen)
		farming.append_array(ranks.view(s, screen))
		return {"intro": farm.intro(screen), "sections": farming}
	var sections: Array = jobs.view(s, screen)
	sections.append_array(ranks.view(s, screen))
	for group in Content.GROUPS:
		if group.screen == screen:
			sections.append(_group_view(group))
	return {"intro": _intro(screen), "sections": sections}

func _intro(screen: String) -> String:
	var parts: Array = Content.SCREEN_WALLET.get(screen, []).map(func(kind: String): return "%d %s" % [held(kind), kind])
	var words := "Held: %s." % ", ".join(parts)
	if screen == "collections":
		words += " A copy of an item at its top level pays a shard, and shards buy levels."
	return words

func _group_view(group: Dictionary) -> Dictionary:
	var sources: Array = group.sources.map(func(name: String): return Content.SOURCES[name])
	var note := "%d%% from each %s." % [group.percent, " or ".join(sources)]
	if group.limit > 1:
		note += " Certain within %d more." % (group.limit - dry.get(group.id, 0))
	if group.slots > 0:
		note += "\nOnly equipped ones work: %d of %d slots used." % [slots_used(group), group.slots]
	if group.has("grows"):
		note += "\nAn equipped one also grows: %d %ss for each level it has." % [group.grows.per, Content.SOURCES[group.grows.event]]
	var rows: Array = []
	for entry in group.items:
		var held_level := level(entry.id)
		var row := {"title": entry.title, "text": "Not found yet. Each level: %s." % (Content.effect_text(entry.effect, entry.step)), "buttons": []}
		if held_level > 0:
			row.title = "%s · level %d%s" % [entry.title, held_level, " of %d" % entry.max if entry.max > 0 else ""]
			row.text = Content.effect_text(entry.effect, entry.step * held_level)
			if group.slots > 0:
				var on := equipped.has(entry.id)
				row.text += " · equipped" if on else " · not equipped"
				row.buttons.append({"text": "Remove" if on else "Equip", "enabled": on or slots_used(group) < group.slots, "action": "venture_equip", "args": {"id": entry.id}})
			var price := upgrade_price(entry.id)
			if price >= 0:
				row.buttons.append({"text": "Raise a level · %d shards" % price, "enabled": held("shards") >= price, "action": "venture_upgrade", "args": {"id": entry.id}})
		rows.append(row)
	return {"title": group.title, "note": note, "rows": rows}

func _strings(values: Dictionary) -> Dictionary:
	var out := {}
	for key in values:
		out[key] = str(values[key])
	return out

func encode() -> Dictionary:
	return {"owned": owned, "equipped": equipped, "tries": _strings(tries), "dry": dry, "found": _strings(found), "wallet": _wallet.encode() if _wallet!=null else {}, "counts": _strings(counts), "history": history, "growth": growth, "jobs": jobs.encode(), "ranks": ranks.encode(), "goals": goals.encode(), "farm": farm.encode()}

static func _whole(value: Variant, high: int) -> bool:
	return (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT) and value >= 0 and value <= high and value == floor(value)

# Saved counts for the known keys; anything else is dropped.
static func _counters(saved: Variant, keys: Array) -> Dictionary:
	var out := {}
	if saved is Dictionary:
		for key in keys:
			var value: Variant = saved.get(key)
			if value is String and value.is_valid_int() and value.to_int() > 0 and str(value.to_int()) == value:
				out[key] = value.to_int()
	return out

# Missing in earlier saves. Whatever cannot be right starts from nothing: none
# of this is a reason to refuse a save.
func restore(saved: Variant) -> void:
	if not saved is Dictionary:
		return
	var groups: Array = Content.GROUPS.map(func(group: Dictionary): return group.id)
	var levels: Variant = saved.get("owned")
	if levels is Dictionary:
		for id in levels:
			var entry := item(str(id))
			# A level above today's top was found and stays.
			if not entry.is_empty() and _whole(levels[id], LEVEL_LIMIT) and levels[id] > 0:
				owned[entry.id] = int(levels[id])
	var worn: Variant = saved.get("equipped")
	if worn is Array:
		for id in worn:
			if typeof(id) != TYPE_STRING or equipped.has(id) or level(id) == 0:
				continue
			var group := group_of(id)
			if group.slots > slots_used(group):
				equipped.append(id)
	tries = _counters(saved.get("tries"), groups)
	found = _counters(saved.get("found"), groups)
	var empty: Variant = saved.get("dry")
	if empty is Dictionary:
		for group in Content.GROUPS:
			var misses := Saved.cut(empty.get(group.id), 0, group.limit - 1)
			if misses >= 0:
				dry[group.id] = misses
	if _wallet!=null: _wallet.restore(saved.get("wallet"))
	counts = _counters(saved.get("counts"), Content.SOURCES.keys())
	var lines: Variant = saved.get("history")
	if lines is Array:
		for line in lines.slice(-LOG_SIZE):
			if typeof(line) == TYPE_STRING and line.length() <= 80:
				history.append(line)
	var grown: Variant = saved.get("growth")
	if grown is Dictionary:
		for group in Content.GROUPS:
			if not group.has("grows"):
				continue
			for entry in group.items:
				if level(entry.id) == 0:
					continue
				var steps := Saved.cut(grown.get(entry.id), 0, group.grows.per * level(entry.id) - 1)
				if steps >= 0:
					growth[entry.id] = steps
	ranks.restore(saved.get("ranks"))
	jobs.restore(saved.get("jobs"))
	farm.restore(saved.get("farm"))
	_refresh_totals()
	goals.restore(saved.get("goals"))
