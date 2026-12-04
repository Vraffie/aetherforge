extends RefCounted
## One narrow stock port for the shared resource ledger: how much of a key is held,
## how much more fits, and whole-amount take and give. No stock object, Session or
## sibling is exposed. A missing callback holds nothing, has no room and refuses.
## `keeps` says whether this stock survives a Reforge, so a receipt can remember it.
var keeps: bool
var _held: Callable
var _room: Callable
var _take: Callable
var _give: Callable
func _init(held: Callable = Callable(), room: Callable = Callable(), take: Callable = Callable(), give: Callable = Callable(), kept: bool = false) -> void:
	_held=held
	_room=room
	_take=take
	_give=give
	keeps=kept
func held(key: String) -> int:
	return _count(_held,key)
func room(key: String) -> int:
	return _count(_room,key)
func take(key: String, amount: int) -> bool:
	return amount>=0 and _yes(_take,key,amount)
func give(key: String, amount: int) -> bool:
	return amount>=0 and _yes(_give,key,amount)
# Only a whole number is a count and only `true` is a yes: anything else holds nothing or refuses.
static func _count(port: Callable, key: String) -> int:
	if not port.is_valid(): return 0
	var value: Variant=port.call(key)
	return maxi(0,value) if typeof(value)==TYPE_INT else 0
static func _yes(port: Callable, key: String, amount: int) -> bool:
	if not port.is_valid(): return false
	var value: Variant=port.call(key,amount)
	return typeof(value)==TYPE_BOOL and value
