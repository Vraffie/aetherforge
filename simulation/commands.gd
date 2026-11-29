extends RefCounted
const State = preload("res://simulation/state.gd")
var state = State.new()
var events: Array[Dictionary] = []

func advance(count: int) -> bool:
	if not state.advance_ticks(count):
		return false
	events.append({"sequence":events.size(), "kind":"advance", "count":count, "tick":state.tick})
	return true

func replay(records: Array[Dictionary]) -> bool:
	var candidate = State.new()
	for i in range(records.size()):
		var record := records[i]
		if record.get("sequence") != i or record.get("kind") != "advance":
			return false
		if typeof(record.get("count")) != TYPE_INT:
			return false
		if not candidate.advance_ticks(record["count"]) or candidate.tick != record.get("tick"):
			return false
	state = candidate
	events.assign(records.duplicate(true))
	return true
