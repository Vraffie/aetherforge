extends RefCounted
## Legacy stateless Market adapter; World supplies its owner.
const Content=preload("res://content/market.gd")
const PORTIONS=Content.PORTIONS
const GOLD_MAX: int=Content.GOLD_MAX
var _provider
func _init(provider = null) -> void:
	_provider=provider
func provider():
	return _provider
func attach_provider(provider) -> void:
	_provider=provider
func state_view() -> Dictionary:
	return _provider.state_view()
func balance() -> int:
	return _provider.balance()
func gear_level(id: String) -> int:
	return _provider.gear_level(id)
static func portion(held: int, percent: int) -> int:
	return Content.portion(held,percent)

func quote(s, tier: int, percent: int) -> Array[int]:
	return _provider.quote(s.market_context(),tier,percent)

func sell(s, tier: int, percent: int) -> int:
	return _provider.sell(s.market_context(),tier,percent)

func price(id: String) -> int:
	return _provider.price(id)

func buy(id: String) -> bool:
	return _provider.buy(id)

func bonus(effect: String) -> int:
	return _provider.bonus(effect)

func order_size() -> int:
	return _provider.order_size()

func can_fill(s) -> bool:
	return _provider.can_fill(s.market_context())

func fill(s) -> bool:
	return _provider.fill(s.market_context())

func encode() -> Dictionary:
	return _provider.encode()

func restore(saved: Variant) -> void:
	_provider.restore(saved)
