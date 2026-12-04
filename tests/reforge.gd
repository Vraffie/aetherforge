extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Page = preload("res://ui/reforge_page.gd")
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
const Ladder = preload("res://domains/mining/ladder.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const AutomataBalance = preload("res://content/balance/automata.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")
const ProgressionBalance = preload("res://content/balance/progression.gd")
var failures: Array[String] = []

func check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)

func _init() -> void:
	_classified()
	_gate()
	_first_cycle()
	_preview_and_apply()
	_automaton_levels()
	_bonus()
	_heirlooms()
	_saves()
	_page()
	_heirloom_page()
	_great()
	_great_saves()
	_honest_preview()
	for failure in failures.slice(0, 10):
		print(failure)
	print(JSON.stringify({"suite": "reforge", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

# A run with something in every field a Reforge touches or keeps.
func played(deepest: int = 20):
	var s = Session.new()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":deepest})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":s.guardians.passed_by(deepest)})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"floor_number":deepest - 2})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"repeating":true})
	s.mining.reset_trial_nodes()
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"nodes",[0],0)
	preload("res://tests/component_fixture.gd").mining_edit(s.mining,"ores","fill",[40])
	preload("res://tests/component_fixture.gd").mining(s.mining,{"ore_fraction":55})
	preload("res://tests/component_fixture.gd").forge_fill(s.refinery,300)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"automation_unlocked":true})
	for id in ["pickaxe", "drill", "prospect", "edge", "seams", "bellows"]:
		s.buy(id, 5)
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[1],50)
	s.refine_all()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"auto_enabled":true})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"auto_ticks":1})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"respawn_ticks":3})
	preload("res://tests/component_fixture.gd").chests(s, "rocks", 130)
	preload("res://tests/component_fixture.gd").chests(s, "caches", 2)
	preload("res://tests/component_fixture.gd").chests(s, "coffers", 2)
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":77})
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"power":4})
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],26)
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"tier":2})
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"workshop",["force"],3)
	s.xp.restore(preload("res://domains/player_level.gd").total_for(deepest))
	s.apply_bonuses()
	return s

func script_fields(object) -> Array:
	var names: Array = []
	for property in object.get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			names.append(property.name)
	return names

# Unclassified fields fail here, so a new one needs a decision.
func _classified() -> void:
	var s = Session.new()
	for name in script_fields(s):
		var lists := int(name in Reforge.RESET.session) + int(name in Reforge.KEPT.session)
		check(lists == 1, "session field %s is classified once" % name)
	for id in s.mining.levels():
		check(int(id in Reforge.RESET.levels) + int(id in Reforge.KEPT.levels) == 1, "level %s is classified once" % id)
	for name in Reforge.RESET.session + Reforge.KEPT.session:
		check(name in script_fields(s), "no stale field " + name)

func _gate() -> void:
	var s = played(14)
	var offer: Dictionary = Reforge.preview(s)
	check(not offer.available and offer.temper_gain == 0, "locked below player level 15")
	var before: String = Save.new().encode(s, 1)
	check(not Reforge.apply(s, offer.revision) and Save.new().encode(s, 1) == before, "locked apply changes nothing")
	check(Reforge.temper_for(15, {}) == 8 and Reforge.temper_for(30, {}) == 22 and Reforge.temper_for(1, {}) == 0 and Reforge.temper_for(14, {}) == 0, "pay at the level gate and anchor")
	for deeper in range(16, 31):
		check(Reforge.temper_for(deeper, {}) >= Reforge.temper_for(deeper - 1, {}), "level %d never pays less" % deeper)
	check(Reforge.temper_for(15, {"quench": 1}) == 9 and Reforge.temper_for(24, {"quench": 1}) == 16 and Reforge.temper_for(30, {"quench": 10}) == 44 and Reforge.temper_for(14, {"quench": 10}) == 0, "Quench Stone raises the pay, rounded up")
	check(Reforge.temper_for(30, {"quench": 10}, {"anvil": 5}) == 55 and Reforge.temper_for(15, {}, {"anvil": 1}) == 9, "the Anvil adds to it")
	check(Reforge.most_per_reforge() == 7240, "largest single payment")
	check(Reforge.next_level(15, {}, {}) == 17 and Reforge.next_level(30, {}, {}) == 31 and Reforge.next_level(3, {}, {}) == 17, "the next player level that pays more")

