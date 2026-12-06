extends SceneTree
# Regions: Works latch, Seals open the next region, Reforge counts, saves and old saves.
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Regions = preload("res://components/regions/component.gd")
const Gates = preload("res://content/region_gates.gd")
const World = preload("res://simulation/world.gd")
const Guardians = preload("res://components/guardians/component.gd")
const Mine = preload("res://content/mine.gd")
const MineBalance = preload("res://content/balance/mine.gd")
const Large = preload("res://core/large.gd")
const Registry = preload("res://content/unlocks/registry.gd")
const Fixture = preload("res://tests/component_fixture.gd")

var failures: int = 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print(what)

func facts(ore: int = 0, bars: int = 0, deepest: int = 1, beaten: int = 0, best: Array = []) -> Dictionary:
	return {"ore": ore, "bars": bars, "deepest": deepest, "beaten": beaten, "best": best}

func _initialize() -> void:
	_works()
	_seal()
	_reforge()
	_saves()
	_session()
	_page()
	_deep_guardians()
	_guardian_choice()
	_pressure()
	_deep_rock()
	_deep_saves()
	_roles()
	_reach()
	_shells_page()
	_scald()
	_mastery()
	print(JSON.stringify({"suite": "regions", "failures": failures, "passed": failures == 0}))
	quit(0 if failures == 0 else 1)

func _works() -> void:
	var r := Regions.new()
	check(r.open_count() == 0 and r.is_open(0) and not r.is_open(1), "only the Hollow is open at the start")
	check(not r.evaluate(facts()), "nothing is met at the start")
	var deep := int(Gates.work_target(0, "deep"))
	check(r.evaluate(facts(0, 0, deep)), "reaching the deep floor meets a Work")
	check(r.work_done("hollow.work.5"), "the deep Work is done")
	r.evaluate(facts(0, 0, 1))
	check(r.work_done("hollow.work.5"), "a Work stays done when the facts fall back")
	var haul := int(Gates.work_target(0, "haul"))
	check(r.progress(0, "haul", facts(haul - 1))[0] == haul - 1, "haul counts lifetime ore in the Hollow")
	r.evaluate(facts(haul))
	check(r.work_done("hollow.work.1"), "the haul Work is done")
	check(not r.work_done("ember.work.1"), "a closed region's Works do not count")
	# Bastion: the region's tier and wave, or any higher tier cleared.
	check(r.progress(0, "bastion", facts(0, 0, 1, 0, [19]))[0] < r.progress(0, "bastion", facts())[1], "wave 19 is short of wave 20")
	check(r.progress(0, "bastion", facts(0, 0, 1, 0, [0, 1]))[0] >= 20.0, "a higher tier cleared meets the Bastion Work")
	check(Regions.bastion_record([5, 3, 0]) == [2, 3], "the record is the highest tier with a wave")
	check(Regions.bastion_record([]) == [0, 0], "no waves is no record")
	# Damaged facts count as nothing.
	check(not Regions.new().evaluate({"ore": "lots", "best": "x", "deepest": null}), "damaged facts meet nothing")

func _hollow_done(r) -> Dictionary:
	var f := facts(int(Gates.work_target(0, "haul")) * 10, int(Gates.work_target(0, "refine")) * 10, int(Gates.work_target(0, "deep")), 10, [20])
	r.record_reforge(int(Gates.work_target(0, "deep")))
	r.record_reforge(int(Gates.work_target(0, "deep")))
	return f

func _seal() -> void:
	var r := Regions.new()
	check(r.seal_needs(facts()).size() == 3, "the Seal needs guardians, Works and the Bastion at the start")
	check(not r.sealed(0), "the Hollow is not sealed at the start")
	var f := _hollow_done(r)
	check(r.evaluate(f), "meeting everything changes something")
	check(r.sealed(0) and r.open_count() == 1 and r.is_open(1), "the Hollow's Seal opens Emberdeep")
	check(r.works_done(0) == 8, "every Hollow Work is done: %d" % r.works_done(0))
	# Emberdeep counts ore from the moment it opened.
	check(r.progress(1, "haul", f)[0] == 0.0, "Emberdeep's haul starts at zero")
	var more: Dictionary = f.duplicate()
	more.ore = int(f.ore) + 7
	check(r.progress(1, "haul", more)[0] == 7.0, "Emberdeep's haul counts ore after it opened")
	check(not r.sealed(1), "one Seal opens one region")
	check(r.seal_needs(f).has("10 more guardians"), "Emberdeep's Seal needs ten more guardians")
	var last := Regions.new()
	last.restore({"open": 8})
	check(last.open_count() == 8 and not last.seal_ready(facts(0, 0, 1, 83, [99, 99, 99, 99])), "the last region has no Seal")

