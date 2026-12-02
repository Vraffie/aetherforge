extends RefCounted
## Compatible device-preference facade. World is the sole owner constructor.
const Content=preload("res://content/preferences.gd")
const World=preload("res://simulation/world.gd")
const PATH:String=Content.PATH
const MAX_BYTES:int=Content.MAX_BYTES
const DEFAULTS:Dictionary=Content.DEFAULTS
static func read(path:String=PATH)->Dictionary:
	return World.create_preferences().read(path)
static func write(values:Dictionary,path:String=PATH)->bool:
	return World.create_preferences().write(values,path)
