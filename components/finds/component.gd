extends RefCounted
## Independent collection, equipment, growth and acquisition-history owner.
signal effects_changed
const SourceUnlocks=preload("res://content/balance/unlocks.gd")
const Content=preload("res://content/finds.gd")
const Saved=preload("res://core/saved.gd")
const Chance=preload("res://core/chance.gd")
const Currency=preload("res://contracts/currency_port.gd")
const LIMIT: int=Content.LIMIT
const LEVEL_LIMIT: int=Content.LEVEL_LIMIT
const LOG_SIZE: int=Content.LOG_SIZE
const UPGRADE_SHARDS: int=Content.UPGRADE_SHARDS
var _owned: Dictionary = {} # Item id to level.
var _equipped: Array[String] = [] # Items working in a group with slots.
var _tries: Dictionary = {} # Group id to events rolled.
var _dry: Dictionary = {} # Group id to empty rolls since the last find.
var _found: Dictionary = {} # Group id to finds.
var _counts: Dictionary = {} # Event name to times it happened.
var _history: Array[String] = [] # The latest finds, oldest first.
var _growth: Dictionary = {} # Item id to events counted towards its next level.
var _totals: Dictionary={}
var _currency: Currency
func _init(currency: Currency = null) -> void:
	_currency=currency if currency!=null else Currency.new()
func effects() -> Dictionary:
	return _totals.duplicate()
func refresh() -> void:
	_refresh_totals()
func _changed() -> void:
	_refresh_totals()
	effects_changed.emit()
func is_equipped(id: String) -> bool:
	return _equipped.has(id)
func tracked(field: String, id: String) -> int:
	match field:
		"tries": return _tries.get(id,0)
		"dry": return _dry.get(id,0)
		"found": return _found.get(id,0)
		"counts": return _counts.get(id,0)
		"growth": return _growth.get(id,0)
	return 0
func record_note(words: String) -> void:
	_note(words)

func level(id: String) -> int:
	return _owned.get(id, 0)

func count(event: String) -> int:
	return _counts.get(event, 0)

func owned_in(group_id: String) -> int:
	return Content._group(group_id).items.filter(func(entry: Dictionary): return level(entry.id) > 0).size()

func levels_in(group_id: String) -> int:
	var total := 0
	for entry in Content._group(group_id).items:
		total += level(entry.id)
	return total

func _refresh_totals() -> void:
	_totals.clear()
	for group in Content.GROUPS:
		for entry in group.items:
			if level(entry.id) == 0 or (group.slots > 0 and not _equipped.has(entry.id)):
				continue
			_totals[entry.effect] = _totals.get(entry.effect, 0) + entry.step * level(entry.id)

func event(name: String, seed_value: int) -> void:
	events(name, seed_value, 1)

# The same event `times` times in a row, as one call each would give.
func events(name: String, seed_value: int, times: int) -> void:
	var listening: Array = Content._listening(name)
	for i in range(times):
		_event(name, seed_value, listening)

func _event(name: String, seed_value: int, listening: Array) -> void:
	_counts[name] = count(name) + mini(1, LIMIT - count(name))
	for group in listening:
		if group.has("grows") and group.grows.event == name:
			_grow(group)
		if group.sources.has(name):
			_roll(seed_value, group)

func _grow(group: Dictionary) -> void:
	for entry in group.items:
		var held_level := level(entry.id)
		if not _equipped.has(entry.id) or held_level >= Content._top(entry):
			continue
		_growth[entry.id] = _growth.get(entry.id, 0) + 1
		if _growth[entry.id] >= group.grows.per * held_level:
			_growth.erase(entry.id)
			_owned[entry.id] = held_level + 1
			_note("%s grew to level %d" % [entry.title, held_level + 1])
			_changed()

func _roll(seed_value: int, group: Dictionary) -> void:
	var id: String = group.id
	_tries[id] = _tries.get(id, 0) + 1
	_dry[id] = _dry.get(id, 0) + 1
	if _dry[id] < group.limit and Chance.draw(seed_value, "find." + id, _tries[id]) >= group.percent:
		return
	_dry[id] = 0
	_found[id] = _found.get(id, 0) + 1
	var pool: Array = group.items.filter(func(entry: Dictionary): return level(entry.id) == 0)
	if pool.is_empty():
		pool = group.items
	var entry: Dictionary = pool[Chance.draw(seed_value, "which." + id, _found[id]) % pool.size()]
	var before := level(entry.id)
	if before >= Content._top(entry):
		if _currency.give(Content.SHARD_ID, 1):
			_note("%s again: +1 shard" % entry.title)
		return
	_owned[entry.id] = before + 1
	_note("%s, level %d" % [entry.title, before + 1])
	_changed()

