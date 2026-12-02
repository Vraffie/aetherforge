extends RefCounted
## Original collection catalog and limits, unchanged by owner extraction.
const Source=preload("res://content/ventures.gd")
const GROUPS: Array=Source.GROUPS
const SOURCES: Dictionary=Source.SOURCES
const ID: String="finds"
const SAVE_KEYS: Array[String]=["owned","equipped","tries","dry","found","counts","history","growth"]
const SAVE_PATHS: Array[String]=["ventures.owned","ventures.equipped","ventures.tries","ventures.dry","ventures.found","ventures.counts","ventures.history","ventures.growth"]
const SHARD_ID: String="shards"
const LIMIT: int = 9223372036854775807
const LEVEL_LIMIT: int = 1000000 # For items without a top level.
const LOG_SIZE: int = 30
const UPGRADE_SHARDS: int = 2 # Shards for each level an item already has.
static var _listeners: Dictionary={}

static func group_of(item: String) -> Dictionary:
	for group in GROUPS:
		for entry in group.items:
			if entry.id == item:
				return group.duplicate(true)
	return {}

static func item(id: String) -> Dictionary:
	for group in GROUPS:
		for entry in group.items:
			if entry.id == id:
				return entry.duplicate(true)
	return {}

static func _group(id: String) -> Dictionary:
	for group in GROUPS:
		if group.id == id:
			return group.duplicate(true)
	return {"items": []}

static func _top(entry: Dictionary) -> int:
	return entry.max if entry.max > 0 else LEVEL_LIMIT

static func _listening(name: String) -> Array:
	if not _listeners.has(name):
		_listeners[name] = GROUPS.filter(func(group: Dictionary) -> bool: return group.sources.has(name) or (group.has("grows") and group.grows.event == name))
	return _listeners[name].duplicate(true)

static func empty_section() -> Dictionary:
	return {"owned":{},"equipped":[],"tries":{},"dry":{},"found":{},"counts":{},"history":[],"growth":{}}
