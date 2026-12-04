extends SceneTree
# Large numbers (docs/BIG_NUMBERS.md): the text form, the rounding, keeping a
# version 6 save before the first write over it, and the notation choice.
const Large = preload("res://core/large.gd")
const Grid = preload("res://domains/mining/grid.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Preferences = preload("res://persistence/preferences.gd")
const Design = preload("res://ui/design.gd")
const SLOT: String = "user://large_numbers_save.json"
var failures: Array[String] = []

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func _init() -> void:
	_text()
	_rounding()
	_extremes()
	_old_saves()
	_notation()
	for failure in failures.slice(0, 10):
		print(failure)
	print(JSON.stringify({"suite": "large_numbers", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func _text() -> void:
	var values: Array[float] = [0.0, 1.0, 123456789.0, Large.EXACT - 1.0, Large.EXACT, Large.EXACT + 2.0, Large.EXACT * 3.0, 1e300]
	# Rock health far below anything playable yet. At 25% a floor, floor 3,200 and
	# beyond is past the largest float, so stop at 2,000.
	for floor_number in [31, 250, 500, 1000, 2000]:
		values.append(Grid.health_for(floor_number))
	for value in values:
		var text: String = Large.to_text(value)
		check(Large.from_text(text) == value, "reads back %s" % text)
	check(Large.to_text(Large.EXACT - 1.0) == "9007199254740991", "plain digits below 2^53")
	check(Large.to_text(Large.EXACT) == "4503599627370496p1", "mantissa and power from 2^53")
	for bad in ["", "-1", "1.5", "01", " 1", "1e5", "p3", "1p", "123p1", "4503599627370496p0", "4503599627370496p972", "4503599627370496p1p1", "9007199254740992", "99999999999999999999", "9007199254740992p1", 5, 5.0, null, []]:
		check(Large.from_text(bad) == -1.0, "refuses %s" % str(bad))

# Past anything playable, values stop at Large.MOST: no infinity, no "not a
# number", and no call that never returns.
func _extremes() -> void:
	for value in [INF, NAN, 1.7e308, Large.MOST]:
		var kept: float = Large.bounded(value)
		check(is_finite(kept) and Large.from_text(Large.to_text(value)) == kept, "saves %s as a number that reads back" % str(value))
		check(is_finite(Large.below(value)), "has a number under %s" % str(value))
	check(Large.below(INF) < Large.MOST, "under the cap is under it")
	check(Large.up(Large.MOST, 100000000) == Large.MOST and Large.down(Large.MOST, 100000000) == Large.MOST, "the largest multiplier stops at the cap")
	check(Large.up(NAN, 100) == 0.0 and Large.bounded(-INF) == 0.0, "nothing below zero")
	for floor_number in [3160, 5000, 100000]:
		check(Grid.health_for(floor_number) == Large.MOST, "rock health stops at floor %d" % floor_number)
	check(Design.amount(Large.MOST) == "1.00e300", "the cap can be shown: " + Design.amount(Large.MOST))
	for rank in [1, 6, 5000]:
		var health: float = Guardians.health_at(3, rank)
		check(is_finite(health) and health > 0.0 and health <= Large.MOST, "guardian health at rank %d" % rank)

# Below 2^53 the decimal rounding gives what the whole-number arithmetic gave.
func _rounding() -> void:
	var same := true
	for value in range(0, 20000):
		for top in [1, 50, 101, 115, 130, 200, 340]:
			same = same and Large.up(value, top) == (value * top + 99) / 100 and Large.down(value, top) == value * top / 100
	check(same, "matches whole-number rounding")

func _old_saves() -> void:
	for path in Save.new().slot_files(SLOT) + [SLOT + ".v6-backup", SLOT + ".v6-backup.2", SLOT + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	var codec := Save.new()
	var s := Session.new()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":6})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"floor_number":6})
	s.mining.respawn()
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":1})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"dealt":7.0})
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"nodes",[0],s.mining.nodes()[0] - (3))
	var data: Dictionary = JSON.parse_string(codec.encode(s, 100))
	data.version = 6
	data.nodes = data.nodes.map(func(text): return int(text))
	var sixth: String = JSON.stringify(data)
	var loaded: Dictionary = codec.decode(sixth)
	check(not loaded.is_empty(), "version 6 loads")
	if loaded.is_empty():
		return
	check(loaded.version == 6 and loaded.session.mining.nodes() == s.mining.nodes() and loaded.session.guardians.dealt() == 7.0, "rock and guardian damage carry over")
	var file := FileAccess.open(SLOT, FileAccess.WRITE)
	file.store_string(sixth)
	file.close()
	var kept: String = SLOT + ".v6-backup"
	check(codec.save_slot(SLOT, loaded.session, 100), "writes over a version 6 save")
	check(FileAccess.get_file_as_string(kept) == sixth, "the version 6 save is kept first, unchanged")
	check(codec.read_valid(SLOT).get("version") == Save.VERSION, "the slot now holds the new version")
	check(codec.save_slot(SLOT, loaded.session, 200) and not FileAccess.file_exists(kept + ".2") and FileAccess.get_file_as_string(kept) == sixth, "kept once, and never rewritten")

func _notation() -> void:
	var held: String = Design.notation
	Design.notation = "standard"
	check(Design.amount(950.0) == "950" and Design.amount(1500.0) == "1.5k" and Design.amount(2.5e9) == "2.5b", "short forms")
	check(Design.full(999999.0) == "999999" and Design.full(1.5e6) == "1.5m", "every digit up to a million")
	check(Design.amount(1.23e24) == "1.23e24", "standard turns scientific past the suffixes: " + Design.amount(1.23e24))
	Design.notation = "scientific"
	check(Design.amount(1500.0) == "1.50e3" and Design.amount(1e21) == "1.00e21", "scientific")
	Design.notation = "engineering"
	var shown: Array = [Design.amount(1.23e24), Design.amount(1.23e25), Design.amount(1.23e26)]
	check(shown == ["1.23e24", "12.3e24", "123e24"], "engineering steps by three: %s" % str(shown))
	check(Design.NOTATIONS.has(Preferences.DEFAULTS.notation), "the default is a known notation")
	Design.notation = held