func _note(words: String) -> void:
	_history.append(words)
	if _history.size() > LOG_SIZE:
		_history.remove_at(0)

func slots_used(group: Dictionary) -> int:
	return group.items.filter(func(entry: Dictionary): return _equipped.has(entry.id)).size()

func equip(id: String) -> bool:
	var group := Content.group_of(id)
	if group.is_empty() or group.slots == 0 or level(id) == 0:
		return false
	if _equipped.has(id):
		_equipped.erase(id)
	elif slots_used(group) < group.slots:
		_equipped.append(id)
	else:
		return false
	_changed()
	return true

func upgrade_price(id: String) -> int:
	var entry := Content.item(id)
	if entry.is_empty() or level(id) == 0 or level(id) >= Content._top(entry):
		return -1
	return UPGRADE_SHARDS * level(id)

func upgrade(id: String) -> bool:
	var price := upgrade_price(id)
	if price < 0 or _currency.held(Content.SHARD_ID) < price:
		return false
	if not _currency.take(Content.SHARD_ID,price): return false
	_owned[id] = level(id) + 1
	_changed()
	return true

func _strings(values: Dictionary) -> Dictionary:
	var out := {}
	for key in values:
		out[key] = str(values[key])
	return out

static func _whole(value: Variant, high: int) -> bool:
	return (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT) and value >= 0 and value <= high and value == floor(value)

static func _counters(saved: Variant, keys: Array) -> Dictionary:
	var out := {}
	if saved is Dictionary:
		for key in keys:
			var value: Variant = saved.get(key)
			if value is String and value.is_valid_int() and value.to_int() > 0 and str(value.to_int()) == value:
				out[key] = value.to_int()
	return out

func restore(saved: Variant) -> void:
	if not saved is Dictionary:
		return
	var groups: Array = Content.GROUPS.map(func(group: Dictionary): return group.id)
	var levels: Variant = saved.get("owned")
	if levels is Dictionary:
		for id in levels:
			var entry := Content.item(str(id))
			# A level above today's top was found and stays.
			if not entry.is_empty() and _whole(levels[id], LEVEL_LIMIT) and levels[id] > 0:
				_owned[entry.id] = int(levels[id])
	var worn: Variant = saved.get("equipped")
	if worn is Array:
		for id in worn:
			if typeof(id) != TYPE_STRING or _equipped.has(id) or level(id) == 0:
				continue
			var group := Content.group_of(id)
			if group.slots > slots_used(group):
				_equipped.append(id)
	_tries = _counters(saved.get("tries"), groups)
	_found = _counters(saved.get("found"), groups)
	var empty: Variant = saved.get("dry")
	if empty is Dictionary:
		for group in Content.GROUPS:
			var misses := Saved.cut(empty.get(group.id), 0, group.limit - 1)
			if misses >= 0:
				_dry[group.id] = misses
	_counts = _counters(saved.get("counts"), Content.SOURCES.keys())
	var lines: Variant = saved.get("history")
	if lines is Array:
		for line in lines.slice(-LOG_SIZE):
			if typeof(line) == TYPE_STRING and line.length() <= 80:
				_history.append(line)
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
					_growth[entry.id] = steps
	_refresh_totals()

func encode() -> Dictionary:
	return {"owned":_owned.duplicate(),"equipped":_equipped.duplicate(),"tries":_strings(_tries),"dry":_dry.duplicate(),"found":_strings(_found),"counts":_strings(_counts),"history":_history.duplicate(),"growth":_growth.duplicate()}
func view() -> Dictionary:
	return {"owned":_owned.duplicate(),"equipped":_equipped.duplicate(),"tries":_tries.duplicate(),"dry":_dry.duplicate(),"found":_found.duplicate(),"counts":_counts.duplicate(),"history":_history.duplicate(),"growth":_growth.duplicate()}
func unlocked(best_floor: int = 0, screen: String = "collections") -> bool:
	if SourceUnlocks.screen_floors.has(screen): return best_floor>=SourceUnlocks.screen_floors[screen]
	for group in Content.GROUPS:
		if group.screen==screen and owned_in(group.id)>0: return true
	return false
func actions() -> Array[String]:
	return ["venture_equip","venture_upgrade"]
func advance(ticks: int, _away: bool = false) -> bool:
	return ticks>=0 # Event notifications own all progress and RNG.
func reforge_policy() -> Dictionary:
	return {"kept":Content.SAVE_PATHS.duplicate(),"reset":[]}
