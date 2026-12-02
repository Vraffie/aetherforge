extends RefCounted
## Compatibility metadata facade; the exact envelope implementation is shared.
const Content=preload("res://content/save_envelope.gd")
const KEY=Content.KEY
const FORMAT=Content.FORMAT
const CONTENT=Content.CONTENT
static func pack(state:String,revision:int,sim_ticks:int,offline_ticks:int)->String:return Content.pack(state,revision,sim_ticks,offline_ticks)
static func is_newer(file:Dictionary)->bool:return Content.is_newer(file)
static func unpack(file:Dictionary)->Dictionary:return Content.unpack(file)
static func _checksum(content:int,revision:String,sim_ticks:String,offline_ticks:String,state:String)->String:return Content._checksum(content,revision,sim_ticks,offline_ticks,state)
static func _whole(value:Variant,low:int,high:int)->bool:return Content._whole(value,low,high)
static func _above(value:Variant,limit:int)->bool:return Content._above(value,limit)
static func _count(value:Variant)->bool:return Content._count(value)
