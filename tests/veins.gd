extends SceneTree
# Veins: finding them, the six forms and their limits, surveys, carvings and saves.
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Veins = preload("res://components/veins/component.gd")
const VeinContent=preload("res://content/veins.gd")
const Materials = preload("res://content/materials.gd")
const DropBalance = preload("res://content/balance/drops.gd")

var failures: int = 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print(what)

func surveying(kinds: Array) -> Session:
	var s := Session.new()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":77})
	for kind in kinds:
		preload("res://tests/component_fixture.gd").vein_value(s.veins,"surveyed",kind,true)
	return s

# Breaks the rock in `slot` once and puts it back.
func break_rock(s: Session, slot: int) -> void:
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"nodes",[slot],1)
	s.strike(slot)

func round_trip(s: Session) -> Session:
	var codec := Save.new()
	return codec.decode(codec.encode(s, 0)).session

func _initialize() -> void:
	_rules()
	_finding()
	_forms()
	_surveys()
	_carving()
	_keeping()
	print(JSON.stringify({"suite": "veins", "passed": failures == 0}))
	quit(0 if failures == 0 else 1)

func _rules() -> void:
	check(DropBalance.vein_kinds.size() == Materials.ITEMS and VeinContent.versions() == 84, "one kind per ore and alloy, 84 versions")
	var total := 0
	for form in range(DropBalance.vein_forms.size()):
		total += DropBalance.vein_forms[form].permille
		if form > 0:
			check(DropBalance.vein_forms[form].pays > DropBalance.vein_forms[form - 1].pays and DropBalance.vein_forms[form].limit > DropBalance.vein_forms[form - 1].limit, "richer forms pay more and wait longer")
	check(total == 1000, "the form chances add up")
	for kind in range(DropBalance.vein_kinds.size()):
		check(VeinContent.EFFECTS.has(DropBalance.vein_kinds[kind].effect) and VeinContent.title(kind).ends_with(" vein"), "kind %d is described" % kind)
		check(VeinContent.tiers(kind).size() == (1 if kind < Materials.BARS else 2), "kind %d has its floors" % kind)

func _finding() -> void:
	var s := surveying([])
	for i in range(100):
		break_rock(s, 0)
	check(s.veins.count("rolls") == 0 and s.veins.count("found") == 0, "nothing is found before a survey")
	s = surveying([0])
	var longest := 0
	for i in range(3000):
		longest = maxi(longest, s.veins.value("dry",0) + 1)
		s.veins.collect(77, 0)
	check(s.veins.count("found") > 150 and s.veins.count("found") < 300, "about one rock in fifteen: %d" % s.veins.count("found"))
	check(longest <= VeinContent.certain_within(0), "never longer than the limit: %d" % longest)
	var rolls: int = s.veins.count("rolls")
	s.veins.collect(77, 1)
	check(s.veins.count("rolls") == rolls and s.veins.value("held",1) == 0, "floors without a surveyed kind roll nothing")
	# The certain find, whatever the roll says.
	s = surveying([9])
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"dry",9,VeinContent.certain_within(9) - 1)
	s.veins.collect(77, 9)
	check(s.veins.count("found") == 1 and s.veins.value("dry",9) == 0, "the last rock of the wait always pays")
	s = surveying([10])
	for i in range(1000):
		s.veins.collect(77, i % 3)
	check(s.veins.value("held",10) > 0 and s.veins.value("held",0) == 0 and s.veins.count("rolls") == 667, "an alloy vein turns up on both parts' floors only")
	s = surveying([0])
	for i in range(200):
		break_rock(s, i % 20)
	check(s.veins.count("found") > 0 and s.veins.value("held",0) >= s.veins.count("found"), "breaking rocks finds veins")
	var loaded := round_trip(s)
	check(loaded.veins.encode() == s.veins.encode(), "veins are saved")
	for i in range(300):
		break_rock(s, i % 20)
		break_rock(loaded, i % 20)
	check(loaded.veins.encode() == s.veins.encode(), "loading changes no result")
	var one := surveying([0])
	var two := surveying([0])
	for each in [one, two]:
		preload("res://tests/component_fixture.gd").mining(each.mining,{"automation_unlocked":true})
		preload("res://tests/component_fixture.gd").mining(each.mining,{"auto_enabled":true})
		preload("res://tests/component_fixture.gd").mining(each.mining,{"damage":8})
	one.advance(1200)
	two.advance(600)
	two = round_trip(two)
	two.advance(600)
	check(one.veins.count("found") > 0 and one.veins.encode() == two.veins.encode(), "time away finds the same veins")

