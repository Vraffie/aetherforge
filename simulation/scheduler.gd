extends RefCounted
var now: int = 0
var sequence: int = 0
var pending: Array[Dictionary] = []

func schedule(at: int, priority: int, kind: String) -> bool:
	if at < now or kind.is_empty() or sequence == 9223372036854775807:
		return false
	pending.append({"at":at,"priority":priority,"sequence":sequence,"kind":kind})
	sequence += 1
	return true

func drain_until(target: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if target < now:
		return result
	pending.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		if a.at != b.at:
			return a.at < b.at
		if a.priority != b.priority:
			return a.priority < b.priority
		return a.sequence < b.sequence)
	while not pending.is_empty() and pending[0].at <= target:
		result.append(pending.pop_front())
	now = target
	return result
