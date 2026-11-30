extends SceneTree
# The save file around the game state, and the simulation clock it carries.
const Save = preload("res://persistence/excavation_save.gd")
const Session = preload("res://domains/excavation_session.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Envelope = preload("res://persistence/save_envelope.gd")
const FOLDER = "user://save_file_test"
const SLOT = FOLDER + "/now.json"
const OLDER: Array[String] = [FOLDER + "/old.json"]

var failures: Array[String] = []

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func _initialize() -> void:
	_clock()
	_envelope()
	_older_files()
	_largest()
	_backups()
	_recovery()
	_clear()
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "save_file", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func _clock() -> void:
	var codec = Save.new()
	var s = Session.new()
	check(s.sim_ticks == 0 and s.offline_ticks == 0, "a new game starts at zero")
	check(s.advance(300) and s.sim_ticks == 300 and s.offline_ticks == 0, "ticks are counted")
	check(not s.advance(-1) and not s.advance(1201) and s.sim_ticks == 300, "refused ticks are not counted")
	# Time away runs at ten ticks a second, half the rate while playing.
	check(codec.catch_up(s, 1000, 1600) == 600 and s.sim_ticks == 6300 and s.offline_ticks == 6000, "time away is counted apart")
	check(codec.catch_up(s, 1600, 1000) == 0 and s.sim_ticks == 6300, "a clock set back adds nothing")
	check(codec.catch_up(s, 0, 100000) == Save.MAX_OFFLINE_SECONDS and s.offline_ticks == 6000 + Save.MAX_OFFLINE_SECONDS * 10, "time away is capped")
	var before: int = s.sim_ticks
	s.mining.deepest = Reforge.GATE_FLOOR
	s.bastion.best[0] = 1
	check(Reforge.apply(s, Reforge.preview(s).revision) and s.sim_ticks == before, "Reforge keeps the clock")

func _clear() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for name in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + "/" + name)

func _put(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _fields(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))

func _envelope() -> void:
	_clear()
	var codec = Save.new()
	var s = Session.new()
	s.bastion.marks = 41
	codec.catch_up(s, 100, 160)
	s.advance(1200)
	check(codec.save_slot(SLOT, s, 200) and codec.revision == 1, "the first save is number one")
	var loaded: Dictionary = codec.read_valid(SLOT)
	check(loaded.revision == 1 and loaded.session.sim_ticks == 1800 and loaded.session.offline_ticks == 600 and loaded.session.bastion.marks == 41, "the envelope reads back")
	check(codec.encode(loaded.session, 200) == codec.encode(s, 200), "the state is unchanged")
	var good := _fields(SLOT)
	var changes := {
		"state": good.state.replace('"marks":"41"', '"marks":"42"'),
		"revision": "2", "sim_ticks": "1801", "offline_ticks": "599", "checksum": "0".repeat(64),
		"content": Envelope.CONTENT + 1, Envelope.KEY: Envelope.FORMAT + 1,
	}
	check(changes.state != good.state, "the damaged state differs")
	for field in changes:
		var bad: Dictionary = good.duplicate()
		bad[field] = changes[field]
		check(codec.decode_file(JSON.stringify(bad)).is_empty(), "rejects a changed %s" % field)
	for field in good:
		var bad: Dictionary = good.duplicate()
		bad.erase(field)
		check(codec.decode_file(JSON.stringify(bad)).is_empty(), "rejects a missing %s" % field)
	for counts in [[-1, 0, 0], [1, 5, 6], [1, -5, -6]]:
		check(codec.decode_file(Envelope.pack(good.state, counts[0], counts[1], counts[2])).is_empty(), "rejects impossible counters %s" % str(counts))
	check(codec.decode_file(Envelope.pack("{}", 1, 0, 0)).is_empty(), "a sealed bad state is still bad")
	for raw in ["", "[]", "null", FileAccess.get_file_as_string(SLOT).left(80)]:
		check(codec.decode_file(raw).is_empty(), "rejects %s" % raw.left(20))
	var next = Save.new()
	var opened: Dictionary = next.open_slots(SLOT, OLDER, 300)
	check(next.revision == 1 and next.save_slot(SLOT, opened.loaded.session, 300) and _fields(SLOT).revision == "2", "numbering carries on after a restart")

