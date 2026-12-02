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
