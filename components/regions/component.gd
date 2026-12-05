extends RefCounted
## Regions: the Works and Seals of the nine regions in content/region_gates.gd.
## Inputs are primitive facts; outputs are detached views or the save block. No
## Session, sibling owner or UI dependency. Everything here is kept through a Reforge.
##
## A region's Works count only while the region is open, and each one stays done
## once met. Ore and bars count from the moment the region opened. A Seal breaks
## when the region's guardians are beaten, enough Works are done and the Bastion
## record is high enough; it opens the next region for good.
##
## Facts: ore and bars (lifetime totals), deepest (this run), beaten (guardians)
## and best (Bastion best wave by tier, tier 1 first).
const Saved = preload("res://core/saved.gd")
const Gates = preload("res://content/region_gates.gd")
const COUNT: int = 9
const COUNTER_MAX: int = 1000000

var _open: int = 0 # Seals broken: regions open past the Hollow.
var _done: Dictionary = {} # Work id -> true, never taken back.
var _clears: Array[int] = [] # By region: runs that cleared its clear floor.
var _reforges: Array[int] = [] # By region: Reforges made from inside it.
var _base: Array[Dictionary] = [] # By region: ore and bars when it opened.

func _init() -> void:
	for i in range(COUNT):
		_clears.append(0)
		_reforges.append(0)
		_base.append({"ore": 0, "bars": 0})

func open_count() -> int:
	return _open
func is_open(region_index: int) -> bool:
	return region_index >= 0 and region_index <= _open
func sealed(region_index: int) -> bool:
	return region_index >= 0 and region_index < _open
func work_done(id: String) -> bool:
	return _done.has(id)
static func work_id(region_index: int, place: int) -> String:
	return "%s.work.%d" % [Gates.REGIONS[region_index].key, place + 1]
func works_done(region_index: int) -> int:
	var out := 0
	for place in range(Gates.WORKS.size()):
		if _done.has(work_id(region_index, place)):
			out += 1
	return out
func done_count() -> int:
	return _done.size()

# The highest Bastion tier with a wave cleared, and that wave; [0, 0] for none.
static func bastion_record(best: Array) -> Array[int]:
	for i in range(best.size() - 1, -1, -1):
		if int(best[i]) > 0:
			return [i + 1, int(best[i])]
	return [0, 0]

static func _bastion_met(best: Array, tier: int, wave: int) -> bool:
	if tier >= 1 and tier <= best.size() and int(best[tier - 1]) >= wave:
		return true
	return bastion_record(best)[0] > tier

static func _fact(facts: Dictionary, key: String) -> int:
	var value: Variant = facts.get(key, 0)
	return int(value) if value is int or value is float else 0

# How far a Work is: [have, need]. Done when have >= need.
func progress(region_index: int, key: String, facts: Dictionary) -> Array[float]:
	var need := Gates.work_target(region_index, key)
	var region: Dictionary = Gates.REGIONS[region_index]
	var have := 0.0
	match key:
		"haul", "return_ore": have = maxi(0, _fact(facts, "ore") - int(_base[region_index].ore))
		"refine", "return_bars": have = maxi(0, _fact(facts, "bars") - int(_base[region_index].bars))
		"clear": have = _clears[region_index] + (1 if _fact(facts, "deepest") > int(need) else 0)
		"deep": have = _fact(facts, "deepest")
		"reforge": have = _reforges[region_index]
		"bastion":
			var best: Array = facts.get("best", []) if facts.get("best") is Array else []
			have = need if _bastion_met(best, region.tier, region.wave) else (int(best[region.tier - 1]) if region.tier <= best.size() else 0)
	if key == "clear":
		need = 3
	return [have, need]

# Marks what the facts now meet. True when anything changed.
func evaluate(facts: Dictionary) -> bool:
	var changed := false
	var again := true
	while again:
		again = false
		for region_index in range(_open + 1):
			for place in range(Gates.WORKS.size()):
				var id := work_id(region_index, place)
				if _done.has(id):
					continue
				var have := progress(region_index, Gates.WORKS[place].key, facts)
				if have[0] >= have[1]:
					_done[id] = true
					changed = true
		if _open < COUNT - 1 and seal_ready(facts):
			_open += 1
			_base[_open] = {"ore": _fact(facts, "ore"), "bars": _fact(facts, "bars")}
			changed = true
			again = true
	return changed

func seal_ready(facts: Dictionary) -> bool:
	return seal_needs(facts).is_empty()