# Exercise the same domain actions used by the UI from a fresh game.
# With a fixed Heirloom seed, a repeat run must produce the same saved state.
func first_cycle(batch: int) -> String:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":17})
	while s.mining.deepest() < PrestigeBalance.gate_level:
		for index in range(s.mining.nodes().size()):
			while s.mining.nodes()[index] > 0:
				s.strike(index)
		s.refine_all()
		s.challenge_guardian() # Refused until the next one is reached and ready.
		for tick in range(0, 60, batch):
			s.advance(mini(batch, 60 - tick))
		s.buy("pickaxe", 100)
	var locked := Reforge.preview(s)
	check(not locked.available and not Reforge.apply(s, locked.revision), "excavation alone cannot open the first Reforge")
	s.bastion.start()
	for tick in range(0, 600, batch):
		s.advance_bastion(mini(batch, 600 - tick))
	check(s.bastion.best()[0] == 1 and s.bastion.marks() == 1, "first defense wave clears and pays")
	s.bastion.retire()
	check(not Reforge.apply(s, locked.revision), "old locked preview cannot confirm an unlocked offer")
	check(Reforge.apply(s, Reforge.revision(s)), "first defense and excavation unlock Reforge")
	check(s.unlock_heirloom() == Heirlooms.FIRST and s.strike_damage() > 1, "first Temper improves the next dig")
	s.strike(0)
	return Save.new().encode(s, 100)

func _first_cycle() -> void:
	var first := first_cycle(60)
	check(first == first_cycle(7), "fresh first-cycle action sequence reproduces the same persistent state")
	var veteran = Session.new()
	preload("res://tests/component_fixture.gd").prestige(veteran.prestige,{"reforges":1})
	preload("res://tests/component_fixture.gd").mining(veteran.mining,{"deepest":PrestigeBalance.gate_level})
	veteran.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level))
	preload("res://tests/component_fixture.gd").guardians(veteran.guardians,{"beaten":veteran.guardians.passed_by(PrestigeBalance.gate_level)})
	check(Reforge.preview(veteran).available, "existing prestige players keep access")

