extends SceneTree
# A retune of what opens a screen never closes one a save already opened.
const Session=preload("res://domains/excavation_session.gd")
const Save=preload("res://persistence/excavation_save.gd")
const Unlocks=preload("res://domains/unlocks.gd")
const Ladder=preload("res://domains/mining/ladder.gd")
const UnlockContent=preload("res://content/unlocks.gd")
const UnlocksBalance=preload("res://content/balance/unlocks.gd")
const Fixture=preload("res://tests/component_fixture.gd")

var failures := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func reached(floor_number: int, beaten: int):
	var s = Session.new()
	Fixture.mining(s.mining, {"deepest": floor_number})
	Fixture.guardians(s.guardians, {"beaten": beaten})
	s.apply_bonuses()
	return s

func reload(raw: String):
	var loaded: Dictionary = Save.new().decode(raw)
	check(not loaded.is_empty(), "the save loads")
	return loaded.session

func _init() -> void:
	var codec = Save.new()
	var floors: Dictionary = UnlocksBalance.screen_floors
	var mastery: int = UnlocksBalance.mastery_guardians
	check(UnlockContent.now_open(30, 10, 10) == UnlockContent.first_open(30, 10, 10), "the numbers have not moved yet")

	var before: String = codec.encode(reached(12, 3), 100)
	check(not JSON.parse_string(before).has("opened"), "nothing extra is saved while the numbers stand")

	var raised: Dictionary = floors.duplicate()
	raised["arcanum"] = 20
	UnlocksBalance.screen_floors = raised
	UnlocksBalance.mastery_guardians = 8
	# A save from before the change keeps what it had.
	var old = reload(before)
	check(Unlocks.open(old, "arcanum") and Unlocks.open(old, "mastery"), "an old save keeps Arcanum and Mastery")
	var again: String = codec.encode(old, 100)
	check(not JSON.parse_string(again).has("opened"), "still what the first numbers give")
	check(Unlocks.open(reload(again), "arcanum"), "kept after a second load")

	# A new game follows the new number, also after a reload.
	var fresh = reached(12, 3)
	check(not Unlocks.open(fresh, "arcanum") and not Unlocks.open(fresh, "mastery"), "a new game waits")
	var raw: String = codec.encode(fresh, 100)
	check(JSON.parse_string(raw).has("opened"), "the difference is saved")
	var kept = reload(raw)
	check(not Unlocks.open(kept, "arcanum") and not Unlocks.open(kept, "mastery") and Unlocks.open(kept, "exploration"), "and stays so after a reload")
	Fixture.mining(kept.mining, {"deepest": 20})
	check(Unlocks.open(kept, "arcanum"), "it opens at 20")

	# What a save lists stays open even when the numbers are raised again.
	var listed: String = codec.encode(kept, 100)
	raised["arcanum"] = 25
	check(Unlocks.open(reload(listed), "arcanum"), "opened under 20 stays under 25")
	UnlocksBalance.screen_floors = floors
	UnlocksBalance.mastery_guardians = mastery

	# A ladder id in the list holds whatever the rung is, and bad entries are dropped.
	var data: Dictionary = JSON.parse_string(before)
	data["opened"] = ["research.atlas", "tactics", "nothing", 4, "tactics"]
	var odd = reload(JSON.stringify(data))
	check(odd.navigation.opened() == (["research.atlas", "tactics"] as Array[String]), "known ids once: %s" % [odd.navigation.opened()])
	check(Ladder.has(odd, "research.atlas") and Unlocks.open(odd, "tactics"), "they are open")
	data["opened"] = "wrong"
	check(Unlocks.open(reload(JSON.stringify(data)), "arcanum"), "an unreadable list falls back to the first numbers")

	# The frozen ladder is the one the game has now.
	for id in UnlockContent.FIRST_RUNGS:
		check(Ladder.rung_of(id) == UnlockContent.FIRST_RUNGS[id], "rung of " + id)

	# A screen nobody listed is closed, and every closed one says what opens it.
	var start = reached(1, 0)
	check(not Unlocks.open(start, "nothing"), "an unknown id stays closed")
	check(not Unlocks.open(start, "effigies") and Unlocks.goal(start, "effigies").contains("floor 30"), "Effigies waits for the last guardian: " + Unlocks.goal(start, "effigies"))
	check(Unlocks.open(reached(30, 10), "effigies"), "and opens with it")
	for id in preload("res://content/screens.gd").IDS:
		check(Unlocks.open(start, id) or Unlocks.goal(start, id) != "", id + " says what opens it")

	print(JSON.stringify({"suite": "opened_screens", "passed": failures == 0}))
	quit(1 if failures > 0 else 0)
