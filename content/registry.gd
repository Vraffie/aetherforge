extends RefCounted
var entries: Dictionary = {}

func load_entries(rows: Array) -> bool:
	var candidate: Dictionary = {}
	for row in rows:
		if not row is Dictionary:
			return false
		var id = row.get("id")
		if not id is String or id.is_empty() or candidate.has(id):
			return false
		var deps = row.get("requires", [])
		if not deps is Array:
			return false
		for dep in deps:
			if not dep is String:
				return false
		candidate[id] = row.duplicate(true)
	var resolved: Dictionary = {}
	while resolved.size() < candidate.size():
		var progress := false
		for id in candidate:
			if resolved.has(id):
				continue
			var ready := true
			for dep in candidate[id].get("requires", []):
				if not candidate.has(dep):
					return false
				if not resolved.has(dep):
					ready = false
			if ready:
				resolved[id] = true
				progress = true
		if not progress:
			return false
	entries = candidate
	return true