func _forms() -> void:
	var s := surveying([0])
	var waits: Array[int] = [0, 0, 0, 0, 0, 0]
	var worst: Array[int] = [0, 0, 0, 0, 0, 0]
	var counts: Array[int] = [0, 0, 0, 0, 0, 0]
	while s.veins.count("found") < 4500:
		var before: int = s.veins.count("found")
		s.veins.collect(77, 0)
		if s.veins.count("found") == before:
			continue
		var news: Array = s.veins.take_news()
		var form: int = news[1]
		counts[form] += 1
		for each in range(1, 6):
			waits[each] += 1
			worst[each] = maxi(worst[each], waits[each])
			if form >= each:
				waits[each] = 0
	for form in range(1, 6):
		check(worst[form] <= DropBalance.vein_forms[form].limit, "form %d within its limit: %d" % [form, worst[form]])
	check(counts.all(func(count: int) -> bool: return count > 0), "every form turns up: %s" % str(counts))
	check(counts[0] > counts[1] and counts[1] > counts[2] and counts[2] > counts[3], "richer forms are rarer: %s" % str(counts))
	check(s.veins.found_versions(0) == 6 and s.veins.found_versions() == 6, "each version counts once")
	check(s.veins.yield_percent() == 106, "each version adds 1% to yield")
	# A form that is due is given.
	s = surveying([0])
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"since",5,DropBalance.vein_forms[5].limit - 1)
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"dry",0,VeinContent.certain_within(0) - 1)
	s.veins.collect(77, 0)
	var due: Array = s.veins.take_news()
	check(due == [0, 5, 505, true], "the richest form when it is due: %s" % str(due))
	check(s.veins.value("held",0) == 505 and s.veins.view().since == [0, 0, 0, 0, 0, 0], "it pays and every wait starts over")
	check(s.veins.take_news().is_empty(), "a find is told once")
	# Hundredths are carried.
	s = surveying([0])
	while s.veins.count("found") < 1:
		s.veins.collect(77, 0)
	var form: int = s.veins.take_news()[1]
	check(s.veins.value("held",0) * 100 + s.veins.value("fraction",0) == DropBalance.vein_forms[form].pays * 101, "part of a vein is carried over")

func _surveys() -> void:
	var s := Session.new()
	check(not s.survey_vein(0) and not s.survey_vein(99) and not s.survey_vein(-1), "no bars, no survey")
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,0,5)
	check(s.survey_vein(0) and s.refinery.stock()[0] == 0 and s.veins.value("surveyed",0), "the first survey takes bars only")
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,0,5)
	check(not s.survey_vein(0) and s.refinery.stock()[0] == 5, "a kind is surveyed once")
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,1,10)
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"held",0,15)
	check(not s.survey_vein(1) and s.refinery.stock()[1] == 10, "its floors must have been reached")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":4})
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"held",0,14)
	check(not s.survey_vein(1), "veins of the ore before are needed")
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"held",0,20)
	check(s.survey_vein(1) and s.veins.value("held",0) == 5 and s.refinery.stock()[1] == 0, "the next survey takes both")
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,10,2)
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"held",0,10)
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"held",1,10)
	check(s.survey_vein(10) and s.veins.value("held",0) == 0 and s.veins.value("held",1) == 0 and s.refinery.stock()[10] == 0, "an alloy survey takes both parts")
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,11,2)
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"held",3,10)
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"held",4,10)
	check(not s.survey_vein(11), "an alloy needs both parts surveyed")