# Files from before the envelope are the bare game state.
func _older_files() -> void:
	_clear()
	var codec = Save.new()
	var s = Session.new()
	s.bastion.marks = 9
	var bare: String = codec.encode(s, 100)
	_put(OLDER[0], bare)
	var opened: Dictionary = codec.open_slots(SLOT, OLDER, 200)
	check(opened.notice == "" and opened.loaded.session.bastion.marks == 9 and codec.revision == 0 and opened.loaded.session.sim_ticks == 0, "a bare save loads with a new clock")
	check(codec.save_slot(SLOT, opened.loaded.session, 200) and _fields(SLOT).has(Envelope.KEY), "it is saved in an envelope")
	check(FileAccess.get_file_as_string(OLDER[0]) == bare, "the older file is not rewritten")

# The largest numbers a save can hold must stay under the size limit.
func _largest() -> void:
	_clear()
	var codec = Save.new()
	var s = Session.new()
	var most := 9223372036854775807
	s.mining.ores.fill(most)
	s.refinery.stock.fill(most)
	s.bastion.marks = most
	s.automata.cogs = most
	check(codec.save_slot(SLOT, s, most), "a very large game saves")
	check(FileAccess.get_file_as_string(SLOT).length() < 32768, "with plenty of room under the limit")

func _marks(path: String) -> int:
	var loaded: Dictionary = Save.new().read_valid(path)
	return -1 if loaded.is_empty() else loaded.session.bastion.marks

func _held(codec) -> Array:
	return codec.slot_files(SLOT).map(_marks)

func _backups() -> void:
	_clear()
	var codec = Save.new()
	var s = Session.new()
	# Saves close together: only the previous one and one older snapshot move.
	for n in range(1, 7):
		s.bastion.marks = n
		s.sim_ticks = n * 100
		check(codec.save_slot(SLOT, s, n), "quick save %d" % n)
	check(_held(codec) == [6, 5, 1, -1, -1, -1], "quick saves keep an older snapshot: %s" % str(_held(codec)))
	_clear()
	codec = Save.new()
	for n in range(1, 11):
		s.bastion.marks = n
		s.sim_ticks = n * Save.SNAPSHOT_TICKS
		check(codec.save_slot(SLOT, s, n), "spaced save %d" % n)
	check(_held(codec) == [10, 9, 8, 7, 6, 5], "five backups, oldest dropped: %s" % str(_held(codec)))
	check(DirAccess.get_files_at(FOLDER).size() == Save.BACKUPS + 1, "no other files are left")

func _recovery() -> void:
	var codec = Save.new()
	var files: Array[String] = codec.slot_files(SLOT)
	# Continues from the six files _backups() left.
	for i in range(3):
		_put(files[i], "broken %d" % i)
	var opened: Dictionary = codec.open_slots(SLOT, OLDER, 900)
	check(opened.can_save and opened.loaded.session.bastion.marks == 7, "the newest readable backup is loaded")
	check(opened.notice.begins_with("Your latest save could not be read. An earlier backup was loaded."), "an earlier backup is reported: " + opened.notice)
	for i in range(3):
		check(FileAccess.get_file_as_string(files[i] + ".rejected.900") == "broken %d" % i, "broken file %d is kept" % i)
	check(codec.save_slot(SLOT, opened.loaded.session, 901) and _marks(SLOT) == 7 and _marks(files[3]) == 7, "saving again leaves the backups")
	_put(files[4], "broken again")
	opened = codec.open_slots(SLOT, OLDER, 902)
	check(opened.loaded.session.bastion.marks == 7 and opened.notice.begins_with("A backup could not be read. The unreadable"), "a bad old backup is not the latest save: " + opened.notice)
