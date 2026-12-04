extends RefCounted
## Compatibility projection facade. No component construction or Session traversal.
const Content=preload("res://content/completion.gd")
const Grid=Content.Grid
const Guardians=Content.Guardians
const Upgrades=Content.Upgrades
const Research=Content.Research
const SkillTree=Content.SkillTree
const Swarm=Content.Swarm
const AutomataBalance=Content.AutomataBalance
const Bastion=Content.Bastion
const Heirlooms=Content.Heirlooms
const Bench=Content.Bench
const Goals=Content.Goals
const Venture=Content.Venture
const DropBalance=Content.DropBalance
const PrestigeBalance=Content.PrestigeBalance
const WORKSHOP=Content.WORKSHOP
static func areas(s)->Array[Dictionary]:return s.completion_areas()
static func percent(s)->int:return Content.tenths(areas(s))
static func tenths_of(done:int,of:int)->int:return Content.tenths_of(done,of)
static func tenths(list:Array)->int:return Content.tenths(list)
static func text(value:int)->String:return Content.text(value)
static func area_text(area:Dictionary)->String:return Content.area_text(area)
static func points_text(points:Dictionary)->String:return Content.points_text(points)
static func grouped(value:int)->String:return Content.grouped(value)
static func explanation(count:int)->String:return Content.explanation(count)
static func _area(out:Array[Dictionary],id:String,title:String,done:int,of:int)->void:Content._area(out,id,title,done,of)
static func _levels(owned:Dictionary,table:Dictionary)->int:return Content._levels(owned,table)
static func _tops(table:Dictionary)->int:return Content._tops(table)
