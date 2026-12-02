extends RefCounted
# The wrapper around a save file: the file format, the content it was made with, a
# save counter, the simulation clock, the game state as text and a checksum over
# all of it. The checksum finds damaged files. It does not stop anyone from
# editing one.
const KEY: String = "aetherforge_save" # Present only in wrapped files.
const FORMAT: int = 1
# World 1. Raise it when older builds could not load the content, or would drop
# part of it when they save. 2 added the player level and its Upgrades; 3 geodes;
# 4 research.
# 5 the market, 6 guardians,
# 7 Lode and blast kegs, 8 the Bench, 9 saved Bastion runs,
# 10 veins, 11 Bastion workshop caps that rise with tiers, 12 the guardian ladder,
# 13 save version 7: rock health as text. Older builds then leave the file alone.
# 15 saves crew destinations, travel and independent target RNG.
const CONTENT: int = 15

static func pack(state: String, revision: int, sim_ticks: int, offline_ticks: int) -> String:
	var fields := {KEY: FORMAT, "content": CONTENT, "revision": str(revision), "sim_ticks": str(sim_ticks), "offline_ticks": str(offline_ticks), "state": state}
	fields["checksum"] = _checksum(CONTENT, fields.revision, fields.sim_ticks, fields.offline_ticks, state)
	return JSON.stringify(fields)

# True for a file that a newer build wrote. It is not damaged, so it must be left
# alone. A newer format may seal files differently, so its checksum is not checked.
static func is_newer(file: Dictionary) -> bool:
	if _above(file.get(KEY), FORMAT):
		return true
	if not _whole(file.get(KEY), FORMAT, FORMAT) or not _above(file.get("content"), CONTENT):
		return false
	for name in ["revision", "sim_ticks", "offline_ticks", "state", "checksum"]:
		if not file.get(name) is String:
			return false
	return file.checksum == _checksum(int(file.content), file.revision, file.sim_ticks, file.offline_ticks, file.state)

# Takes a parsed file. Returns {state, revision, sim_ticks, offline_ticks}, or
# nothing when the file cannot be used by this build.
static func unpack(file: Dictionary) -> Dictionary:
	if not _whole(file.get(KEY), FORMAT, FORMAT) or not _whole(file.get("content"), 1, CONTENT):
		return {}
	for name in ["revision", "sim_ticks", "offline_ticks"]:
		if not _count(file.get(name)):
			return {}
	var state: Variant = file.get("state")
	var checksum: Variant = file.get("checksum")
	if not state is String or not checksum is String:
		return {}
	if checksum != _checksum(int(file.content), file.revision, file.sim_ticks, file.offline_ticks, state):
		return {}
	var sim: int = file.sim_ticks.to_int()
	var offline: int = file.offline_ticks.to_int()
	if offline > sim:
		return {}
	return {"state": state, "revision": file.revision.to_int(), "sim_ticks": sim, "offline_ticks": offline}

static func _checksum(content: int, revision: String, sim_ticks: String, offline_ticks: String, state: String) -> String:
	return "\n".join([str(FORMAT), str(content), revision, sim_ticks, offline_ticks, state]).sha256_text()

# JSON numbers load as floats.
static func _whole(value: Variant, low: int, high: int) -> bool:
	return (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) and value >= low and value <= high and value == floor(value)

static func _above(value: Variant, limit: int) -> bool:
	return (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) and value > limit and value == floor(value)

# Large numbers are kept as text so none of their digits are lost.
static func _count(value: Variant) -> bool:
	return value is String and value.is_valid_int() and value.to_int() >= 0 and str(value.to_int()) == value
