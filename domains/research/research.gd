extends RefCounted
## Stateless legacy Research adapter. Tables/rules/state have separate owners.
const Content=preload("res://content/research.gd")
const QUEUE_MAX: int=Content.QUEUE_MAX
const TICKS_PER_MINUTE: int=Content.TICKS_PER_MINUTE
const PROJECTS=Content.PROJECTS
const EFFECT_TEXT=Content.EFFECT_TEXT
const LIMIT: int=Content.LIMIT
var _provider
func _init(provider = null) -> void:
	_provider=provider
func provider():
	return _provider
func attach_provider(provider) -> void:
	_provider=provider
func state_view() -> Dictionary:
	return _provider.state_view()

static func find(id: String) -> Dictionary:
	return Content.find(id)

static func ticks_for(id: String) -> int:
	return Content.ticks_for(id)

static func effect_text(id: String) -> String:
	return Content.effect_text(id)

func bonus(effect: String) -> int:
	return _provider.bonus(effect)

func position(id: String) -> int:
	return _provider.position(id)

func missing(id: String) -> Array:
	return _provider.missing(id)

func ticks_left() -> int:
	return _provider.ticks_left()

func can_start(s, id: String) -> bool:
	return _provider.can_start(s.research_context(),id)

func start(s, id: String) -> bool:
	return _provider.start(s.research_context(),id)

func cancelled_with(id: String) -> Array[String]:
	return _provider.cancelled_with(id)

func cancel(s, id: String) -> int:
	return _provider.cancel(s.research_context(),id)

func advance_tick() -> String:
	return _provider.advance_tick()

func quiet_ticks() -> int:
	return _provider.quiet_ticks()

func skip(ticks: int) -> void:
	_provider.skip(ticks)

func encode() -> Dictionary:
	return _provider.encode()

func restore(saved: Variant, reforges: int) -> void:
	_provider.restore(saved,reforges)
