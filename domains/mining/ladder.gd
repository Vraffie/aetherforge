extends RefCounted
## Existing guardian/access queries. Navigation owns saved access and notifications.
const Guardians=preload("res://domains/mining/guardians.gd")
const Content=preload("res://content/ladder.gd")
const RUNGS=Content.RUNGS
const SECOND_REWARD=Content.SECOND_REWARD
static func rung_of(id:String)->int:return Content.rung_of(id)
static func screen_of(id:String)->String:return Content.screen_of(id)
static func title(index:int)->String:return Content.title(index)
static func restore(saved:Variant)->Array[String]:return Content.restore(saved)
static func has(s, id: String) -> bool:
	return s.guardians.beaten() >= rung_of(id) or s.navigation.has_access(id)

# What the player has to do for a closed id, or "" for an open one.
static func goal(s, id: String) -> String:
	if has(s, id):
		return ""
	var index := rung_of(id) - 1
	return "Beat the %s on floor %d" % [title(index), Guardians.floor_of(index)]

# What a save from before the ladder could already use, by the rules it was played
# under: Research and Veins from floor 4, the Market from floor 5, every research
# project once Research was open, and the whole Bench after a Reforge. Only what
# its beaten guardians do not already give is listed.
static func earned_before(s) -> Array[String]:
	var ids: Array[String] = []
	var reforged: bool = s.prestige.reforges() > 0
	var researching: bool = reforged or s.best_floor() >= 4
	for rung in RUNGS:
		for id in rung.opens:
			var earned := researching
			if id == "market":
				earned = reforged or s.best_floor() >= 5
			elif id == "bench.clockwork":
				earned = reforged
			elif id == "heirlooms.great":
				earned = false # Newer than the ladder, so no older save had it.
			if earned and s.guardians.beaten() < rung_of(id):
				ids.append(id)
	return ids
