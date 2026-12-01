extends RefCounted
# Geodes turn up by chance in broken rocks and are only earned that way. The odds
# are shown, and bad luck has a limit both on finding one and on its grade. Every
# result follows from the game's saved seed and a saved count, so reloading cannot
# change it. All numbers are our own and provisional.
const Saved = preload("res://core/saved.gd")
const FIND_PERCENT: int = 2 # For each broken rock.
const FIND_LIMIT: int = 100 # This rock since the last geode is certain to hold one.
const BEST_LIMIT: int = 30 # This geode since the last of the best grade is one.
# From common to best. "percent" adds up to 100; "worth" scales what is inside.
const GRADES: Array = [
	{"id": "plain", "title": "Plain", "percent": 70, "worth": 1},
	{"id": "bright", "title": "Bright", "percent": 25, "worth": 3},
	{"id": "radiant", "title": "Radiant", "percent": 5, "worth": 10},
]
const KINDS: Array[String] = ["bars", "cogs", "xp"] # Equally likely.
const COGS_PER_WORTH: int = 10 # Times the Cogs one rock on the floor gives.
const XP_PER_WORTH: int = 10 # Times the XP one rock on the floor gives.
const LIMIT: int = 9223372036854775807

var rolls: int = 0 # Rocks that have had their chance.
var dry: int = 0 # Of those, the ones since the last geode.
var found: int = 0
var opened: int = 0
var since_best: int = 0 # Geodes opened since the last of the best grade.

# A number from 0 to 99 that depends only on its arguments. Hashing keeps it the
# same on every engine version, which a random number generator does not promise.
static func draw(seed_value: int, stream: String, number: int) -> int:
	return ("%d:%s:%d" % [seed_value, stream, number]).sha256_buffer().decode_u32(0) % 100

# One broken rock. True when it held a geode.
func record_rock(seed_value: int) -> bool:
	if rolls >= LIMIT:
		return false
	rolls += 1
	dry += 1
	if dry < FIND_LIMIT and draw(seed_value, "find", rolls) >= FIND_PERCENT:
		return false
	dry = 0
	found += 1
	return true

func waiting() -> int:
	return found - opened

# Rocks left until one is certain, counting that rock.
func rocks_to_certain() -> int:
	return FIND_LIMIT - dry

# Geodes left to open until the best grade is certain, counting that one.
func opens_to_best() -> int:
	return BEST_LIMIT - since_best

# Returns [grade index, kind], or an empty array when none is waiting.
func open(seed_value: int) -> Array:
	if waiting() <= 0:
		return []
	opened += 1
	var grade := GRADES.size() - 1
	if since_best + 1 < BEST_LIMIT:
		var left := draw(seed_value, "grade", opened)
		grade = 0
		while left >= GRADES[grade].percent:
			left -= GRADES[grade].percent
			grade += 1
	since_best = 0 if grade == GRADES.size() - 1 else since_best + 1
	return [grade, KINDS[draw(seed_value, "kind", opened) % KINDS.size()]]

# How many tries one success takes on average, when each has this chance and the
# last of `limit` tries is certain.
static func average_wait(percent: int, limit: int) -> float:
	var chance := percent / 100.0
	return (1.0 - pow(1.0 - chance, limit)) / chance

# Each grade's share over many geodes, in percent. The limit raises the best.
static func long_run_percents() -> Array[float]:
	var best: Dictionary = GRADES[-1]
	var best_share := 1.0 / average_wait(best.percent, BEST_LIMIT)
	var out: Array[float] = []
	for index in range(GRADES.size() - 1):
		out.append((1.0 - best_share) * GRADES[index].percent / (100 - best.percent) * 100.0)
	out.append(best_share * 100.0)
	return out

func encode() -> Dictionary:
	return {"rolls": str(rolls), "dry": dry, "found": str(found), "opened": str(opened), "since_best": since_best}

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
	var misses := Saved.cut(saved.get("dry"), 0, FIND_LIMIT - 1)
	var without_best := Saved.cut(saved.get("since_best"), 0, BEST_LIMIT - 1)
	if misses < 0 or without_best < 0:
		return
	if counts[2] > counts[1] or counts[1] > counts[0] or saved.dry > counts[0] or saved.since_best > counts[2]:
		return
	rolls = counts[0]
	found = counts[1]
	opened = counts[2]
	dry = misses
	since_best = without_best
