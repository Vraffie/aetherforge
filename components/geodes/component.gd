extends RefCounted
# Geodes turn up by chance in broken rocks and are only earned that way. The odds
# are shown, and bad luck has a limit both on finding one and on its grade. Every
# result follows from the game's saved seed and a saved count, so reloading cannot
# change it. All numbers are our own and provisional.
const Saved = preload("res://core/saved.gd")
const DropBalance = preload("res://content/balance/drops.gd")
const Content=preload("res://content/geodes.gd")
const Chance=preload("res://core/chance.gd")
const KINDS: Array[String]=Content.KINDS
const LIMIT: int = 9223372036854775807

var _rolls: int = 0 # Rocks that have had their chance.
var _dry: int = 0 # Of those, the ones since the last geode.
var _found: int = 0
var _opened: int = 0
var _since_best: int = 0 # Geodes opened since the last of the best grade.

# One broken rock. True when it held a geode.
func record_rock(seed_value: int) -> bool:
	if _rolls >= LIMIT:
		return false
	_rolls += 1
	_dry += 1
	if _dry < DropBalance.geode_find_limit and Chance.draw(seed_value, "find", _rolls) >= DropBalance.geode_find_percent:
		return false
	_dry = 0
	_found += 1
	return true

func waiting() -> int:
	return _found - _opened

# Rocks left until one is certain, counting that rock.
func rocks_to_certain() -> int:
	return DropBalance.geode_find_limit - _dry

# Geodes left to open until the best grade is certain, counting that one.
func opens_to_best() -> int:
	return DropBalance.geode_best_limit - _since_best

# Returns [grade index, kind], or an empty array when none is waiting.
func open(seed_value: int) -> Array:
	if waiting() <= 0:
		return []
	_opened += 1
	var grade := DropBalance.geode_grades.size() - 1
	if _since_best + 1 < DropBalance.geode_best_limit:
		var left := Chance.draw(seed_value, "grade", _opened)
		grade = 0
		while left >= DropBalance.geode_grades[grade].percent:
			left -= DropBalance.geode_grades[grade].percent
			grade += 1
	_since_best = 0 if grade == DropBalance.geode_grades.size() - 1 else _since_best + 1
	return [grade, KINDS[Chance.draw(seed_value, "kind", _opened) % KINDS.size()]]

func encode() -> Dictionary:
	return {"rolls": str(_rolls), "dry": _dry, "found": str(_found), "opened": str(_opened), "since_best": _since_best}

# Missing in earlier saves. Values that cannot be right start again from nothing:
# geodes are never a reason to refuse a save.
func restore(saved: Variant) -> void:
	if not saved is Dictionary:
		return
	var counts: Array[int] = []
	for key in ["rolls", "found", "opened"]:
		var value: Variant = saved.get(key)
		if not (value is String and value.is_valid_int() and value.to_int() >= 0 and str(value.to_int()) == value):
			return
		counts.append(value.to_int())
	# A bad-luck count past today's limit is cut to just under it.
	var misses := Saved.cut(saved.get("dry"), 0, DropBalance.geode_find_limit - 1)
	var without_best := Saved.cut(saved.get("since_best"), 0, DropBalance.geode_best_limit - 1)
	if misses < 0 or without_best < 0:
		return
	if counts[2] > counts[1] or counts[1] > counts[0] or saved.dry > counts[0] or saved.since_best > counts[2]:
		return
	_rolls = counts[0]
	_found = counts[1]
	_opened = counts[2]
	_dry = misses
	_since_best = without_best

func count(id: String) -> int:
	match id:
		"rolls": return _rolls
		"dry": return _dry
		"found": return _found
		"opened": return _opened
		"since_best": return _since_best
	return 0
func view() -> Dictionary:
	return {"rolls":_rolls,"dry":_dry,"found":_found,"opened":_opened,"since_best":_since_best}
func unlocked() -> bool:
	return true
func actions() -> Array[String]:
	return ["open_geode"]
func advance(ticks: int, _away: bool = false) -> bool:
	# Rock notifications own all attempts. Time alone never generates a result.
	return ticks>=0
func reforge_policy() -> Dictionary:
	return {"kept":[Content.SAVE_KEY],"reset":[]}