func seal_needs(facts: Dictionary) -> Array[String]:
	if _open >= COUNT - 1:
		return ["the last region has no Seal"]
	var best: Array = facts.get("best", []) if facts.get("best") is Array else []
	var region: Dictionary = Gates.REGIONS[_open]
	var met: bool = _bastion_met(best, region.tier, region.wave)
	return Gates.seal_needs(_open, _fact(facts, "beaten"), works_done(_open), region.tier if met else 0, region.wave if met else 0)

# Called before a Reforge resets the run: the run's deepest floor counts for the
# clear Works of every open region and the Reforge for the region it was made in.
func record_reforge(deepest: int) -> void:
	for region_index in range(_open + 1):
		if deepest > int(Gates.work_target(region_index, "clear")):
			_clears[region_index] = mini(_clears[region_index] + 1, COUNTER_MAX)
	var here: int = mini(Gates.region_index_of_floor(maxi(1, deepest)), _open)
	_reforges[here] = mini(_reforges[here] + 1, COUNTER_MAX)

func view(facts: Dictionary = {}) -> Dictionary:
	var regions: Array[Dictionary] = []
	var beaten: int = _fact(facts, "beaten")
	var deepest: int = maxi(1, _fact(facts, "deepest"))
	for region_index in range(COUNT):
		var region: Dictionary = Gates.REGIONS[region_index]
		var works: Array[Dictionary] = []
		for work in Gates.works(region_index):
			var row: Dictionary = work.duplicate()
			row["done"] = _done.has(work.id)
			row["progress"] = progress(region_index, work.key, facts) if is_open(region_index) else [0.0, 1.0]
			works.append(row)
		# Roles are earned by guardian wins; the first opens the region's system.
		var roles: Array[Dictionary] = []
		var earned := 0
		for role in Gates.roles(region_index):
			var row: Dictionary = role.duplicate()
			row["earned"] = beaten > int(role.guardian)
			earned += 1 if row.earned else 0
			roles.append(row)
		regions.append({"index": region_index, "key": region.key, "name": region.name, "first": region.first, "last": region.last,
			"open": is_open(region_index), "sealed": sealed(region_index), "works": works, "works_done": works_done(region_index),
			"roles": roles, "roles_earned": earned, "system": region.system, "system_open": roles[0].earned,
			"effigies": is_open(region_index) and (region_index > 0 or beaten >= Gates.ROLES.size())})
	return {"open": _open, "regions": regions, "needs": seal_needs(facts), "boons": Gates.boon_slots(deepest)}

func encode() -> Dictionary:
	var done: Array[String] = []
	for id in _done:
		done.append(id)
	done.sort()
	var base: Array = []
	for entry in _base:
		base.append([str(entry.ore), str(entry.bars)])
	return {"open": _open, "done": done, "clears": _clears.duplicate(), "reforges": _reforges.duplicate(), "base": base}

static func _amount(value: Variant) -> int:
	if value is String and value.length() <= 19 and value.is_valid_int() and value.to_int() >= 0:
		return value.to_int()
	return -1

# Missing in earlier saves: the Hollow's counts are then read from what the save
# kept, `reforges` made and the best floor reached. Bad values never refuse a save.
func restore(saved: Variant, reforges: int = 0, best_floor: int = 1) -> void:
	_init_state()
	if not saved is Dictionary:
		_reforges[0] = clampi(reforges, 0, COUNTER_MAX)
		_clears[0] = _reforges[0] if best_floor > int(Gates.work_target(0, "clear")) else 0
		return
	var opened := Saved.cut(saved.get("open"), 0, COUNT - 1)
	if opened >= 0:
		_open = opened
	var known := {}
	for region_index in range(COUNT):
		for place in range(Gates.WORKS.size()):
			known[work_id(region_index, place)] = true
	var done: Variant = saved.get("done")
	if done is Array:
		for id in done:
			if id is String and known.has(id):
				_done[id] = true
	for key in ["clears", "reforges"]:
		var list: Variant = saved.get(key)
		if list is Array:
			for i in range(mini(list.size(), COUNT)):
				var count := Saved.cut(list[i], 0, COUNTER_MAX)
				if count >= 0 and key == "clears":
					_clears[i] = count
				elif count >= 0:
					_reforges[i] = count
	var base: Variant = saved.get("base")
	if base is Array:
		for i in range(mini(base.size(), COUNT)):
			var entry: Variant = base[i]
			if entry is Array and entry.size() == 2 and _amount(entry[0]) >= 0 and _amount(entry[1]) >= 0:
				_base[i] = {"ore": _amount(entry[0]), "bars": _amount(entry[1])}

func _init_state() -> void:
	_open = 0
	_done = {}
	for i in range(COUNT):
		_clears[i] = 0
		_reforges[i] = 0
		_base[i] = {"ore": 0, "bars": 0}

func reforge_policy() -> Dictionary:
	return {"kept": ["regions"], "reset": []}
