extends RefCounted
## Stateless legacy Session adapter to the private guardian owner.
const Content=preload("res://content/guardians.gd")
const Frame=preload("res://contracts/guardian_frame.gd")
const SPACING=Content.SPACING
const COUNT=Content.COUNT
var _provider
func attach_provider(provider)->void:_provider=provider
func _frame(s)->Dictionary:return Frame.make() if s==null else s.guardian_frame()
static func floor_of(index: int) -> int:
	return Content.floor_of(index)
static func health(index: int) -> float:
	return Content.health(index)
static func armour_of(index: int) -> float:
	return Content.armour_of(index)
static func passed_by(floor_number: int) -> int:
	return Content.passed_by(floor_number)
func ceiling() -> int:
	return _provider.ceiling()
func all_beaten() -> bool:
	return _provider.all_beaten()
func armour() -> float:
	return _provider.armour()
func remaining() -> float:
	return _provider.remaining()
func pierce(strike: float) -> float:
	return _provider.pierce(strike)
func blow(s) -> float:
	return _provider.blow(_frame(s))
func reached(s) -> bool:
	return _provider.reached(_frame(s))
func refusal(s) -> String:
	return _provider.refusal(_frame(s))
func start(s) -> bool:
	return _provider.start(_frame(s))
func stop() -> void:
	return _provider.stop()
static func reward(index: int) -> Dictionary:
	return Content.reward(index)
func advance_tick(s) -> int:
	if _provider.fight()==0 and _provider.cooldown()==0:return -1
	return _provider.advance_tick(_frame(s))
func encode() -> Dictionary:
	return _provider.encode()
static func _whole(value: Variant, high: int) -> bool:
	return Content._whole(value,high)
func restore(saved: Variant, deepest: int) -> bool:
	return _provider.restore(saved,deepest)

func beaten()->int:return _provider.beaten()
func dealt()->float:return _provider.dealt()
func fight()->int:return _provider.fight()
func cooldown()->int:return _provider.cooldown()
func swing()->int:return _provider.swing()
func cut()->int:return _provider.cut()
func configure_cut(value:int)->void:_provider.configure_cut(value)
func unlocked()->bool:return _provider.unlocked()
func reforge_policy()->String:return _provider.reforge_policy()