func _reforge() -> void:
	var r := Regions.new()
	var clear := int(Gates.work_target(0, "clear"))
	r.record_reforge(clear + 1)
	r.record_reforge(clear)
	check(r.progress(0, "clear", facts())[0] == 1.0, "only runs past the clear floor count")
	check(r.progress(0, "clear", facts(0, 0, clear + 1))[0] == 2.0, "the current run counts once it is past the clear floor")
	check(r.progress(0, "reforge", facts())[0] == 2.0, "every Reforge from the Hollow counts")
	check(not r.work_done("hollow.work.2"), "two clears are not three")
	r.record_reforge(clear + 1)
	r.evaluate(facts(0, 0, clear + 1))
	check(r.work_done("hollow.work.2") and r.work_done("hollow.work.8"), "three clears and two Reforges meet their Works")

func _saves() -> void:
	var r := Regions.new()
	var f := _hollow_done(r)
	r.evaluate(f)
	var back := Regions.new()
	back.restore(JSON.parse_string(JSON.stringify(r.encode())))
	check(back.encode() == r.encode(), "the save block round-trips")
	check(back.sealed(0) and back.works_done(0) == 8, "a restored save keeps the Seal and Works")
	# Older saves have no block: the Hollow's counts come from what they kept.
	var old := Regions.new()
	old.restore(null, 3, 20)
	check(old.progress(0, "reforge", facts())[0] == 3.0 and old.progress(0, "clear", facts())[0] == 3.0, "an old save counts its Reforges and clears")
	var shallow := Regions.new()
	shallow.restore(null, 2, 3)
	check(shallow.progress(0, "clear", facts())[0] == 0.0, "an old save that never passed the clear floor counts no clears")
	check(shallow.open_count() == 0 and shallow.done_count() == 0, "an old save starts with nothing done")
	# Damaged values never refuse a save: each bad field is dropped.
	for bad in [{"open": -4}, {"open": 99}, {"open": "x"}, {"done": ["nope.work.1", 5, "hollow.work.1"]}, {"clears": [-1, "x", 2.5]}, {"base": [["-1", "2"], ["9999999999999999999999", "0"], "x", [1, 2]]}, {"reforges": "x"}, [], 7]:
		var hurt := Regions.new()
		hurt.restore(bad)
		var e: Dictionary = hurt.encode()
		check(int(e.open) >= 0 and int(e.open) <= 8, "damaged open stays in range: %s" % str(bad))
		for id in e.done:
			check(id == "hollow.work.1", "only known Work ids are kept: %s" % str(bad))
		for base in e.base:
			check(base[0].to_int() >= 0 and base[1].to_int() >= 0, "bases stay non-negative: %s" % str(bad))

func _session() -> void:
	var codec := Save.new()
	var s := Session.new()
	var raw := codec.encode(s, 0)
	check(not raw.contains("\"regions\""), "a fresh session writes no regions block")
	var loaded: Dictionary = codec.decode(raw)
	check(loaded.has("session") and loaded.session.regions.open_count() == 0, "a fresh save loads with only the Hollow open")
	s.regions.restore({"open": 1, "done": ["hollow.work.1"], "clears": [2], "reforges": [1]})
	raw = codec.encode(s, 0)
	check(raw.contains("\"regions\""), "a session with progress writes the block")
	loaded = codec.decode(raw)
	check(loaded.has("session") and loaded.session.regions.encode() == s.regions.encode(), "the session round-trips the block")
	check(World.unlock_levels(loaded.session).get("hollow.seal.hollow", 0) == 1, "a broken Hollow Seal counts as an owned unlock")
	check(int(World.unlock_levels(loaded.session).get("hollow.works.haul", 0)) == 1, "a done Work counts as an owned unlock")

