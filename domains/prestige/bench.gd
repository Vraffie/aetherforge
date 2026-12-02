extends RefCounted
## Legacy stateless Bench metadata. World creates the owner.
const Content=preload("res://content/bench.gd")
const FLOOR_HIGH=Content.FLOOR_HIGH
const LEVEL_HIGH=Content.LEVEL_HIGH
const WAITS=Content.WAITS
const MINUTE_TICKS=Content.MINUTE_TICKS
static func level_low()->int:return Content.level_low()
static func floor_low()->int:return Content.floor_low()
static func effect(id:String,at_level:int)->String:return Content.effect(id,at_level)
static func _whole(value:Variant,low:int,high:int)->bool:return Content._whole(value,low,high)