func _preview_and_apply() -> void:
	var codec = Save.new()
	var s = played()
	var before: String = codec.encode(s, 1)
	var offer: Dictionary = Reforge.preview(s)
	check(codec.encode(s, 1) == before, "preview changes nothing")
	check(offer.available and offer.temper_gain == 10 and offer.reset == Reforge.RESET_TEXT and offer.kept == Reforge.KEPT_TEXT, "preview lists the offer")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":21})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(21))
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":s.guardians.passed_by(21)})
	var deeper: String = codec.encode(s, 1)
	check(not Reforge.apply(s, offer.revision) and codec.encode(s, 1) == deeper, "an old preview is refused")
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"temper":3})
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirlooms":{"maul": 2, "compass": 1}})
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":9})
	s.apply_bonuses()
	offer = Reforge.preview(s)
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],s.mining.ores()[0] + (9))
	var kept: Dictionary = {"levels": s.mining.levels().duplicate(), "marks": s.bastion.marks(), "power": s.bastion.power(), "best": s.bastion.best().duplicate(), "workshop": s.bastion.workshop().duplicate()}
	preload("res://tests/component_fixture.gd").automata(s.automata,{"targets":[[3]]})
	var chests = s.chests
	var bastion = s.bastion
	check(Reforge.apply(s, offer.revision), "applies with mining still running")
	check(not Reforge.apply(s, offer.revision), "cannot apply twice")
	var fresh = Session.new()
	check(s.mining.floor_number() == 1 and s.mining.deepest() == 1 and not s.mining.repeating() and s.mining.ores() == fresh.mining.ores() and s.mining.ore_fraction() == 0 and s.mining.nodes() == fresh.mining.nodes(), "mine starts over")
	check(s.refinery.stock() == fresh.refinery.stock() and s.refinery.batch_size() == 0 and s.refinery.remaining() == 0, "forge is empty")
	check(s.mining.damage() == 1 and s.mining.levels().drill == 0 and s.mining.levels().prospect == 0 and s.mining.auto_ticks() == 0 and s.mining.respawn_ticks() == 0, "upgrades start over")
	for id in Reforge.KEPT.levels:
		check(s.mining.levels()[id] == kept.levels[id] and s.mining.levels()[id] > 0, "keeps " + id)
	check(s.mining.auto_enabled() and s.mining.automation_unlocked(), "keeps automation")
	check(s.chests == chests and chests.count("rocks") == 130 and chests.count("caches") == 2 and chests.count("coffers") == 2, "keeps chests and sigils")
	check(s.bastion == bastion and bastion.marks() == kept.marks and bastion.power() == kept.power and bastion.best() == kept.best and bastion.workshop() == kept.workshop and bastion.tier() == 2, "keeps the Bastion")
	check(s.prestige.temper() == 14 and s.prestige.reforges() == 1, "pays Temper on top of what is held")
	check(s.prestige.heirlooms() == {"maul": 2, "compass": 1} and s.prestige.heirloom_seed() == 9 and s.mining.ore_percent() == 110 * (100 + 10 * s.mining.levels().seams) / 100, "keeps Heirlooms and what they do")
	check(s.automata.targets().is_empty(), "automatons forget the old floor")
	check(s.refinery.duration() == 60 - 10 * chests.rank("ember") - 2 * s.mining.levels().bellows, "kept bonuses apply to the new forge")
	check(s.cap("edge") == 3 and s.mining.levels().edge == 5 and s.buy("edge") == 0, "kept levels stay above the depth cap")

# Automatons, Cogs and shells are always kept. Their upgrade levels are kept or
# start over, as the balance setting says, and the preview says which.
func _automaton_levels() -> void:
	var usual := AutomataBalance.levels_reset_on_reforge
	for resets in [false, true]:
		AutomataBalance.levels_reset_on_reforge = resets
		var s = played()
		preload("res://tests/component_fixture.gd").automata(s.automata,{"cogs":100000})
		check(s.automata.buy_automaton() and s.automata.buy_shell("hauler") and s.automata.wear(0, "hauler"), "an automaton with a shell")
		for id in AutomataBalance.tracks:
			check(s.automata.buy_upgrade(id), "bought " + id)
		var cogs: int = s.automata.cogs()
		var offer: Dictionary = Reforge.preview(s)
		check(offer.reset.has("Automaton Power, Speed and Reach levels") == resets and offer.kept.has(Reforge.CREW_KEPT) != resets and offer.kept.has("Automatons, Cogs and shells") == resets, "the lists match the setting %s: %s" % [resets, offer.kept])
		check(Reforge.apply(s, offer.revision), "reforges")
		var level := 0 if resets else 1
		for id in AutomataBalance.tracks:
			check(s.automata.level(id) == level, "%s after a Reforge with the setting %s" % [id, resets])
		check(s.automata.count() == 1 and s.automata.cogs() == cogs and s.automata.shells() == ["hauler"] and s.automata.worn() == ["hauler"], "keeps the automaton, Cogs and shell")
		check(Save.new().decode(Save.new().encode(s, 1)).get("session") != null, "the save loads")
	AutomataBalance.levels_reset_on_reforge = usual

