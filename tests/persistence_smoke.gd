extends SceneTree
const ProgressionBalance = preload("res://content/balance/progression.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Session = preload("res://domains/excavation_session.gd")
var failures: Array[String] = []

func check(passed: bool, what: String) -> void:
	if not passed:
		failures.append(what)

# A floor that is waiting to refill carries on from the same tick.
func _countdown() -> void:
	var codec = Save.new()
	var s = Session.new()
	preload("res://tests/component_fixture.gd").mining_edit(s.mining,"nodes","fill",[0])
	s.advance(7)
	var loaded: Dictionary = codec.decode(codec.encode(s,100))
	check(not loaded.is_empty() and loaded.session.mining.respawn_ticks() == 7, "countdown saved")
	if not loaded.is_empty():
		s.advance(s.respawn_delay() - 7)
		loaded.session.advance(loaded.session.respawn_delay() - 7)
		check(codec.encode(loaded.session,100) == codec.encode(s,100) and not s.mining.cleared(), "reload refills on the same tick")
	# Quiet Strata can shorten the wait below what has already passed.
	s = Session.new()
	preload("res://tests/component_fixture.gd").chests(s, "rocks", s.chests.coffer_total(3))
	for i in range(3):
		s.open_coffer()
	preload("res://tests/component_fixture.gd").mining_edit(s.mining,"nodes","fill",[0])
	s.advance(15)
	check(s.buy_skill("spark") and s.buy_skill("quiet") and not codec.decode(codec.encode(s,100)).is_empty(), "shorter wait still saves")
	var data: Dictionary = JSON.parse_string(codec.encode(Session.new(),100))
	for bad in [-1, 1.5, "3"]:
		data.respawn_ticks = bad
		check(codec.decode(JSON.stringify(data)).is_empty(), "rejects countdown %s" % str(bad))
	data.erase("respawn_ticks")
	loaded = codec.decode(JSON.stringify(data))
	check(not loaded.is_empty() and loaded.session.mining.respawn_ticks() == 0, "save without a countdown loads")

const FOLDER = "user://slot_test"
const SLOT = FOLDER + "/now.json"
const OLDER: Array[String] = [FOLDER + "/old.json"]

func _put(path: String, text: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _clear() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for name in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + "/" + name)

func _marked(marks: int) -> String:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":marks})
	return Save.new().encode(s,100)

# An unreadable file in the slot is kept, reported and never written over.
func _slots() -> void:
	var codec = Save.new()
	var newer := _marked(1).replace('"version":7','"version":99')
	check(newer != _marked(1), "made a save from a newer version")

	_clear()
	var opened: Dictionary = codec.open_slots(SLOT,OLDER,500)
	check(opened.loaded.is_empty() and opened.can_save and opened.notice == "", "nothing saved yet")
	_put(OLDER[0],_marked(3))
	opened = codec.open_slots(SLOT,OLDER,500)
	check(opened.loaded.session.bastion.marks() == 3 and opened.notice == "", "older save carries on quietly")

	_put(SLOT,newer)
	opened = codec.open_slots(SLOT,OLDER,500)
	check(opened.can_save and opened.notice.contains("older save"), "says an older save was loaded")
	check(opened.loaded.session.bastion.marks() == 3, "older save loaded")
	check(not FileAccess.file_exists(SLOT) and FileAccess.get_file_as_string(SLOT + ".rejected.500") == newer, "rejected file set aside")
	check(codec.save_slot(SLOT,opened.loaded.session,600) and codec.save_slot(SLOT,opened.loaded.session,700), "slot can be written again")
	check(FileAccess.get_file_as_string(SLOT + ".rejected.500") == newer and FileAccess.get_file_as_string(OLDER[0]) == _marked(3), "saving touches neither")

	_put(SLOT,"broken")
	_put(SLOT + ".bak",_marked(8))
	opened = codec.open_slots(SLOT,OLDER,500)
	check(opened.loaded.session.bastion.marks() == 8 and opened.notice.contains("backup"), "backup loaded and reported")
	check(FileAccess.get_file_as_string(SLOT + ".rejected.500") == newer and FileAccess.get_file_as_string(SLOT + ".rejected.500.1") == "broken", "an earlier set-aside file is not replaced")

	_clear()
	_put(SLOT,"broken one")
	_put(SLOT + ".bak","broken two")
	opened = codec.open_slots(SLOT,OLDER,900)
	check(opened.loaded.is_empty() and opened.can_save and opened.notice.contains("new game"), "both unreadable")
	check(FileAccess.get_file_as_string(SLOT + ".rejected.900") == "broken one" and FileAccess.get_file_as_string(SLOT + ".bak.rejected.900") == "broken two", "both kept")

	_clear()
	_put(SLOT,_marked(5))
	_put(SLOT + ".bak","broken")
	opened = codec.open_slots(SLOT,OLDER,900)
	check(opened.loaded.session.bastion.marks() == 5 and opened.notice != "" and FileAccess.file_exists(SLOT + ".bak.rejected.900"), "a bad backup is also kept")
	_clear()

func _rollback() -> void:
	_clear()
	var codec = Save.new()
	var s = Session.new()
	s.automata.buy_automaton()
	check(codec.save_slot(SLOT, s, 7200), "saved at the later time")
	var loaded: Dictionary = codec.open_slots(SLOT, OLDER, 3600).loaded
	s = loaded.session
	check(codec.catch_up(s, loaded.saved_at, 3600) == 0, "rollback earns nothing")
	check(codec.save_slot(SLOT, s, 3600), "save after rollback succeeds")
	codec = Save.new()
	loaded = codec.open_slots(SLOT, OLDER, 7200).loaded
	s = loaded.session
	check(loaded.saved_at == 7200 and codec.catch_up(s, loaded.saved_at, 7200) == 0, "rolled-back hour stays consumed across restart")
	check(s.chests.count("rocks") == 0 and codec.catch_up(s, loaded.saved_at, 7260) == 60 * ProgressionBalance.offline_percent / 100 and s.chests.count("rocks") > 0, "only new time produces ore")
	check(codec.catch_up(s, loaded.saved_at, 7260) == 0, "duplicate resume earns nothing")
	_clear()

func _initialize() -> void:
	var codec = Save.new()
	var s = Session.new()
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],10)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"automation_unlocked":true})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"auto_enabled":true})
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":17})
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"power":3})
	s.refine_all()
	var raw: String = codec.encode(s,100)
	var decoded: Dictionary = codec.decode(raw)
	var ok: bool = not decoded.is_empty() and codec.decode("{}").is_empty()
	if not decoded.is_empty():
		var restored = decoded.session
		ok = ok and codec.encode(restored,100) == raw
		ok = ok and codec.catch_up(restored,100,106) == 6 * ProgressionBalance.offline_percent / 100 and restored.refinery.stock()[0] == 2
		ok = ok and codec.catch_up(restored,106,102) == 0
	_countdown()
	_slots()
	_rollback()
	for failure in failures:
		push_error(failure)
	ok = ok and failures.is_empty()
	print(JSON.stringify({"suite":"persistence","passed":ok}))
	quit(0 if ok else 1)