# The Regions page shows every region and names what the next Seal needs.
func _page() -> void:
	var page = preload("res://ui/regions_page.gd").new()
	var s := Session.new()
	page.show_state(s)
	check(page.cards.size() == Gates.REGIONS.size(), "the page has a card per region")
	check(page.seal_label.text.begins_with("The Hollow Seal needs"), "the page names what the Hollow Seal needs: %s" % page.seal_label.text)
	check(page.cards[1].state.text.begins_with("Opens when the Hollow Seal breaks"), "a closed region says what opens it")
	check(page.cards[0].works.size() == Gates.WORKS.size() and page.cards[0].works[0].text.contains(" / "), "an open region shows Work progress")
	check(page.facts(Gates.REGIONS[1]).contains("Pressure 20%"), "a region names its Pressure")
	page.free()

# A session with this many guardians beaten and this many regions past the Hollow open.
func _at(beaten: int, open: int) -> Object:
	var s := Session.new()
	s.guardians.restore({"beaten": beaten}, 1)
	s.regions.restore({"open": open})
	World.configure_mine_ceiling(s)
	return s

# Guardians 11 to 83 stand past the Hollow, and the dig stops at the next one
# or at the end of the deepest open region.
func _deep_guardians() -> void:
	check(Guardians.TOTAL == 83 and Guardians.floor_of(Guardians.TOTAL - 1) == 249, "83 guardians, the last on floor 249")
	check(Guardians.health(10) > Guardians.health(9) and Guardians.health(82) > Guardians.health(10), "guardians past the Hollow are stronger")
	var s = _at(0, 0)
	check(s.mining.ceiling() == 3 and not s.guardians.deep(), "a new game stops at the first guardian")
	s = _at(10, 0)
	check(not s.guardians.deep() and s.mining.ceiling() == 30, "with the Hollow beaten and no Seal the dig ends at floor 30")
	check(s.guardians.target() == 0 and s.guardians.target_rank() == 2 and not s.guardians.done(), "rank fights go on until the Seal")
	s = _at(10, 1)
	check(s.guardians.rank_first() and s.guardians.target() == 0, "rank fights come first by default")
	s.prefer_rank_fight(false)
	check(s.guardians.deep() and s.guardians.target() == 10 and s.guardians.target_rank() == 1, "the Seal opens the eleventh guardian")
	check(s.mining.ceiling() == 33 and s.guardians.ceiling() == 33, "the dig stops at the eleventh guardian on floor 33")
	check(s.guardians.target_health() == Guardians.health_at(10, 1), "the fight is against the eleventh guardian")
	check(s.guardians.rank_of(9) >= 1 and s.guardians.rank_of(10) == 0, "the eleventh guardian stands")
	s = _at(20, 1)
	check(not s.guardians.deep() and s.mining.ceiling() == 60, "with Emberdeep's guardians beaten the dig ends at floor 60")
	s = _at(20, 2)
	s.prefer_rank_fight(false)
	check(s.guardians.deep() and s.mining.ceiling() == 63, "the next Seal opens the next guardian")
	s = _at(83, 8)
	check(not s.guardians.deep() and s.mining.ceiling() == Gates.LAST_FLOOR, "with every guardian beaten the dig reaches floor 250")
	check(s.guardians.rank_of(82) == 1, "the last guardian is beaten once")

# Pressure cuts the ore haul in a region past the Hollow; its relief guardians take it off by quarters.
func _pressure() -> void:
	var s = _at(10, 1)
	var farm: int = s.ventures.farm.ore_percent(31)
	check(World.floor_ore_percent(_at(10, 0), 30) == s.ventures.farm.ore_percent(30), "the Hollow has no Pressure")
	check(World.floor_ore_percent(s, 31) == farm * 80 / 100, "Emberdeep takes 20%% off the haul: %d" % World.floor_ore_percent(s, 31))
	s = _at(13, 1)
	check(World.floor_ore_percent(s, 31) == farm * 85 / 100, "the first relief guardian takes a quarter off: %d" % World.floor_ore_percent(s, 31))
	s = _at(20, 1)
	check(World.floor_ore_percent(s, 45) == farm, "all of Emberdeep's guardians take all its Pressure off")
	check(World.floor_ore_percent(s, 61) < s.ventures.farm.ore_percent(61), "the next region keeps its own Pressure")

