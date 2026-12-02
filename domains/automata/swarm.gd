extends RefCounted
## Compatibility metadata; World constructs the Automaton owner.
const Content=preload("res://content/automata.gd")
const RandomStream=preload("res://core/rng.gd")
const AutomataBalance=Content.AutomataBalance
const MAX_COUNT=Content.MAX_COUNT
const REACH_RADIUS=Content.REACH_RADIUS
const SHELLS=Content.SHELLS
const LIMIT=Content.LIMIT
static func rock_point(index:int)->Vector2:return Content.rock_point(index)
static func route_point(route:Dictionary,ahead:float=0.0)->Vector2:return Content.route_point(route,ahead)
static func shell_effect(id:String)->String:return Content.shell_effect(id)
static func rock_cogs(floor_number:int)->int:return Content.rock_cogs(floor_number)