func _bonus() -> void:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"temper":20})
	s.apply_bonuses()
	check(s.strike_damage() == 1 and s.mining.ore_percent() == 100, "unspent Temper gives nothing")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":10})
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"levels",["edge"],5)
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"levels",["seams"],5)
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirlooms":{"maul": 4, "compass": 10}})
	s.apply_bonuses()
	check(s.strike_damage() == 24 and s.mining.ore_percent() == 300, "maul and compass multiply the Workshop")
	s = Session.new()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":10})
	check(s.automaton_damage(0) == 2, "automaton share of the pickaxe")
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirlooms":{"maul": 1, "spring": 5}})
	check(s.strike_damage() == 12 and s.automaton_damage(0) == 4, "spring raises automaton damage")
	s = Session.new()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirlooms":{"maul": 1, "coal": 10, "pulse": 5}})
	s.apply_bonuses()
	check(s.refinery.duration() == 36 and s.respawn_delay() == 10, "coal and pulse shorten waits")
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirlooms":{"maul": 1, "pulse": 1}})
	check(s.respawn_delay() == 18, "one pulse level")
	var plain := _cogs_after_one_swing({})
	var richer := _cogs_after_one_swing({"maul": 1, "ledger": 10})
	check(plain > 0 and richer == plain * 2, "ledger raises Cogs")

func _cogs_after_one_swing(heirlooms: Dictionary) -> int:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirlooms":heirlooms})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":100000})
	preload("res://tests/component_fixture.gd").automata(s.automata,{"cogs":0})
	preload("res://tests/component_fixture.gd").automata(s.automata,{"count":1})
	preload("res://tests/component_fixture.gd").automata(s.automata,{"worn":[""]})
	for tick in range(200):
		if s.automata.swings() > 0:
			break
		s.advance(1)
	return s.automata.cogs()

func _heirlooms() -> void:
	var s = Session.new()
	check(s.unlock_heirloom() == "" and s.prestige.heirlooms().is_empty(), "no Temper, no unlock")
	check(not s.upgrade_heirloom("maul") and not s.upgrade_heirloom("nope"), "nothing to raise yet")
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"temper":100000})
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":7})
	var order: Array[String] = []
	for i in range(PrestigeBalance.heirlooms.size()):
		check(Heirlooms.unlock_price(s.prestige.heirlooms()) == 1 << i, "unlock %d costs double the one before" % i)
		var expected := Heirlooms.next_pick(s.prestige.heirlooms(), 7)
		var held: int = s.prestige.temper()
		var id: String = s.unlock_heirloom()
		check(id == expected and held - s.prestige.temper() == 1 << i and s.prestige.heirlooms().get(id, 0) == 1, "unlock %d gives level 1" % i)
		order.append(id)
	check(order[0] == Heirlooms.FIRST and s.prestige.heirlooms().size() == PrestigeBalance.heirlooms.size(), "maul first, then every other once")
	check(Heirlooms.unlock_price(s.prestige.heirlooms()) == -1 and s.unlock_heirloom() == "", "nothing left to unlock")
	var again = Session.new()
	preload("res://tests/component_fixture.gd").prestige(again.prestige,{"temper":100000})
	preload("res://tests/component_fixture.gd").prestige(again.prestige,{"heirloom_seed":7})
	for id in order:
		check(again.unlock_heirloom() == id, "same seed, same order")
	var seconds: Dictionary = {}
	for seed_value in range(1, 201):
		seconds[Heirlooms.next_pick({"maul": 1}, seed_value)] = true
		check(Heirlooms.next_pick({}, seed_value) == "maul", "first is fixed")
	check(seconds.size() == PrestigeBalance.heirlooms.size() - 1 and not seconds.has("maul"), "every other one can come second")
	var prices: Array[int] = []
	for from in range(1, 6):
		prices.append(Heirlooms.price_at("maul", from))
	check(prices == ([2, 2, 3, 3, 4] as Array[int]), "level prices climb")
	var before: int = s.prestige.temper()
	check(s.upgrade_heirloom("maul") and s.prestige.heirlooms().maul == 2 and before - s.prestige.temper() == 2, "raise a level")
	while s.upgrade_heirloom("pulse"):
		pass
	check(s.prestige.heirlooms().pulse == 5 and Heirlooms.upgrade_price(s.prestige.heirlooms(), "pulse") == -1, "stops at the top level")
	check(Heirlooms.spent(s.prestige.heirlooms()) == 100000 - s.prestige.temper(), "spent matches what was paid")
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"temper":0})
	check(not s.upgrade_heirloom("maul") and s.prestige.heirlooms().maul == 2 and s.prestige.temper() == 0, "cannot go below zero")

