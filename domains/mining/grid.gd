extends RefCounted
## Legacy shared Mining metadata; World creates the stateful owner.
const Content=preload("res://content/mine.gd")
const NODE_COUNT=Content.NODE_COUNT
const MAX_FLOOR=Content.MAX_FLOOR
static func base_health_for(value:int)->float:return Content.base_health_for(value)
static func health_for(value:int)->float:return Content.health_for(value)