# While a deep guardian and a rank fight both stand, the player picks. Each keeps
# its own damage and the pick is saved.
func _guardian_choice() -> void:
	for index in range(10, 90):
		var words: String = preload("res://content/ladder.gd").gives(index)
		check(words != "" and not words.begins_with("Opens"), "guardian %d's reward does not repeat the label: %s" % [index + 1, words])
	var s = Session.new()
	check(not s.prefer_rank_fight(true), "a new game has no choice")
	s.guardians.restore({"beaten": 10, "dealt": "5", "deep_dealt": "7", "fight": 0, "cooldown": 0, "swing": 0}, 30)
	s.guardians.configure_open_floor(60)
	check(s.guardians.choosing() and s.guardians.rank_first() and not s.guardians.deep() and s.guardians.target() == 0, "an old save with no pick fights for rank first")
	check(not s.guardians.encode().has("rank_first"), "the default is not written")
	check(not s.prefer_rank_fight(true), "the default pick cannot be repeated")
	check(s.prefer_rank_fight(false) and s.guardians.deep() and s.guardians.target() == 10 and s.guardians.dealt() == 7.0 and s.guardians.encode().get("rank_first") == false, "the deep guardian can come first")
	var saved: Dictionary = s.guardians.encode()
	var other = Session.new()
	other.guardians.restore(saved, 30)
	other.guardians.configure_open_floor(60)
	check(other.guardians.deep() and other.guardians.target() == 10 and other.guardians.dealt() == 7.0, "the deep pick survives a save")
	saved["rank_first"] = "yes"
	var damaged = Session.new()
	damaged.guardians.restore(saved, 30)
	damaged.guardians.configure_open_floor(60)
	check(damaged.guardians.rank_first(), "a damaged pick falls back to the default")
	check(s.prefer_rank_fight(true) and s.guardians.target() == 0 and s.guardians.dealt() == 5.0 and not s.prefer_rank_fight(true), "switching back keeps the rank fight's own damage")
	var third = Session.new()
	third.guardians.restore({"beaten": 10, "ranked": 20, "dealt": "0", "fight": 0, "cooldown": 0, "swing": 0}, 30)
	third.guardians.configure_open_floor(60)
	check(third.guardians.deep() and third.guardians.target() == 10, "from rank 3 the deep guardian is the default")
	s.guardians.restore({"beaten": 10, "dealt": "0", "fight": 20, "cooldown": 0, "swing": 0}, 30)
	check(not s.prefer_rank_fight(false), "a running fight has to end first")

# The deep half of a region past the Hollow has rocks with four times the health.
func _deep_rock() -> void:
	for f in range(1, Gates.LAST_FLOOR + 1):
		var plain: float = float(MineBalance.rock_overrides[f]) if MineBalance.rock_overrides.has(f) else Large.bounded(ceil(Mine.base_health_for(f) * MineBalance.rock_percent / 100.0))
		var deep: bool = f > 30 and Gates.is_deep(f)
		var expected: float = Large.bounded(plain * 4.0) if deep and not MineBalance.rock_overrides.has(f) else plain
		if Mine.health_for(f) != expected:
			check(false, "rock health on floor %d" % f)
			return
	check(not Gates.is_deep(30) and not Gates.is_deep(45) and Gates.is_deep(46) and Gates.is_deep(60) and not Gates.is_deep(61), "the deep half runs from floor 16 to 30 of a region")
	check(Mine.health_for(46) > Mine.health_for(45) * 3.5, "floor 46 is much harder than floor 45")

# A fight past the Hollow is saved with its damage, and older saves load as before.
func _deep_saves() -> void:
	var codec := Save.new()
	var s = _at(10, 1)
	var hurt: float = floor(Guardians.health_at(10, 1) / 3.0)
	s.guardians.restore({"beaten": 10, "deep_dealt": Large.to_text(hurt), "dealt": "0", "fight": 0, "cooldown": 0, "swing": 0}, 1)
	World.configure_mine_ceiling(s)
	s.prefer_rank_fight(false)
	check(s.guardians.deep() and s.guardians.dealt() == hurt, "damage on the eleventh guardian is read")
	check(s.guardians.encode().has("deep_dealt"), "and written")
	var loaded: Dictionary = codec.decode(codec.encode(s, 0))
	check(loaded.has("session"), "a session with a deep fight loads")
	if loaded.has("session"):
		var back = loaded.session
		check(back.guardians.deep() and back.guardians.dealt() == hurt and back.guardians.beaten() == 10, "the deep fight round-trips")
		check(back.mining.ceiling() == 33, "the loaded dig stops at the eleventh guardian")
	var too_much: Dictionary = {"beaten": 10, "deep_dealt": Large.to_text(Guardians.health_at(10, 1) * 9.0)}
	var t = Session.new()
	t.guardians.restore(too_much, 1)
	t.regions.restore({"open": 1})
	World.configure_mine_ceiling(t)
	check(t.guardians.dealt() < Guardians.health_at(10, 1), "saved damage past the health leaves the guardian standing")
	# An older save: ten beaten, ranked damage, no regions block and no deep damage.
	var old = Session.new()
	check(old.guardians.restore({"beaten": 10, "ranked": 3, "dealt": "5", "fight": 0, "cooldown": 0, "swing": 0}, 30), "an old guardians block reads")
	World.configure_mine_ceiling(old)
	check(not old.guardians.deep() and old.guardians.ranked() == 3 and old.guardians.dealt() == 5.0 and old.mining.ceiling() == 30, "an old save goes on with rank fights in the Hollow")
	check(not old.guardians.encode().has("deep_dealt"), "an old save writes no deep damage")