func _saves() -> void:
	var codec = Save.new()
	var s = played()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":11})
	Reforge.apply(s, Reforge.revision(s))
	s.unlock_heirloom()
	s.upgrade_heirloom("maul")
	s.unlock_heirloom()
	check(s.prestige.temper() == 5 and s.prestige.heirlooms().size() == 2 and s.prestige.heirlooms().maul == 2, "spent 5 of 10 Temper")
	var raw: String = codec.encode(s, 100)
	var loaded: Dictionary = codec.decode(raw)
	check(not loaded.is_empty() and codec.encode(loaded.session, 100) == raw, "reforged run reloads")
	if not loaded.is_empty():
		var back = loaded.session
		check(back.prestige.temper() == 5 and back.prestige.heirlooms() == s.prestige.heirlooms() and back.prestige.heirloom_seed() == 11 and typeof(back.prestige.heirlooms().maul) == TYPE_INT, "Temper and Heirlooms restored")
		check(back.strike_damage() == s.strike_damage() and back.mining.ore_percent() == s.mining.ore_percent() and back.refinery.duration() == s.refinery.duration(), "effects restored")
	var data: Dictionary = JSON.parse_string(raw)
	for broken in [["temper", -1], ["temper", 1.5], ["temper", "1"], ["reforges", "-1"], ["reforges", 1], ["heirlooms", []], ["heirlooms", {"compass": 1}], ["heirlooms", {"maul": 0}], ["heirlooms", {"maul": 1.5}], ["heirlooms", {"maul": 1, "nope": 1}], ["heirloom_seed", -1], ["heirloom_seed", 1.5]]:
		var copy := data.duplicate(true)
		copy[broken[0]] = broken[1]
		check(codec.decode(JSON.stringify(copy)).is_empty(), "rejects bad %s %s" % broken)
	# More than these Reforges could pay at today's rates is not damage.
	for odd in [["temper", Reforge.most_per_reforge() * 5], ["reforges", "0"], ["heirlooms", {"maul": 21}]]:
		var copy := data.duplicate(true)
		copy[odd[0]] = odd[1]
		check(not codec.decode(JSON.stringify(copy)).is_empty(), "loads %s %s" % odd)
	for key in ["temper", "heirlooms", "heirloom_seed", "reforges"]:
		var missing := data.duplicate(true)
		missing.erase(key)
		check(codec.decode(JSON.stringify(missing)).is_empty(), "version 6 needs " + key)
	_older_saves(codec, data)

# Version 5 held Heat, which becomes the same amount of unspent Temper.
func _older_saves(codec, data: Dictionary) -> void:
	var fifth := data.duplicate(true)
	for key in ["temper", "heirlooms", "heirloom_seed"]:
		fifth.erase(key)
	fifth.version = 5
	fifth.nodes = fifth.nodes.map(func(text): return int(text)) # Numbers before version 7.
	fifth.heat = 44
	fifth.reforges = "3"
	var migrated: Dictionary = codec.decode(JSON.stringify(fifth))
	check(not migrated.is_empty() and migrated.session.prestige.temper() == 44 and migrated.session.prestige.reforges() == 3 and migrated.session.prestige.heirlooms().is_empty(), "44 Heat becomes 44 Temper")
	for broken in [["heat", -1], ["heat", 49], ["heat", 2], ["heat", 1.5]]:
		var copy := fifth.duplicate(true)
		copy[broken[0]] = broken[1]
		check(codec.decode(JSON.stringify(copy)).is_empty(), "rejects bad version 5 %s %s" % broken)
	var no_heat := fifth.duplicate(true)
	no_heat.erase("heat")
	check(codec.decode(JSON.stringify(no_heat)).is_empty(), "version 5 needs heat")
	var fourth := no_heat.duplicate(true)
	fourth.erase("reforges")
	fourth.version = 4
	var oldest: Dictionary = codec.decode(JSON.stringify(fourth))
	check(not oldest.is_empty() and oldest.session.prestige.temper() == 0 and oldest.session.prestige.reforges() == 0, "version 4 loads with no Temper")
	if not migrated.is_empty() and not oldest.is_empty():
		check(migrated.session.strike_damage() == oldest.session.strike_damage() and migrated.session.mining.ore_percent() == oldest.session.mining.ore_percent(), "44 Temper adds no bonus until spent")