func _carving() -> void:
	var s := surveying([])
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"held",0,1000)
	check(not s.carve_vein(0), "carving needs a survey")
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"surveyed",0,true)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":100})
	var before: int = s.strike_damage()
	check(s.carve_vein(0) and s.veins.value("held",0) == 990 and s.veins.value("carved",0) == 1, "the first carving costs ten")
	check(s.carve_vein(0) and s.veins.value("held",0) == 970, "the next costs twenty")
	check(s.strike_damage() == (before * 106 + 99) / 100, "pickaxe damage")
	while s.carve_vein(0):
		pass
	check(s.veins.value("carved",0) == DropBalance.vein_carve_max and s.veins.value("held",0) == 450, "carving stops at its limit")

	s = surveying([])
	var ore: int = s.mining.ore_percent()
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"carved",1,10)
	s.apply_bonuses()
	check(s.mining.ore_percent() == ore * 130 / 100, "ore")

	var plain := surveying([])
	s = surveying([])
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"carved",2,10)
	break_rock(plain, 0)
	break_rock(s, 0)
	check(s.xp.total() == plain.xp.total() * 130 / 100 and s.xp.total() > plain.xp.total(), "XP: %d and %d" % [s.xp.total(), plain.xp.total()])

	plain = surveying([])
	s = surveying([])
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"carved",3,10)
	for each in [plain, s]:
		preload("res://tests/component_fixture.gd").automata(each.automata,{"count":1})
		preload("res://tests/component_fixture.gd").automata(each.automata,{"worn":[""]})
		preload("res://tests/component_fixture.gd").mining(each.mining,{"damage":1000})
		each.advance(1200)
	check(s.automata.cogs() > plain.automata.cogs(), "Cogs: %d and %d" % [s.automata.cogs(), plain.automata.cogs()])

	s = surveying([])
	preload("res://tests/component_fixture.gd").automata(s.automata,{"count":1})
	preload("res://tests/component_fixture.gd").automata(s.automata,{"worn":[""]})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":100})
	var crew: int = s.automaton_damage(0)
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"carved",4,10)
	check(s.automaton_damage(0) == (crew * 130 + 99) / 100, "automaton damage")

	s = surveying([])
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],1000)
	var gold: int = s.market.quote(s, 0, 100)[1]
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"carved",5,10)
	check(s.market.quote(s, 0, 100)[1] == gold * 130 / 100, "Gold from sales")

	s = surveying([])
	check(s.veins.threshold(0) == 666, "one in fifteen")
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"carved",6,10)
	check(s.veins.threshold(0) == 933, "vein chance")
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"carved",7,10)
	check(s.veins.yield_percent() == 150, "vein yield")

func _keeping() -> void:
	var s := surveying([0, 1, 10])
	for i in range(400):
		break_rock(s, i % 20)
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"carved",0,3)
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"held",1,9223372036854775807)
	var loaded := round_trip(s)
	check(loaded.veins.encode() == s.veins.encode(), "large amounts survive saving")
	check(loaded.strike_damage() == s.strike_damage(), "carvings apply after loading")
	var empty: Dictionary = Veins.new().encode()
	var bad := Veins.new()
	bad.restore(null)
	bad.restore({"rolls": -1, "found": 1.5, "since": [1], "dry": "none", "held": []})
	check(bad.encode() == empty, "missing and wrong shapes are left out")
	var wrong := {"rolls": "3", "found": -2}
	var values := {"since": -1, "dry": 1.5, "surveyed": 1, "held": "-4", "carved": -1, "seen": 64, "fraction": 100}
	for key in values:
		var list: Array = []
		list.resize(DropBalance.vein_forms.size() if key == "since" else DropBalance.vein_kinds.size())
		list.fill(values[key])
		wrong[key] = list
	bad.restore(wrong)
	check(bad.encode() == empty, "bad values are left out")
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":20})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(20))
	var kept: Dictionary = s.veins.encode()
	check(Reforge.apply(s, Reforge.preview(s).revision), "reforge")
	check(s.veins.encode() == kept, "veins are kept through a Reforge")
