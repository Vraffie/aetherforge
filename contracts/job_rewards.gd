extends RefCounted
## Accepted preflight guarantees synchronous ordered grants/notifications.
## Providers must reject unavailable reward/event ties before any mutation.
var _available: Callable
var _grant: Callable
var _event: Callable
func _init(available: Callable = Callable(), grant: Callable = Callable(), event: Callable = Callable()) -> void:
	_available=available
	_grant=grant
	_event=event
func can_deliver(reward: Dictionary, events: Dictionary) -> bool:
	return _available.is_valid() and (reward.is_empty() or _grant.is_valid()) and (events.is_empty() or _event.is_valid()) and _available.call(reward.keys(),events.keys())==true
func grant(kind: String, amount: int) -> void:
	_grant.call(kind,amount)
func notify(event: String) -> void:
	_event.call(event)
