extends SceneTree
# The rules of the balance numbers in content/balance: the game never changes
# them, rock health never falls with depth, the tools change only tunable numbers,
# and a save made before a number was halved or doubled still loads in full.
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Grid = preload("res://domains/mining/grid.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const Overrides = preload("res://tools/overrides.gd")
const MineBalance = preload("res://content/balance/mine.gd")
const GuardianBalance = preload("res://content/balance/guardians.gd")
const DropBalance = preload("res://content/balance/drops.gd")
const UpgradeBalance = preload("res://content/balance/upgrades.gd")
const AutomataBalance = preload("res://content/balance/automata.gd")
const Swarm = preload("res://domains/automata/swarm.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
const ProgressionBalance = preload("res://content/balance/progression.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const UnlocksBalance = preload("res://content/balance/unlocks.gd")
const Unlocks = preload("res://domains/unlocks.gd")

# Ways of changing a value in place. get, has, keys and the like only read.
const CHANGERS: String = "append|append_array|push_back|push_front|insert|erase|clear|merge|assign|resize|sort|sort_custom|shuffle|reverse|remove_at|pop_back|pop_front|pop_at|fill|set|get_or_add"

var failures: Array[String] = []

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func _initialize() -> void:
	_scanner()
	_no_writes()
	_rock_health()
	_odds()
	_prices()
	_prestige()
	_progression()
	_unlock_text()
	_overrides()
	_retuned()
	print(JSON.stringify({"passed": failures.is_empty(), "failures": failures}))
	quit(0 if failures.is_empty() else 1)

# --- the game only reads -------------------------------------------------------

# The lines of `source` that change a balance value. It follows the names a file
# gives the balance scripts; a table handed on under another name is not followed.
func _writes(source: String) -> Array[String]:
	var found: Array[String] = []
	var loads := RegEx.create_from_string("(\\w+)\\s*(?::\\s*\\w+\\s*)?:?=\\s*(?:pre)?load\\(\"res://content/balance/")
	var targets: Array[String] = ["(?:pre)?load\\(\"res://content/balance/\\w+\\.gd\"\\)"]
	for hit in loads.search_all(source):
		targets.append("\\b" + hit.get_string(1))
	var patterns: Array[RegEx] = []
	for target in targets:
		var name := target + "\\.\\w+(?:\\s*\\[[^\\]]*\\]|\\.(?!(?:" + CHANGERS + ")\\b)\\w+)*"
		patterns.append(RegEx.create_from_string(name + "\\s*(?:\\+|-|\\*\\*|\\*|/|%|<<|>>|&|\\||\\^)?=(?!=)"))
		patterns.append(RegEx.create_from_string(name + "\\.(?:" + CHANGERS + ")\\s*\\("))
		patterns.append(RegEx.create_from_string(target + "\\.set(?:_indexed|_deferred)?\\s*\\("))
	for line in source.split("\n"):
		if line.strip_edges().begins_with("#"):
			continue
		if line.contains("tools/overrides.gd") or patterns.any(func(p: RegEx) -> bool: return p.search(line) != null):
			found.append(line.strip_edges())
	return found

# The scan must see each way of writing, and pass each way of reading.
func _scanner() -> void:
	var head := "const B = preload(\"res://content/balance/mine.gd\")\n"
	for line in ["B.rock_percent = 5", "B.rock_percent += 5", "B.rock_overrides[3] = 1.0", "B.rock_overrides.clear()", "B.rock_overrides.merge({})", "B.set(\"rock_percent\", 1)", "preload(\"res://content/balance/mine.gd\").power_max = 3", "const O = preload(\"res://tools/overrides.gd\")"]:
		check(_writes(head + line).size() == 1, "the scan misses: " + line)
	for line in ["var a := B.rock_percent", "if B.rock_percent == 5:", "if B.rock_percent >= 5 and B.power_max <= 3:", "if B.rock_percent != 5:", "var h = B.rock_overrides[3]", "if B.rock_overrides.has(3):", "x = B.rock_overrides.get(3)", "total += B.power_bars", "# B.rock_percent = 5"]:
		check(_writes(head + line).is_empty(), "the scan flags a read: " + line)

func _scripts(folder: String, into: Array[String]) -> void:
	for name in DirAccess.get_directories_at(folder):
		var path := folder.path_join(name)
		if not name.begins_with(".") and not ["res://tools", "res://tests", "res://addons"].has(path):
			_scripts(path, into)
	for name in DirAccess.get_files_at(folder):
		if name.ends_with(".gd"):
			into.append(folder.path_join(name))

func _no_writes() -> void:
	var paths: Array[String] = []
	_scripts("res://", paths)
	var users := 0
	for path in paths:
		var source := FileAccess.get_file_as_string(path)
		if source.contains("res://content/balance/"):
			users += 1
		for line in _writes(source):
			check(false, "%s changes a balance value: %s" % [path, line])
	check(users >= 5, "the scan reads the game's scripts, found %d that use the numbers" % users)

# --- the numbers ----------------------------------------------------------------

# The first floor whose rocks are weaker than the floor above, or 0.
func _falls() -> int:
	for floor_number in range(2, Grid.MAX_FLOOR + 1):
		if Grid.health_for(floor_number) < Grid.health_for(floor_number - 1):
			return floor_number
	return 0

func _rock_health() -> void:
	check(_falls() == 0, "rock health falls at floor %d" % _falls())
	var usual := MineBalance.rock_overrides
	MineBalance.rock_overrides = {10: 5.0}
	check(Grid.health_for(10) == 5.0, "a rock override is used")
	check(_falls() == 10, "a falling override is found")
	MineBalance.rock_overrides = usual
	var index := 1
	var at := Guardians.floor_of(index)
	var health := Guardians.health(index)
	var armour := Guardians.armour_of(index)
	var guardians := GuardianBalance.health_overrides
	GuardianBalance.health_overrides = {at: health * 10}
	check(Guardians.health(index) == health * 10 and Guardians.armour_of(index) > armour, "a guardian override is used, and its armour follows")
	GuardianBalance.health_overrides = guardians

# Shown odds are shares of a whole.
func _odds() -> void:
	for grades in [DropBalance.lode_grades, DropBalance.geode_grades]:
		check(grades.reduce(func(sum: int, grade: Dictionary) -> int: return sum + grade.percent, 0) == 100, "grade percents do not add up to 100: %s" % [grades])
	check(DropBalance.vein_forms.reduce(func(sum: int, form: Dictionary) -> int: return sum + form.permille, 0) == 1000, "vein form chances do not add up to 1000")

# Every price asks for a real bar or alloy, at least one of it. Every automaton
# and automaton level has a price in Cogs, and the first automaton is free.
# The first Reforge has its own pay, and the price scale reaches every Heirloom
# price and the total spent, so what a save is charged matches what is shown.
func _prestige() -> void:
	var gate := PrestigeBalance.gate_level
	var owned := {"maul": 3, "compass": 1}
	var great := {"anvil": 2}
	var plain := [Heirlooms.unlock_price(owned), Heirlooms.upgrade_price(owned, "maul"), Heirlooms.great_price(great, "anvil"), Heirlooms.great_price({}, "anvil"), Heirlooms.spent(owned), Heirlooms.great_spent(great)]
	var pay := [PrestigeBalance.first_gate_pay, PrestigeBalance.first_full_pay, PrestigeBalance.heirloom_price_scale]
	PrestigeBalance.first_gate_pay = PrestigeBalance.gate_pay * 3
	PrestigeBalance.first_full_pay = PrestigeBalance.full_pay * 3
	check(Reforge.base_gain(gate, true) == 3 * PrestigeBalance.gate_pay and Reforge.base_gain(gate) == PrestigeBalance.gate_pay, "the first Reforge has its own pay")
	var s = Session.new()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":gate})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(gate))
	check(Reforge.preview(s).level_pay == PrestigeBalance.first_gate_pay, "a new dig is offered the first pay")
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"reforges":1})
	check(Reforge.preview(s).level_pay == PrestigeBalance.gate_pay, "later digs are offered the usual pay")
	check(Reforge.most_per_reforge() >= Reforge.temper_for(Grid.MAX_FLOOR, {}, {}, true), "the save limit covers the first Reforge")
	PrestigeBalance.heirloom_price_scale = 3
	var scaled := [Heirlooms.unlock_price(owned), Heirlooms.upgrade_price(owned, "maul"), Heirlooms.great_price(great, "anvil"), Heirlooms.great_price({}, "anvil"), Heirlooms.spent(owned), Heirlooms.great_spent(great)]
	check(scaled == plain.map(func(price: int) -> int: return 3 * price), "the price scale reaches every Heirloom price: %s from %s" % [scaled, plain])
	PrestigeBalance.first_gate_pay = pay[0]
	PrestigeBalance.first_full_pay = pay[1]
	PrestigeBalance.heirloom_price_scale = pay[2]

# The totals of the levels are kept once made, so they must follow their costs.
func _progression() -> void:
	var usual := ProgressionBalance.level_cost_base
	var plain := PlayerLevel.total_for(4)
	ProgressionBalance.level_cost_base = usual + 2
	check(PlayerLevel.total_for(4) == plain + 6 * PlayerLevel.POINT, "level totals follow a changed cost")
	ProgressionBalance.level_cost_base = usual
	check(PlayerLevel.total_for(4) == plain, "level totals follow the cost back")

# What a locked screen asks for follows the numbers.
func _unlock_text() -> void:
	var floors := UnlocksBalance.screen_floors
	var mastery := UnlocksBalance.mastery_guardians
	var fresh = Session.new()
	UnlocksBalance.screen_floors = {"supplies": 7, "exploration": 8, "arcanum": 10, "cultivation": 7, "provisions": 7}
	check(Unlocks.goal(fresh, "supplies") == "Beat the guardian on floor 6", "a floor past a guardian names it")
	check(Unlocks.goal(fresh, "exploration") == "Reach floor 8", "another floor is named itself")
	preload("res://tests/component_fixture.gd").mining(fresh.mining,{"deepest":7})
	check(Unlocks.open(fresh, "supplies") and not Unlocks.open(fresh, "exploration"), "the screens open at the changed floors")
	UnlocksBalance.screen_floors = floors
	UnlocksBalance.mastery_guardians = 12
	check(Unlocks.goal(fresh, "mastery") == "Beat the guardian on floor 36", "a guardian past the named ones is still asked for")
	UnlocksBalance.mastery_guardians = mastery

func _prices() -> void:
	var swarm = preload("res://simulation/world.gd").create_automata()
	swarm.buy_automaton()
	check(AutomataBalance.count_prices.size() == Swarm.MAX_COUNT and AutomataBalance.count_prices[0] == 0, "every automaton has a price and the first is free")
	for id in AutomataBalance.tracks:
		var prices: Array[int] = AutomataBalance.reach_prices if id == "reach" else AutomataBalance.track_prices
		check(prices.size() >= AutomataBalance.tracks[id].max, id + " has a level without a price")
		for level in range(AutomataBalance.tracks[id].max):
			preload("res://tests/component_fixture.gd").automata(swarm,{id:level})
			check(swarm.upgrade_price(id) > 0, "%s level %d has no usable price" % [id, level])
	var items := Session.Materials.BARS + Session.Materials.ALLOYS.size()
	for id in UpgradeBalance.tracks:
		for level in range(1 if id == "pickaxe" else 0, UpgradeBalance.tracks[id].max):
			var price: Dictionary = Session.Upgrades.cost(id, level)
			check(price.item >= 0 and price.item < items and price.amount >= 1, "%s level %d has no usable price: %s" % [id, level, price])

func _overrides() -> void:
	check(Overrides.tunables("mine").has("rock_percent") and Overrides.tunables("mine").has("swing_reach"), "numbers are tunable")
	for name in ["rock_overrides", "ROCKS_PER_SCREEN", "MAX_FLOOR"]:
		check(not Overrides.tunables("mine").has(name), name + " is not a tunable number")
	for name in Overrides.ABOVE_ZERO:
		check(Overrides.FILES.keys().any(func(file: String) -> bool: return Overrides.tunables(file).has(name)), name + " is guarded but is not a number")
	var rock := Grid.health_for(1)
	var guardian := Guardians.health(0)
	var percent := MineBalance.rock_percent
	var reach := MineBalance.swing_reach
	for bad in ["mine.rock_percent", "rock_percent:5", "drops.odds:5", "mine.nothing:5", "mine.MAX_FLOOR:60", "guardians.COUNT:20", "mine.rock_overrides:5", "mine.rock_percent:2.5", "mine.rock_percent:-1", "mine.rock_percent:many", "mine.swing_reach:nan", "guardians.armour_share:0", "mine.strike_ticks_min:0", "drops.cache_rocks:0", "drops.vein_certain:0", "drops.lode_grades:5", "upgrades.workshop_cap_floors:0", "upgrades.tracks:5", "automata.swing_ticks:0", "automata.rock_cogs_floors:0", "automata.MAX_COUNT:5", "automata.count_prices:5", "automata.levels_reset_on_reforge:1", "automata.levels_reset_on_reforge:yes", "progression.refine_cost:0", "progression.refine_ticks:0", "progression.level_cost_base:0", "progression.market_prices:5", "progression.rock_xp:5", "mine.rock_percent:440,mine.nothing:1"]:
		check(Overrides.apply(bad) != "", bad + " is accepted")
	check(MineBalance.rock_percent == percent and Grid.MAX_FLOOR == 30 and Guardians.COUNT == 10, "a refused change changes nothing")
	check(Overrides.apply("mine.rock_percent:%d,mine.swing_reach:2.5" % (percent * 2)) == "", "a good change is refused")
	check(MineBalance.swing_reach == 2.5 and Grid.health_for(1) > rock and Guardians.health(0) == guardian, "the change reaches the rocks and not the guardians")
	MineBalance.rock_percent = percent
	MineBalance.swing_reach = reach
	var resets := AutomataBalance.levels_reset_on_reforge
	for wanted in [true, false]:
		check(Overrides.apply("automata.levels_reset_on_reforge:%s" % wanted) == "" and AutomataBalance.levels_reset_on_reforge == wanted, "a switch is not set to %s" % wanted)
	AutomataBalance.levels_reset_on_reforge = resets

# --- old saves -------------------------------------------------------------------

# A game part way through, with a hurt guardian, hurt rocks and things to lose.
func _played(resting: bool) -> Session:
	var s := Session.new()
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":4})
	s.apply_bonuses()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"floor_number":14})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":14})
	s.mining.reset_trial_nodes()
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"nodes",[0],floor(s.mining.nodes()[0] / 2))
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],500)
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,0,80)
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"power":MineBalance.power_max - 1})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":12})
	for id in UpgradeBalance.tracks:
		if UpgradeBalance.tracks[id].menu == "Workshop":
			preload("res://tests/component_fixture.gd").mining_path(s.mining,"levels",[id],Session.Upgrades.cap(id, 14))
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"dealt":floor(Guardians.health(4) * 0.9)})
	preload("res://tests/component_fixture.gd").chests(s, "rocks", 500)
	preload("res://tests/component_fixture.gd").chests(s, "caches", 20)
	preload("res://tests/component_fixture.gd").chests(s, "coffers", 7)
	preload("res://tests/component_fixture.gd").geodes(s.geodes, {"rolls":500, "found":45, "opened":40, "dry":DropBalance.geode_find_limit - 1, "since_best":DropBalance.geode_best_limit - 1})
	preload("res://tests/component_fixture.gd").lodes(s.lodes, {"held":77})
	preload("res://tests/component_fixture.gd").lodes(s.lodes, {"dry":DropBalance.lode_find_limit - 1})
	preload("res://tests/component_fixture.gd").lodes(s.lodes, {"since_best":DropBalance.lode_best_limit - 1})
	preload("res://tests/component_fixture.gd").lodes(s.lodes, {"levels":{"edge": 3, "satchel": 2}})
	preload("res://tests/component_fixture.gd").kegs(s, {"stored":DropBalance.keg_capacity + 2})
	preload("res://tests/component_fixture.gd").kegs(s, {"thrown":9})
	preload("res://tests/component_fixture.gd").veins(s.veins,{"rolls":500})
	preload("res://tests/component_fixture.gd").veins(s.veins,{"found":20})
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"surveyed",0,true)
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"held",0,50)
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"carved",0,DropBalance.vein_carve_max)
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"seen",0,3)
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"since",1,DropBalance.vein_forms[1].limit - 1)
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"dry",0,Session.Veins.certain_within(0) - 1)
	if resting:
		preload("res://tests/component_fixture.gd").guardians(s.guardians,{"cooldown":GuardianBalance.cooldown_ticks - 1})
	else:
		preload("res://tests/component_fixture.gd").guardians(s.guardians,{"fight":GuardianBalance.fight_ticks - 1})
	return s

