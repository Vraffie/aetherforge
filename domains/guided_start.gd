extends RefCounted
## Legacy Session adapter; the Guide owner receives primitive facts.
const Content=preload("res://content/guide.gd")
const DropBalance=Content.DropBalance
const TITLES=Content.TITLES
const MINUTES=Content.MINUTES
const ORE=Content.ORE
const BAR=Content.BAR
const PICK=Content.PICK
const HELPER=Content.HELPER
const WAVE=Content.WAVE
const CACHE=Content.CACHE
const DRILL=Content.DRILL
const PREVIEW=Content.PREVIEW
const DONE=Content.DONE
var _provider
func attach(provider)->void:_provider=provider
func step()->int:return _provider.step()
func paused()->bool:return _provider.paused()
func set_paused(on:bool)->bool:return _provider.set_paused(on)
func finish()->bool:return _provider.finish()
func encode()->Dictionary:return _provider.encode()
func restore(saved:Variant)->void:_provider.restore(saved)
func destination(s)->String:return _provider.destination(s.guide_frame())
func instruction(s)->String:return _provider.instruction(s.guide_frame())
func update(s)->bool:return _provider.update(s.guide_frame())
func advance(ticks:int)->bool:return _provider.advance(ticks)
func unlocked()->bool:return _provider.unlocked()
func reforge_policy()->String:return _provider.reforge_policy()
