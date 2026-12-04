extends RefCounted
# Which screens are open, and what opens each locked one. It is worked out from
# what the game already keeps, and a screen never locks again. Research, the
# Market and Veins open on the guardian ladder. The goals are placeholders. The
# numbers are in content/balance/unlocks.gd.
const Reforge = preload("res://content/reforge.gd")
const Research = preload("res://content/research.gd")
const Ladder = preload("res://content/ladder.gd")
const Guardians = preload("res://content/guardians.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")
const UnlocksBalance = preload("res://content/balance/unlocks.gd")

# The conditions as they stood when saves began to keep what they had opened.
# Frozen, not tunable: a save without "opened" is read by these, whatever the
# numbers in content/balance/unlocks.gd and the ladder say now.
const FIRST_SCREEN_FLOORS: Dictionary = {"supplies": 4, "exploration": 7, "arcanum": 10, "cultivation": 7, "provisions": 7}
const FIRST_SCREEN_GUARDIANS: Dictionary = {"challenges": 1, "records": 1, "mastery": 3}
const FIRST_TACTICS_WAVES: int = 10
const FIRST_RUNGS: Dictionary = {"research": 1, "market": 2, "veins": 3, "research.lodes": 4, "research.gears": 5, "research.lamps": 6, "research.watch": 6, "bench.clockwork": 7, "research.bits": 8, "heirlooms.great": 8, "research.draught": 9, "research.atlas": 10}

# The screens and ladder ids that the numbers of today open for what was reached.
static func now_open(best_floor: int, beaten: int, waves: int) -> Array[String]:
	var rungs := {}
	for i in range(Ladder.RUNGS.size()):
		for id in Ladder.RUNGS[i].opens:
			rungs[id] = i + 1
	var challenges: int = UnlocksBalance.challenge_guardians
	var screens := {"challenges": challenges, "records": challenges, "mastery": UnlocksBalance.mastery_guardians}
	return _open([best_floor, beaten, waves], UnlocksBalance.screen_floors, screens, UnlocksBalance.tactics_waves, rungs)

# The same by the frozen numbers.
static func first_open(best_floor: int, beaten: int, waves: int) -> Array[String]:
	return _open([best_floor, beaten, waves], FIRST_SCREEN_FLOORS, FIRST_SCREEN_GUARDIANS, FIRST_TACTICS_WAVES, FIRST_RUNGS)

# `reached` is the best floor, the guardians beaten and the Bastion waves cleared.
static func _open(reached: Array, floors: Dictionary, screens: Dictionary, waves: int, rungs: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	for id in floors:
		if reached[0] >= floors[id]:
			ids.append(id)
	for table in [screens, rungs]:
		for id in table:
			if reached[1] >= table[id] and not ids.has(id):
				ids.append(id)
	if reached[2] >= waves:
		ids.append("tactics")
	ids.sort()
	return ids

static func _beat(index: int) -> String:
	var name: String = Ladder.title(index) if index < Ladder.RUNGS.size() else "guardian"
	return "Beat the %s on floor %d" % [name, Guardians.floor_of(index)]

# The goal of a screen that opens by depth. A floor just past a guardian is
# reached by beating it.
static func _depth(screen: String) -> String:
	var floor_number: int = UnlocksBalance.screen_floors[screen]
	var gate := floor_number - 1
	if gate > 0 and gate % Guardians.floor_of(0) == 0:
		return "Beat the guardian on floor %d" % gate
	return "Reach floor %d" % floor_number