func _great() -> void:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"temper":1000})
	check(not s.buy_great_heirloom("anvil") and s.prestige.temper() == 1000, "locked before the Deep Colossus")
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":7})
	check(not s.buy_great_heirloom("anvil") and Ladder.goal(s, Heirlooms.GREAT_GATE) == "Beat the Deep Colossus on floor 24", "one guardian short")
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":8})
	s.apply_bonuses()
	check(not s.buy_great_heirloom("maul") and not s.buy_great_heirloom("nope"), "only Great Heirlooms")
	var armour: int = s.guardians.armour()
	var vein: int = s.veins.threshold(0)
	check(s.buy_great_heirloom("wedge") and s.prestige.temper() == 984 and s.guardians.armour() == armour - 2, "the Wedge cuts armour")
	check(s.buy_great_heirloom("dowser") and s.prestige.temper() == 972 and vein == 666 and s.veins.threshold(0) == 733, "the Dowser raises the vein chance")
	check(Save.offline_limit(s) == ProgressionBalance.offline_seconds, "the base without the Lantern")
	check(s.buy_great_heirloom("lantern") and Save.offline_limit(s) == ProgressionBalance.offline_seconds + 1800, "half an hour more")
	check(s.buy_great_heirloom("lantern") and not s.buy_great_heirloom("lantern") and s.prestige.temper() == 972 - 50 and Save.offline_limit(s) == ProgressionBalance.offline_seconds + 3600, "an hour at the top")
	for project in ["shift", "lamps", "watch"]:
		preload("res://tests/component_fixture.gd").research_done(s.research,[project])
	check(Save.offline_limit(s) == 16 * 3600 and ProgressionBalance.offline_seconds_most == 16 * 3600, "research and the Lantern reach sixteen hours")
	var before: int = Reforge.temper_for(24, s.prestige.heirlooms(), s.prestige.great_heirlooms())
	check(s.buy_great_heirloom("anvil") and Reforge.temper_for(24, s.prestige.heirlooms(), s.prestige.great_heirlooms()) > before, "the Anvil raises Temper pay")
	check(Heirlooms.great_spent(s.prestige.great_heirlooms()) == 1000 - s.prestige.temper() and Heirlooms.spent(s.prestige.heirlooms()) == 0, "spent matches what was paid")
	while s.buy_great_heirloom("anvil"):
		pass
	check(s.prestige.great_heirlooms().anvil == 5 and Heirlooms.great_price(s.prestige.great_heirlooms(), "anvil") == -1, "stops at the top level")
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"temper":0})
	check(not s.buy_great_heirloom("wedge") and s.prestige.great_heirlooms().wedge == 1, "cannot go below zero")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":24})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(24))
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	var held: Dictionary = s.prestige.great_heirlooms().duplicate()
	check(Reforge.apply(s, Reforge.revision(s)) and s.prestige.great_heirlooms() == held and s.guardians.armour() == Guardians.armour_of(8) - 2 and s.veins.count("charm") == 10, "a Reforge keeps them")

