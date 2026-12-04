extends SceneTree
# The save file around the game state, and the simulation clock it carries.
const PlayerLevel = preload("res://domains/player_level.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Session = preload("res://domains/excavation_session.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Envelope = preload("res://persistence/save_envelope.gd")
const Main = preload("res://ui/main.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")
const ProgressionBalance = preload("res://content/balance/progression.gd")
const FOLDER = "user://save_file_test"
const SLOT = FOLDER + "/now.json"
const OLDER: Array[String] = [FOLDER + "/old.json"]

var failures: Array[String] = []

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func _initialize() -> void:
	_clock()
	_stepped()
	_lab_while_closed()
	_envelope()
	_older_files()
	_largest()
	_backups()
	_recovery()
	_failed_copy()
	_newer_build()
	_screen_files()
	_clear()
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "save_file", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func _clock() -> void:
	var codec = Save.new()
	var s = Session.new()
	check(s.clock.total() == 0 and s.clock.away() == 0, "a new game starts at zero")
	check(s.advance(300) and s.clock.total() == 300 and s.clock.away() == 0, "ticks are counted")
	check(not s.advance(-1) and not s.advance(1201) and s.clock.total() == 300, "refused ticks are not counted")
	# Time away plays at twenty ticks a second like play, but only
	# offline_percent of it: at 75, 600 seconds play as 450.
	var p: int = ProgressionBalance.offline_percent
	check(codec.catch_up(s, 1000, 1600) == 600 * p / 100 and s.clock.total() == 300 + 12000 * p / 100 and s.clock.away() == 12000 * p / 100, "time away is counted apart")
	check(codec.catch_up(s, 1600, 1000) == 0 and s.clock.total() == 300 + 12000 * p / 100, "a clock set back adds nothing")
	check(codec.catch_up(s, 0, 100000) == ProgressionBalance.offline_seconds * p / 100 and s.clock.away() == 12000 * p / 100 + ProgressionBalance.offline_seconds * 20 * p / 100, "time away is capped")
	var before: int = s.clock.total()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":PrestigeBalance.gate_level})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level))
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	check(Reforge.apply(s, Reforge.preview(s).revision) and s.clock.total() == before, "Reforge keeps the clock")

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

# Cutting the catch-up into steps changes nothing about its result.
# A study queued before the app was killed keeps running through the time away.
func _lab_while_closed() -> void:
	var start = Session.new()
	preload("res://tests/component_fixture.gd").bastion(start.bastion, {"marks": 5000, "best": [25, 25, 25, 25, 25, 25, 25, 25, 25, 25]})
	check(preload("res://simulation/game.gd").new(start).act("tactics", {"op": "research", "id": "lab_hull"}).ok, "lab: queued")
	var codec = Save.new()
	var back = codec.decode(codec.encode(start, 1000)).session
	check(back.tactics.encode().lab.queue == ["lab_hull"], "lab: the queue survives a kill")
	codec.catch_up(back, 1000, 1300)
	check(back.tactics.research() == ["lab_hull"], "lab: finished while the app was closed")

func _stepped() -> void:
	var start = Session.new()
	preload("res://tests/component_fixture.gd").mining(start.mining,{"damage":20})
	preload("res://tests/component_fixture.gd").mining(start.mining,{"automation_unlocked":true})
	var raw: String = Save.new().encode(start, 0)
	var whole = Save.new().decode(raw).session
	var cut = Save.new().decode(raw).session
	var p: int = ProgressionBalance.offline_percent
	check(Save.new().catch_up(whole, 0, 2000) == 2000 * p / 100, "all at once")
	var codec = Save.new()
	var job: Dictionary = codec.start_catch_up(cut, 0, 2000)
	var steps := 0
	while not codec.step_catch_up(cut, job, 137):
		steps += 1
		check(cut.clock.away() == 0, "not counted until finished")
	# The coarse engine may run past a step, so there are fewer steps than
	# the ticks / 137, but still several.
	check(steps > 1 and job.left == 0, "it took several steps: %d" % steps)
	check(codec.step_catch_up(cut, job, 137) and cut.clock.away() == 40000 * p / 100, "a finished job adds nothing more")
	check(codec.encode(cut, 0) == codec.encode(whole, 0), "stepped and whole give the same state")

func _envelope() -> void:
	_clear()
	var codec = Save.new()
	var s = Session.new()
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":41})
	codec.catch_up(s, 100, 160)
	s.advance(1200)
	check(codec.save_slot(SLOT, s, 200) and codec.revision() == 1, "the first save is number one")
	var loaded: Dictionary = codec.read_valid(SLOT)
	check(loaded.revision == 1 and loaded.session.clock.total() == 1200 + 1200 * ProgressionBalance.offline_percent / 100 and loaded.session.clock.away() == 1200 * ProgressionBalance.offline_percent / 100 and loaded.session.bastion.marks() == 41, "the envelope reads back")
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
	check(next.revision() == 1 and next.save_slot(SLOT, opened.loaded.session, 300) and _fields(SLOT).revision == "2", "numbering carries on after a restart")

# Files from before the envelope are the bare game state.
func _older_files() -> void:
	_clear()
	var codec = Save.new()
	var s = Session.new()
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":9})
	var bare: String = codec.encode(s, 100)
	_put(OLDER[0], bare)
	var opened: Dictionary = codec.open_slots(SLOT, OLDER, 200)
	check(opened.notice == "" and opened.loaded.session.bastion.marks() == 9 and codec.revision() == 0 and opened.loaded.session.clock.total() == 0, "a bare save loads with a new clock")
	check(codec.save_slot(SLOT, opened.loaded.session, 200) and _fields(SLOT).has(Envelope.KEY), "it is saved in an envelope")
	check(FileAccess.get_file_as_string(OLDER[0]) == bare, "the older file is not rewritten")

# The largest numbers a save can hold must stay under the size limit.
func _largest() -> void:
	_clear()
	var codec = Save.new()
	var s = Session.new()
	var most := 9223372036854775807
	preload("res://tests/component_fixture.gd").mining_edit(s.mining,"ores","fill",[most])
	preload("res://tests/component_fixture.gd").forge_fill(s.refinery,most)
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":most})
	preload("res://tests/component_fixture.gd").automata(s.automata,{"cogs":most})
	for total in s.stats.TOTALS:
		preload("res://tests/component_fixture.gd").statistics(s, total, most)
	preload("res://tests/component_fixture.gd").statistics(s, "best_floor", 30)
	preload("res://tests/component_fixture.gd").statistics(s, "best_level", PlayerLevel.MAX_LEVEL)
	s.xp.restore(PlayerLevel.total_for(PlayerLevel.MAX_LEVEL))
	check(codec.save_slot(SLOT, s, most), "a very large game saves")
	check(FileAccess.get_file_as_string(SLOT).length() < 32768, "with plenty of room under the limit")

func _marks(path: String) -> int:
	var loaded: Dictionary = Save.new().read_valid(path)
	return -1 if loaded.is_empty() else loaded.session.bastion.marks()

func _held(codec) -> Array:
	return codec.slot_files(SLOT).map(_marks)

func _backups() -> void:
	_clear()
	var codec = Save.new()
	var s = Session.new()
	# Saves close together: only the previous one and one older snapshot move.
	for n in range(1, 7):
		preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":n})
		preload("res://tests/component_fixture.gd").clock(s.clock,{"sim_ticks":n * 100})
		check(codec.save_slot(SLOT, s, n), "quick save %d" % n)
	check(_held(codec) == [6, 5, 1, -1, -1, -1], "quick saves keep an older snapshot: %s" % str(_held(codec)))
	_clear()
	codec = Save.new()
	for n in range(1, 11):
		preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":n})
		preload("res://tests/component_fixture.gd").clock(s.clock,{"sim_ticks":n * Save.SNAPSHOT_TICKS})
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
	check(opened.can_save and opened.loaded.session.bastion.marks() == 7, "the newest readable backup is loaded")
	check(opened.notice.begins_with("Your latest save could not be read. An earlier backup was loaded."), "an earlier backup is reported: " + opened.notice)
	for i in range(3):
		check(FileAccess.get_file_as_string(files[i] + ".rejected.900") == "broken %d" % i, "broken file %d is kept" % i)
	check(codec.save_slot(SLOT, opened.loaded.session, 901) and _marks(SLOT) == 7 and _marks(files[3]) == 7, "saving again leaves the backups")
	_put(files[4], "broken again")
	opened = codec.open_slots(SLOT, OLDER, 902)
	check(opened.loaded.session.bastion.marks() == 7 and opened.notice.begins_with("A backup could not be read. The unreadable"), "a bad old backup is not the latest save: " + opened.notice)

class NoCopy extends "res://persistence/excavation_save.gd":
	func copy_file(from: String, to: String) -> bool:
		return false if to.contains(".bak2") else super(from, to)

func _failed_copy() -> void:
	_backups()
	var codec = NoCopy.new()
	var s = Session.new()
	for n in range(11, 15):
		preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":n})
		preload("res://tests/component_fixture.gd").clock(s.clock,{"sim_ticks":n * Save.SNAPSHOT_TICKS})
		check(codec.save_slot(SLOT, s, n), "saving carries on without snapshots %d" % n)
	check(_held(codec) == [14, 13, 8, 7, 6, 5], "a failed copy keeps the older backups: %s" % str(_held(codec)))

# Going back to an older build must not trade a newer save for stale progress.
func _newer_build() -> void:
	var s = Session.new()
	var codec = Save.new()
	var state: String = codec.encode(s, 100)
	_clear()
	check(codec.save_slot(SLOT, s, 100), "makes a current file")
	var current: String = FileAccess.get_file_as_string(SLOT)
	var fields: Dictionary = _fields(SLOT)
	fields.content = Envelope.CONTENT + 1
	fields.checksum = Envelope._checksum(fields.content, fields.revision, fields.sim_ticks, fields.offline_ticks, fields.state)
	var content := JSON.stringify(fields)
	var format := JSON.stringify({Envelope.KEY: Envelope.FORMAT + 1, "anything": "else"})
	# In the slot, and in a backup behind a file this build can read.
	for case in [[content, ""], [format, ""], [format + " ".repeat(70000), ""], [current, content]]:
		_clear()
		_put(SLOT, case[0])
		if case[1] != "":
			_put(SLOT + ".bak", case[1])
		_put(OLDER[0], state)
		var before := DirAccess.get_files_at(FOLDER)
		var opened: Dictionary = codec.open_slots(SLOT, OLDER, 200)
		check(not opened.can_save and opened.loaded.is_empty() and opened.notice.begins_with("This save is from a newer version"), "a newer save stops loading: " + opened.notice)
		check(DirAccess.get_files_at(FOLDER) == before and FileAccess.get_file_as_string(SLOT) == case[0], "a newer save is left alone")

# The names the screen uses. They are mapped into the test folder, so that no
# real save is touched.
func _screen_files() -> void:
	check(Main.SLOT == "user://excavation_save.json", "the screen writes the enveloped file")
	check(Main.LEGACY_SLOTS == ["user://excavation_v6.json", "user://excavation_v5.json", "user://excavation_v4.json", "user://excavation_v3.json", "user://excavation.json"], "the screen reads every earlier file, newest first")
	var older: Array[String] = []
	for path in Main.LEGACY_SLOTS:
		older.append(FOLDER + "/" + path.get_file())
	var codec = Save.new()
	var s = Session.new()
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":12})
	for suffix in ["", ".bak"]:
		_clear()
		_put(older[0] + suffix, codec.encode(s, 100))
		var opened: Dictionary = codec.open_slots(FOLDER + "/" + Main.SLOT.get_file(), older, 200)
		check(opened.can_save and not opened.loaded.is_empty() and opened.loaded.session.bastion.marks() == 12, "a version 6 save%s carries over" % suffix)
