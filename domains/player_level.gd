extends RefCounted
## Compatibility metadata; Level state belongs to its component.
const Content=preload("res://content/level.gd")
const POINT=Content.POINT
const MAX_LEVEL=Content.MAX_LEVEL
static func limit(guardians_beaten:int,rank:int=0)->int:return Content.limit(guardians_beaten,rank)
static func cost(level:int)->int:return Content.cost(level)
static func total_for(level:int)->int:return Content.total_for(level)
static func level_for(xp:int)->int:return Content.level_for(xp)