# Each region has ten guardian roles in floor order, inside its own floors, and
# the Last Forge's eight follow its slots. Hazards are named on deep floors only.
func _roles() -> void:
	var seen := 0
	for r in range(Gates.REGIONS.size()):
		var region: Dictionary = Gates.REGIONS[r]
		var roles: Array[Dictionary] = Gates.roles(r)
		var count: int = Gates.LAST_FORGE_SLOTS.size() if r == Gates.REGIONS.size() - 1 else Gates.ROLES.size()
		check(roles.size() == count, "%s has %d guardian roles" % [region.name, count])
		for n in range(roles.size()):
			var role: Dictionary = roles[n]
			check(int(role.guardian) == r * 10 + n, "%s role %d is guardian %d" % [region.name, n, r * 10 + n])
			check(int(role.floor) >= int(region.first) and int(role.floor) <= int(region.last), "%s role %d stands on its floors" % [region.name, n])
			check(String(role.gives) != "", "%s role %d says what it gives" % [region.name, n])
			seen += 1
	check(seen == Gates.GUARDIANS and Gates.GUARDIANS == Guardians.TOTAL, "the roles name every guardian once")
	check(Gates.hazard_name(1) == "" and Gates.hazard_name(30) == "", "the Hollow has no Hazard")
	check(Gates.hazard_name(31) == "", "a region's first floors have no Hazard")
	# The Last Forge's ten floors are none of them deep.
	check(Gates.hazard_name(Gates.LAST_FLOOR) == "", "the Last Forge's short floors name no Hazard")
	for r in range(1, Gates.REGIONS.size() - 1):
		var last: int = Gates.REGIONS[r].last
		check(Gates.is_deep(last) and Gates.hazard_name(last) != "" and not Gates.hazard_name(last).contains(":"), "%s names its Hazard on deep floors: %s" % [Gates.REGIONS[r].name, Gates.hazard_name(last)])
	check(Gates.hazard_name(Gates.REGIONS[1].last) == "Scald", "the Emberdeep Hazard is Scald")

# With every guardian beaten, every Seal broken, every Work done and the last
# floor reached, every played row of every region is at its most.
func _reach() -> void:
	var done: Array = []
	for r in range(Gates.REGIONS.size()):
		for place in range(Gates.WORKS.size()):
			done.append(Regions.work_id(r, place))
	var s := Session.new()
	s.guardians.restore({"beaten": Gates.GUARDIANS}, 1)
	s.regions.restore({"open": Gates.REGIONS.size() - 1, "done": done})
	World.configure_mine_ceiling(s)
	Fixture.mining(s.mining, {"deepest": Gates.LAST_FLOOR})
	var levels: Dictionary = World.unlock_levels(s)
	var counted := 0
	for row in Registry.rows():
		if row.family in ["roles", "works", "seal", "boons"]:
			counted += 1
			check(int(levels.get(row.id, 0)) == int(row.max), "%s is reached in play: %d of %d" % [row.id, int(levels.get(row.id, 0)), int(row.max)])
	check(counted > 0, "the reach check counted rows")
	# A fresh session owns only the Hollow's boon slot.
	levels = World.unlock_levels(Session.new())
	check(int(levels.get("hollow.boons.slot", 0)) == 1 and int(levels.get("emberdeep.boons.slot", 0)) == 0, "a fresh session has only the Hollow boon slot")

