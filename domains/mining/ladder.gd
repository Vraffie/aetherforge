extends RefCounted
## Existing guardian/access queries. Navigation owns saved access and notifications.
const Guardians=preload("res://domains/mining/guardians.gd")
const Content=preload("res://content/ladder.gd")
const RUNGS=Content.RUNGS
static func rung_of(id:String)->int:return Content.rung_of(id)
static func screen_of(id:String)->String:return Content.screen_of(id)
static func title(index:int)->String:return Content.title(index)
static func gives(index:int)->String:return Content.gives(index)
static func opens(index:int)->Array:return Content.opens(index)
static func ranked_title(index:int,rank:int)->String:return Content.ranked_title(index,rank)
static func restore(saved:Variant)->Array[String]:return Content.restore(saved)
static func has(s, id: String) -> bool:
	return s.ladder_has(id)

# What the player has to do for a closed id, or "" for an open one.
static func goal(s, id: String) -> String:
	return s.ladder_goal(id)

# What a save from before the ladder could already use, by the rules it was played
# under: Research and Veins from floor 4, the Market from floor 5, every research
# project once Research was open, and the whole Bench after a Reforge. Only what
# its beaten guardians do not already give is listed.
static func earned_before(s) -> Array[String]:
	return s.ladder_earned_before()
