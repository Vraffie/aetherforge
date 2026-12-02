extends RefCounted
## Detached primitive facts required by Statistics. No Session or owner objects.
static func make(ticks: int, away: int, rocks: int) -> Dictionary:
	return {"ticks": ticks, "away": away, "rocks": rocks}
static func value(frame: Dictionary, key: String) -> int:
	var found: Variant = frame.get(key, 0)
	return found if found is int else 0

static func valid(frame: Dictionary) -> bool:
	for key in ["ticks","away","rocks"]:
		if not frame.has(key) or not frame[key] is int or frame[key]<0: return false
	return true