# The page shows each region's system, roles, boon slots and Effigies.
func _shells_page() -> void:
	var page = preload("res://ui/regions_page.gd").new()
	var s := Session.new()
	page.show_state(s)
	check(page.boon_label.text.begins_with("Boon slots: 1 of %d" % Gates.REGIONS.size()), "a fresh page counts one boon slot: %s" % page.boon_label.text)
	check(page.cards[0].system.text.begins_with("System · The Reforge cycle · opens with guardian 1"), "the Hollow system waits for its first guardian: %s" % page.cards[0].system.text)
	check(page.cards[0].roles.text.begins_with("Guardian roles: 0 of 10 earned · next, guardian 1"), "the Hollow names its next role: %s" % page.cards[0].roles.text)
	check(page.cards[0].effigies.text.contains("the Hollow's last guardian"), "the Hollow Effigies wait for its last guardian")
	check(page.cards[1].effigies.text.contains("the Hollow Seal"), "the Emberdeep Effigies wait for the Hollow Seal")
	var last: int = Gates.REGIONS.size() - 1
	check(page.cards[last].roles.text.contains("of %d earned" % Gates.LAST_FORGE_SLOTS.size()), "the Last Forge counts its roles")
	var deep := _at(Gates.GUARDIANS, last)
	Fixture.mining(deep.mining, {"deepest": Gates.LAST_FLOOR})
	page.show_state(deep)
	check(page.boon_label.text.begins_with("Boon slots: %d of %d" % [Gates.REGIONS.size(), Gates.REGIONS.size()]), "the last floor fills every boon slot: %s" % page.boon_label.text)
	for r in range(Gates.REGIONS.size()):
		check(page.cards[r].system.text.begins_with("System open"), "%s system is open" % Gates.REGIONS[r].name)
		check(page.cards[r].effigies.text == "Effigies and Colossus: open", "%s Effigies are open" % Gates.REGIONS[r].name)
		check(not page.cards[r].roles.text.contains("next"), "%s has every role earned" % Gates.REGIONS[r].name)
	page.free()

