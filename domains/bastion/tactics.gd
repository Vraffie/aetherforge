extends RefCounted
## Legacy Session adapter. The owner receives only primitive contexts.
const Content=preload("res://content/tactics.gd")
const Chance=preload("res://core/chance.gd")
const Saved=preload("res://core/saved.gd")
const LIMIT=Content.LIMIT
const LOG_SIZE=Content.LOG_SIZE
const PRESETS_KEPT=Content.PRESETS_KEPT
const THREAT_TEXT=Content.THREAT_TEXT
var _provider
func attach_provider(provider)->void:_provider=provider
func cards()->Dictionary:return _provider.cards()
func modules()->Array[String]:return _provider.modules()
func research()->Array[String]:return _provider.research()
func loadout()->Dictionary:return _provider.loadout()
func presets()->Array:return _provider.presets()
func rolls()->Dictionary:return _provider.rolls()
func dry()->Dictionary:return _provider.dry()
func history()->Array[String]:return _provider.history()
func hound_waves()->int:return _provider.hound_waves()
func seals()->int:return _provider.seals()
func seal_waves()->int:return _provider.seal_waves()
static func blank() -> Dictionary:
	return Content.blank()
static func ring_of(socket: String) -> Dictionary:
	return Content.ring_of(socket)
static func power_goal(entry: Dictionary) -> String:
	return Content.power_goal(entry)
static func _button(text: String, enabled: bool, op: String, id: String) -> Dictionary:
	return Content._button(text,enabled,op,id)
static func _whole(value: Variant, low: int, high: int) -> bool:
	return Content._whole(value,low,high)
static func _counter(value: Variant) -> bool:
	return Content._counter(value)
static func _loadout(saved: Variant) -> Dictionary:
	return Content._loadout(saved)
func slots() -> int:
	return _provider.slots()
func open_sockets(s) -> Array[String]:
	return _provider.open_sockets(s.tactics_context())
func hound_earned(s) -> bool:
	return _provider.hound_earned(s.tactics_context())
func hound_level() -> int:
	return _provider.hound_level()
func drone_ready(id: String) -> bool:
	return _provider.drone_ready(id)
func power_open(s, id: String) -> bool:
	return _provider.power_open(s.tactics_context(),id)
func usable(s, wanted: Dictionary) -> Dictionary:
	return _provider.usable(s.tactics_context(),wanted)
func kit(s) -> Dictionary:
	return _provider.kit(s.tactics_context())
func wave_cleared(s, wave_number: int) -> void:
	_provider.wave_cleared(s.tactics_context(),wave_number)
func act(s, op: String, id: String) -> bool:
	return _provider.act(s.tactics_context(),op,id)
func can_buy(s, id: String) -> bool:
	return _provider.can_buy(s.tactics_context(),id)
func buy(s, id: String) -> bool:
	return _provider.buy(s.tactics_context(),id)
func view(s) -> Dictionary:
	return _provider.view(s.tactics_context())
func encode() -> Dictionary:
	return _provider.encode()
func restore(saved: Variant) -> void:
	_provider.restore(saved)
func unlocked(s)->bool:return _provider.unlocked(s.tactics_context())
func reforge_policy()->String:return _provider.reforge_policy()
func advance(ticks:int)->bool:return _provider.advance(ticks)
