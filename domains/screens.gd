extends RefCounted
## Compatibility metadata; Navigation owns the saved selections.
const Content=preload("res://content/screens.gd")
const IDS=Content.IDS
const TITLES=Content.TITLES
const MAX_PINS=Content.MAX_PINS
const DEFAULT_PINS=Content.DEFAULT_PINS
static func valid(ids:Array)->bool:return Content.valid(ids)
static func known(saved:Variant)->Array[String]:return Content.known(saved)
static func restore(saved:Variant)->Array[String]:return Content.restore(saved)