# Emberdeep's Scald: on a deep floor every fifth rock vents and pauses the auto-strike and the
# automatons for two seconds, until the ward guardian (16, index 15) is beaten. Saved only
# while pending, so saves without it load as before.
func _scald() -> void:
	check(Gates.ward_guardian(1) == 15 and Gates.floor_of_guardian(15) == 48, "Emberdeep's ward is guardian 16 on floor 48")
	check(Gates.scalds(46, 10) and Gates.scalds(60, 15), "deep Emberdeep floors scald before the ward")
	check(not Gates.scalds(45, 10) and not Gates.scalds(46, 16) and not Gates.scalds(76, 0) and not Gates.scalds(16, 0), "no Scald off the deep half, after the ward, or outside Emberdeep")
	var s = _at(15, 1)
	Fixture.mining(s.mining, {"floor_number": 46, "deepest": 46, "automation_unlocked": true, "auto_enabled": true, "auto_ticks": 0})
	var rock := {"index": 0, "tier": 0, "ore": 1, "study": 0, "xp_bonus": 100}
	for n in range(Gates.SCALD_EVERY - 1):
		World.mining_notify(s, "rock", rock)
	check(s.mining.scald_ticks() == 0 and s.mining.scald_rocks() == Gates.SCALD_EVERY - 1, "four rocks do not vent yet")
	check(World.save_encode_scald(s) == {"scald": [Gates.SCALD_EVERY - 1, 0]}, "rocks toward a vent are saved")
	World.mining_notify(s, "rock", rock)
	check(s.mining.scald_ticks() == Gates.SCALD_TICKS and s.mining.scald_rocks() == 0, "the fifth rock vents")
	# Round trip with the vent pending.
	var codec := Save.new()
	var loaded: Dictionary = codec.decode(codec.encode(s, 0))
	check(loaded.has("session") and loaded.session.mining.scald_ticks() == Gates.SCALD_TICKS, "a pending vent round-trips")
	s.advance(1)
	check(s.mining.scald_ticks() == Gates.SCALD_TICKS - 1 and s.mining.auto_ticks() == 0, "a vent holds the auto-strike")
	s.advance(Gates.SCALD_TICKS - 1)
	check(s.mining.scald_ticks() == 0 and s.mining.auto_ticks() == 0, "the auto-strike waits out the whole vent")
	s.advance(1)
	check(s.mining.auto_ticks() > 0 or s.mining.nodes().min() < s.mining.node_health(), "the auto-strike runs again after the vent")
	check(World.save_encode_scald(s).is_empty(), "nothing is saved once the vent is over")
	# A damaged save holds no longer than one vent, and a Reforge clears a pending vent.
	var raw: Dictionary = JSON.parse_string(codec.encode(s, 0))
	raw["scald"] = [999, 9999]
	var damaged: Dictionary = codec.decode(JSON.stringify(raw))
	check(damaged.has("session"), "a save with a damaged Scald entry loads")
	if damaged.has("session"):
		var back = damaged.session
		check(back.mining.scald_ticks() == Gates.SCALD_TICKS and back.mining.scald_rocks() == Gates.SCALD_EVERY - 1, "a damaged Scald entry is cut to one vent: %d rocks, %d ticks" % [back.mining.scald_rocks(), back.mining.scald_ticks()])
	var again = _at(15, 1)
	Fixture.mining(again.mining, {"floor_number": 46, "deepest": 46})
	for n in range(Gates.SCALD_EVERY + 2):
		World.mining_notify(again, "rock", rock)
	check(again.mining.scald_ticks() == Gates.SCALD_TICKS and again.mining.scald_rocks() == 2, "a vent is pending before the Reforge")
	World.prestige_reset(again, 0)
	check(again.mining.scald_ticks() == 0 and again.mining.scald_rocks() == 0 and World.save_encode_scald(again).is_empty(), "a Reforge clears the vent and the rocks toward one")
	# The ward answers it.
	var warded = _at(16, 1)
	Fixture.mining(warded.mining, {"floor_number": 46, "deepest": 46})
	for n in range(Gates.SCALD_EVERY * 2):
		World.mining_notify(warded, "rock", rock)
	check(warded.mining.scald_ticks() == 0 and warded.mining.scald_rocks() == 0, "the ward guardian answers the Scald")
	# The Hollow never scalds, and a fresh session saves no entry.
	var hollow := Session.new()
	for n in range(Gates.SCALD_EVERY * 2):
		World.mining_notify(hollow, "rock", rock)
	check(hollow.mining.scald_ticks() == 0 and World.save_encode_scald(hollow).is_empty(), "the Hollow never scalds")
	# A bad saved entry is cleared, never a reason to refuse the save.
	var m = preload("res://components/mining/component.gd").new()
	check(not m.restore_scald([1]) and not m.restore_scald("x") and m.restore_scald(null) and m.scald_ticks() == 0, "a bad Scald entry is refused by the component")
	check(m.restore_scald([2, 7]) and m.scald_rocks() == 2 and m.scald_ticks() == 7, "a good Scald entry is read")

# A broken Seal gives its region's Mastery: ore from that region's floors pays half again, for good.
func _mastery() -> void:
	var s = _at(10, 0)
	var farm1: int = s.ventures.farm.ore_percent(1)
	var farm30: int = s.ventures.farm.ore_percent(30)
	check(World.floor_ore_percent(s, 1) == farm1 and World.floor_ore_percent(s, 30) == farm30, "no Mastery before the Hollow's Seal")
	s = _at(10, 1)
	check(World.floor_ore_percent(s, 1) == farm1 * Gates.MASTERY_PERCENT / 100, "Hollow Mastery pays half again on floor 1: %d" % World.floor_ore_percent(s, 1))
	check(World.floor_ore_percent(s, 30) == farm30 * Gates.MASTERY_PERCENT / 100, "Hollow Mastery reaches floor 30")
	check(World.floor_ore_percent(s, 31) == s.ventures.farm.ore_percent(31) * 80 / 100, "Hollow Mastery stops at floor 30")
	s = _at(20, 2)
	check(World.floor_ore_percent(s, 45) == s.ventures.farm.ore_percent(45) * Gates.MASTERY_PERCENT / 100, "Emberdeep Mastery pays half again on its floors")
	check(World.floor_ore_percent(s, 61) < s.ventures.farm.ore_percent(61), "the next region has no Mastery and keeps its Pressure")
	check(Gates.mastery_name(0) == "Hollow Mastery" and Gates.mastery_name(1) == "Emberdeep Mastery", "Mastery names follow the regions")
