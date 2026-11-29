extends RefCounted
const Stream = preload("res://core/rng.gd")
const DOMAINS = ["mining","combat","discovery","rewards"]
var streams: Dictionary = {}

func initialize(seed_value: int) -> bool:
	var source = Stream.new()
	if not source.restore(seed_value):
		return false
	var candidate: Dictionary = {}
	for domain in DOMAINS:
		var stream = Stream.new()
		stream.restore(source.next_int())
		candidate[domain] = stream
	streams = candidate
	return true

func snapshot() -> Dictionary:
	var result: Dictionary = {}
	for domain in streams:
		result[domain] = streams[domain].state
	return result

func restore(data: Dictionary) -> bool:
	if data.size() != DOMAINS.size():
		return false
	var candidate: Dictionary = {}
	for domain in DOMAINS:
		var value = data.get(domain)
		if typeof(value) != TYPE_INT:
			return false
		var stream = Stream.new()
		if not stream.restore(value):
			return false
		candidate[domain] = stream
	streams = candidate
	return true
