extends RefCounted
## Compatibility metadata; Navigation owns the saved selections.
const Content=preload("res://content/screens.gd")
const IDS=Content.IDS
const TITLES=Content.TITLES
const MINE=Content.MINE
const MINE_TITLES=Content.MINE_TITLES
const MAX_PINS=Content.MAX_PINS
const DEFAULT_PINS=Content.DEFAULT_PINS
static func valid(ids:Array)->bool:return Content.valid(ids)
static func known(saved:Variant)->Array[String]:return Content.known(saved)
static func restore(saved:Variant)->Array[String]:return Content.restore(saved)
static func page_of(id:String)->int:return Content.page_of(id)
static func id_at(page:int)->String:return Content.id_at(page)
static func back_action(id:String,last_back_ms:int,now_ms:int)->String:return Content.back_action(id,last_back_ms,now_ms)
static func title(id:String)->String:return Content.title(id)
