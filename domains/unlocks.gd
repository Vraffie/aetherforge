extends RefCounted
const Content=preload("res://content/unlocks.gd")
# Which screens are open, and what opens each locked one. It is worked out from
# what the game already keeps, and a screen never locks again. Research, the
# Market and Veins open on the guardian ladder. The goals are placeholders. The
# numbers are in content/balance/unlocks.gd.
const Reforge = preload("res://domains/prestige/reforge.gd")
const Research = preload("res://domains/research/research.gd")
const Ladder = preload("res://domains/mining/ladder.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")
const UnlocksBalance = preload("res://content/balance/unlocks.gd")

static func _beat(index:int)->String:return Content._beat(index)
static func _depth(screen:String)->String:return Content._depth(screen)

static func open(s, id: String) -> bool:
	return s.screen_open(id)

# What the player still has to do, or "" for an open screen.
static func goal(s, id: String) -> String:
	return s.screen_goal(id)
