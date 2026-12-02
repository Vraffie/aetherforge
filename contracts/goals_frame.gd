extends RefCounted
## Primitive clock/progress facts; no components or Session object cross here.
static func clock(ticks: int, floor_number: int, summary: Dictionary) -> Dictionary:
	return {"ticks":ticks,"floor":floor_number,"last_run":summary.duplicate(true)}
static func count(facts: Dictionary, key: String) -> int:
	var value: Variant=facts.get(key,0)
	return value if value is int else 0
static func metric(facts: Dictionary, id: String) -> int:
	var metrics: Variant=facts.get("metrics",{})
	var value: Variant=metrics.get(id,0) if metrics is Dictionary else 0
	return value if value is int else 0
static func summary(facts: Dictionary) -> Dictionary:
	var value: Variant=facts.get("last_run",{})
	return value.duplicate(true) if value is Dictionary else {}
