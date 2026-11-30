extends SceneTree
# The venture engine: finds, slots, shards, bonuses, saving and its screens.
const Session = preload("res://domains/excavation_session.gd")
const Codec = preload("res://persistence/excavation_save.gd")
const Content = preload("res://content/ventures.gd")
const Ventures = preload("res://domains/ventures/ventures.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Screens = preload("res://domains/screens.gd")
var passed: int = 0
var failed: int = 0

func check(ok: bool, name: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: " + name)

func _initialize() -> void:
	_tables()
	_finds()
	_slots_and_shards()
	_effects()
	_saving()
	_pages()
	print(JSON.stringify({"suite": "ventures", "passed": failed == 0, "checks": passed + failed, "failed": failed}))
	quit(0 if failed == 0 else 1)

func _tables() -> void:
	var seen: Dictionary = {}
	for group in Content.GROUPS:
		check(Content.SCREENS.has(group.screen) and Screens.IDS.has(group.screen), "%s has a screen" % group.id)
		check(group.percent > 0 and group.percent <= 100 and group.limit >= 1, "%s odds" % group.id)
		check(group.items.size() > 0 and group.items.size() <= 100, "%s size" % group.id)
		for source in group.sources:
			check(Content.SOURCES.has(source), "%s source %s" % [group.id, source])
		for entry in group.items:
			check(not seen.has(entry.id) and Content.EFFECTS.has(entry.effect) and entry.step > 0, "%s item" % entry.id)
			seen[entry.id] = true

func _group(id: String) -> Dictionary:
	for group in Content.GROUPS:
		if group.id == id:
			return group
	return {}

func _finds() -> void:
	var s = Session.new()
	s.heirloom_seed = 5
	var cards := _group("cards")
	var longest := 0
	var since := 0
	for i in range(3000):
		var before: int = s.ventures.found.get("cards", 0)
		s.ventures.event(s, "rock")
		since += 1
		if s.ventures.found.get("cards", 0) > before:
			longest = maxi(longest, since)
			since = 0
	check(longest > 0 and longest <= cards.limit, "a find is certain within the limit (%d)" % longest)
	check(cards.items.all(func(entry: Dictionary): return s.ventures.level(entry.id) == entry.max), "every card reaches its top")
	check(s.ventures.held("shards") > 0, "copies past the top pay shards")
	check(s.ventures.count("rock") == 3000, "events are counted")
	var first = Session.new()
	first.heirloom_seed = 5
	first.ventures.event(first, "guardian")
	check(first.ventures.owned.size() == 1, "a guardian gives a relic")
	for i in range(2):
		first.ventures.event(first, "guardian")
	check(first.ventures.owned.size() == 3, "missing items come first")
	var twin = Session.new()
	twin.heirloom_seed = 5
	for i in range(3):
		twin.ventures.event(twin, "guardian")
	check(twin.ventures.owned == first.ventures.owned, "the same seed finds the same")

func _slots_and_shards() -> void:
	var s = Session.new()
	var v = s.ventures
	check(not v.equip(s, "card_pickman"), "an unfound card cannot be equipped")
	for id in ["card_pickman", "card_hauler", "card_scholar", "relic_seal"]:
		v.owned[id] = 1
	check(v.equip(s, "card_pickman") and v.equip(s, "card_hauler"), "two slots fill")
	check(not v.equip(s, "card_scholar"), "no third card")
	check(not v.equip(s, "relic_seal"), "a passive item takes no slot")
	check(v.equip(s, "card_hauler") and v.equip(s, "card_scholar"), "taking one out frees its slot")
	check(not v.upgrade(s, "card_pickman"), "no shards, no level")
	v.give("shards", 6)
	check(v.upgrade(s, "card_pickman") and v.held("shards") == 4, "a level costs shards")
	check(v.upgrade(s, "card_pickman") and v.held("shards") == 0 and v.level("card_pickman") == 3, "the price grows")
	check(v.upgrade_price("card_pickman") == -1 and v.upgrade_price("card_tinker") == -1, "nothing sold past the top or unfound")

func _effects() -> void:
	var s = Session.new()
	var v = s.ventures
	s.damage = 100
	var strike: int = s.strike_damage()
	var ore: int = s.mining.ore_percent
	v.owned["card_pickman"] = 2
	v.owned["relic_lantern"] = 1
	v._changed(s)
	check(s.strike_damage() == strike and s.mining.ore_percent == ore * 104 / 100, "a card waits for its slot, a relic works at once")
	v.equip(s, "card_pickman")
	check(s.strike_damage() == strike * 110 / 100, "an equipped card adds damage")
	v.owned["relic_whetheart"] = 7
	v._changed(s)
	check(s.strike_damage() == ((strike + 7) * 110 + 99) / 100, "the uncapped relic adds flat damage")
	s.guardians.beaten = 6
	var armour: int = s.guardians.armour()
	v.owned["relic_seal"] = 2
	v._changed(s)
	check(s.guardians.armour() == armour - 2, "armour is cut")
	var refine: int = s.refinery.duration
	v.owned["artifact_ember"] = 2
	v._changed(s)
	check(s.refinery.duration == refine * 100 / 110, "refining is faster")

func _saving() -> void:
	var s = Session.new()
	s.heirloom_seed = 9
	for i in range(500):
		s.ventures.event(s, "rock")
	s.ventures.event(s, "guardian")
	var card: String = ""
	for id in s.ventures.owned:
		if id.begins_with("card_"):
			card = id
	check(s.ventures.equip(s, card), "a found card equips")
	s.ventures.give("shards", 3)
	var codec = Codec.new()
	var raw: String = codec.encode(s, 0)
	var back: Dictionary = Codec.new().decode(raw)
	check(not back.is_empty(), "the save reads")
	var v = back.session.ventures
	check(v.owned == s.ventures.owned and v.equipped == s.ventures.equipped and v.dry == s.ventures.dry and v.tries == s.ventures.tries and v.found == s.ventures.found and v.wallet == s.ventures.wallet and v.counts == s.ventures.counts and v.history == s.ventures.history, "everything comes back")
	check(back.session.strike_damage() == s.strike_damage() and back.session.mining.ore_percent == s.mining.ore_percent, "bonuses come back")
	var data: Dictionary = JSON.parse_string(raw)
	data.erase("ventures")
	var old: Dictionary = Codec.new().decode(JSON.stringify(data))
	check(not old.is_empty() and old.session.ventures.owned.is_empty(), "an earlier save starts empty")
	data["ventures"] = {"owned": {"card_pickman": 99, "nothing": 1, "relic_seal": 2}, "equipped": ["card_pickman", 4, "relic_seal"], "wallet": {"shards": "-3"}, "dry": {"cards": 5000}, "history": [3]}
	var odd: Dictionary = Codec.new().decode(JSON.stringify(data))
	check(not odd.is_empty(), "bad values never refuse a save")
	v = odd.session.ventures
	check(v.owned == {"relic_seal": 2} and v.equipped.is_empty() and v.held("shards") == 0 and v.dry.is_empty() and v.history.is_empty(), "bad values are dropped")
	s.reforges = 0
	s.bastion.best[0] = 1
	s.mining.deepest = Reforge.GATE_FLOOR
	var owned: Dictionary = s.ventures.owned.duplicate()
	check(Reforge.apply(s, Reforge.preview(s).revision) and s.ventures.owned == owned, "a Reforge keeps collections")

# Every screen the engine draws describes itself, and its buttons name actions.
func _pages() -> void:
	var s = Session.new()
	for group in Content.GROUPS:
		for entry in group.items:
			s.ventures.owned[entry.id] = 1
	s.ventures.give("shards", 100)
	for screen in Content.SCREENS:
		var data: Dictionary = s.ventures.view(s, screen)
		check(data.intro != "" and not data.sections.is_empty(), "%s has content" % screen)
		for section in data.sections:
			for row in section.rows:
				check(row.title != "" and row.text != "" and row.buttons.size() <= 2, "%s row" % screen)
				for button in row.buttons:
					check(preload("res://simulation/game.gd").ACTIONS.has(button.action), "%s action" % screen)