func _owned(s: Session) -> Array:
	return [s.guardians.beaten(), s.mining.floor_number(), s.mining.deepest(), s.mining.ores().duplicate(), s.refinery.stock().duplicate(), s.bastion.power(), s.mining.damage(), s.mining.levels().duplicate(), s.automata.cogs(),
		s.chests.count("rocks"), s.chests.count("caches"), s.chests.count("coffers"), s.geodes.count("rolls"), s.geodes.count("found"), s.geodes.count("opened"),
		s.lodes.count("held"), s.lodes.view().levels.duplicate(), s.kegs.count("stored"), s.kegs.count("thrown"),
		s.veins.count("rolls"), s.veins.count("found"), s.veins.view().surveyed.duplicate(), s.veins.view().held.duplicate(), s.veins.view().carved.duplicate(), s.veins.view().seen.duplicate()]

func _retuned() -> void:
	var saves: Array[String] = [Save.new().encode(_played(false), 1000), Save.new().encode(_played(true), 1000)]
	var owned: Array = []
	for text in saves:
		var first = Save.new().decode(text).get("session")
		check(first != null, "the save loads before any change")
		if first == null:
			return
		owned.append(_owned(first))
	check(owned[0][0] == 4 and owned[0][2] == 14 and owned[0][3][0] == 500, "the saves hold progress")
	var drops: Array = owned[0].slice(9)
	check(drops[2] == 7 and drops[5] == 40 and drops[6] == 77 and drops[7] == {"edge": 3, "satchel": 2} and drops[8] == 5 and drops[13][0] == 50 and drops[14][0] == 10, "the saves hold drop progress: %s" % [drops])
	for file in Overrides.FILES:
		for name in Overrides.tunables(file):
			var script: GDScript = Overrides.FILES[file]
			var usual: Variant = script.get(name)
			for changed in ([not usual] if usual is bool else [_halved(usual), usual * 2]):
				script.set(name, changed)
				for i in range(saves.size()):
					var what := "%s.%s at %s" % [file, name, changed]
					var loaded = Save.new().decode(saves[i]).get("session")
					check(loaded != null, what + ": the save is refused")
					if loaded == null:
						continue
					check(_owned(loaded) == owned[i], "%s: something owned changed: %s" % [what, _owned(loaded)])
					check(loaded.guardians.dealt() > 0 and loaded.guardians.remaining() > 0, what + ": the hurt guardian is not as it was")
					loaded.advance(300)
					check(Save.new().decode(Save.new().encode(loaded, 2000)).get("session") != null, what + ": its next save is refused")
				script.set(name, usual)

# Half, but never nothing: several of these are divided by.
func _halved(value: Variant) -> Variant:
	return maxi(1, value / 2) if value is int else value / 2.0