func _great_saves() -> void:
	var codec = Save.new()
	var s = played(24)
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":11})
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"reforges":9})
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"temper":100})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":8})
	check(s.buy_great_heirloom("anvil") and s.buy_great_heirloom("dowser"), "bought")
	var raw: String = codec.encode(s, 100)
	var loaded: Dictionary = codec.decode(raw)
	check(not loaded.is_empty() and codec.encode(loaded.session, 100) == raw, "Great Heirlooms reload")
	if not loaded.is_empty():
		check(loaded.session.prestige.great_heirlooms() == s.prestige.great_heirlooms() and typeof(loaded.session.prestige.great_heirlooms().anvil) == TYPE_INT and loaded.session.veins.count("charm") == 10, "and work")
	var data: Dictionary = JSON.parse_string(raw)
	var older := data.duplicate(true)
	older.erase("great_heirlooms")
	older.erase("temper_paid")
	var plain: Dictionary = codec.decode(JSON.stringify(older))
	check(not plain.is_empty() and plain.session.prestige.great_heirlooms().is_empty() and plain.session.prestige.temper() == s.prestige.temper(), "a save without them loads")
	for bad in [[], 7, "x", {"nope": 1}, {"anvil": 0}, {"anvil": 1.5}, {"anvil": "1"}]:
		var copy := data.duplicate(true)
		copy.great_heirlooms = bad
		var kept: Dictionary = codec.decode(JSON.stringify(copy))
		check(not kept.is_empty() and kept.session.prestige.great_heirlooms().is_empty() and kept.session.prestige.temper() == s.prestige.temper() + Heirlooms.great_spent(s.prestige.great_heirlooms()), "left out and refunded, not refused: %s" % [bad])
	var mixed := data.duplicate(true)
	mixed.great_heirlooms = {"anvil": 1, "wedge": -3}
	var some: Dictionary = codec.decode(JSON.stringify(mixed))
	check(not some.is_empty() and some.session.prestige.great_heirlooms() == {"anvil": 1}, "the good ones stay")
	var rich := data.duplicate(true)
	rich.reforges = "1"
	rich.great_heirlooms = {"anvil": 5, "wedge": 5, "dowser": 5, "lantern": 2}
	var trimmed: Dictionary = codec.decode(JSON.stringify(rich))
	check(not trimmed.is_empty() and trimmed.session.prestige.great_heirlooms() == {"anvil": 5, "wedge": 5, "dowser": 5, "lantern": 2}, "what is owned is kept, whatever the Reforges paid")
	# A save made when a Reforge paid less keeps everything it holds.
	var thrifty := data.duplicate(true)
	thrifty.erase("great_heirlooms")
	thrifty.erase("temper_paid")
	thrifty.reforges = "40"
	thrifty.temper = 3
	thrifty.heirlooms = {"maul": 3, "compass": 2}
	var kept_all: Dictionary = codec.decode(JSON.stringify(thrifty))
	check(not kept_all.is_empty() and kept_all.session.prestige.heirlooms() == {"maul": 3, "compass": 2}, "less Temper than one per Reforge loads too")
	thrifty.reforges = "12"
	kept_all = codec.decode(JSON.stringify(thrifty))
	check(not kept_all.is_empty() and kept_all.session.prestige.temper() == 3 and kept_all.session.prestige.heirlooms() == {"maul": 3, "compass": 2}, "an older save keeps what it has")

func _honest_preview() -> void:
	var s = played(20)
	var offer: Dictionary = Reforge.preview(s)
	check(offer.level_pay == 10 and offer.bonus_percent == 0 and offer.next_level == 21 and offer.next_gain == 11, "how the pay is made up")
	check(offer.buys[0] == "Unlock Founder's Maul, +15% pickaxe damage (1 Temper)", "names what the Temper buys: %s" % [offer.buys])
	check(offer.losing.contains("deepest floor 20") and offer.losing.contains("%d Gold" % s.market.balance()), "names what is lost now")
	var page = Page.new()
	page.show_state(s)
	check(page.offer_label.text.contains("+10 Temper") and page.offer_label.text.contains("Level 21 would pay 11"), page.offer_label.text)
	check(page.buys_label.text.contains("any one of these") and page.losing_label.text == offer.losing, "shows both")
	var words: String = page.offer_label.text + page.buys_label.text + page.losing_label.text
	check(not words.to_lower().contains("multiplier"), "no total multiplier")
	check(page.great_rows.size() == PrestigeBalance.great_heirlooms.size() and page.great_rows.anvil.buy.disabled and page.great_rows.anvil.buy.text == "Locked" and page.great_rows.anvil.effect.text.contains("Beat the Deep Colossus"), "locked with its goal")
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":8})
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"temper":30})
	page.show_state(s)
	var asked: Array[String] = []
	page.great_requested.connect(func(id: String): asked.append(id))
	check(not page.great_rows.anvil.buy.disabled and page.great_rows.anvil.buy.text.contains("24 Temper") and page.great_rows.lantern.effect.text.contains("%d h 0 min" % (ProgressionBalance.offline_seconds / 3600)), "open once beaten")
	page.great_rows.anvil.buy.pressed.emit()
	check(asked == (["anvil"] as Array[String]), "asks for it")
	page.free()

func _page() -> void:
	var page = Page.new()
	var seen: Array[String] = []
	page.reforge_requested.connect(func(revision: String): seen.append(revision))
	var s = played(14)
	page.show_state(s)
	check(page.start_button.disabled, "button locked below the gate")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":15})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(15))
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":s.guardians.passed_by(15)})
	page.show_state(s)
	page.start_button.pressed.emit()
	check(seen.is_empty() and page.confirm_button.visible and not page.start_button.visible, "first press only asks")
	page.cancel_button.pressed.emit()
	check(seen.is_empty() and page.start_button.visible, "cancel backs out")
	page.start_button.pressed.emit()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":16})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(16))
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":s.guardians.passed_by(16)})
	page.show_state(s)
	check(page.start_button.visible and page.notice_label.text != "", "changed offer asks again")
	page.start_button.pressed.emit()
	page.confirm_button.pressed.emit()
	check(seen == [Reforge.revision(s)], "confirm sends the offer shown")
	page.free()

func _heirloom_page() -> void:
	var page = Page.new()
	var unlocks: Array[bool] = []
	var raised: Array[String] = []
	page.unlock_requested.connect(func(): unlocks.append(true))
	page.upgrade_requested.connect(func(id: String): raised.append(id))
	var s = played(15)
	page.show_state(s)
	check(page.reforge_view.visible and not page.heirloom_view.visible, "opens on Reforge")
	page.start_button.pressed.emit()
	page.heirloom_tab.pressed.emit()
	check(page.heirloom_view.visible and not page.reforge_view.visible and page.armed == "", "switching views drops the confirmation")
	check(page.unlock_button.disabled and page.unlock_button.text.contains("1 Temper") and page.odds_label.text.contains("Founder's Maul"), "first unlock is announced")
	check(page.rows.size() == PrestigeBalance.heirlooms.size() and page.rows.maul.buy.disabled and page.rows.maul.title.text.contains("locked"), "locked rows are listed")
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"temper":10})
	page.show_state(s)
	check(not page.unlock_button.disabled and page.held_label.text.contains("10 Temper"), "can unlock")
	page.unlock_button.pressed.emit()
	check(unlocks.size() == 1, "unlock is asked for")
	page.announce(s.unlock_heirloom())
	page.show_state(s)
	check(page.news_label.visible and page.news_label.text.contains("Founder's Maul"), "says what was unlocked")
	check(page.odds_label.text.contains("1 in 6"), "odds are shown")
	check(not page.rows.maul.buy.disabled and page.rows.maul.buy.text.contains("2 Temper") and page.rows.maul.effect.text.contains("+15%") and page.rows.maul.effect.text.contains("+30%"), "row shows price, now and next")
	page.rows.maul.buy.pressed.emit()
	check(raised == (["maul"] as Array[String]), "raise is asked for")
	page.free()
