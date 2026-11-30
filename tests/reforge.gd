extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Page = preload("res://ui/reforge_page.gd")
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
var failures: Array[String] = []

func check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)

func _init() -> void:
	_classified()
	_gate()
	_first_cycle()
	_preview_and_apply()
	_bonus()
	_heirlooms()
	_saves()
	_page()
	_heirloom_page()
	for failure in failures.slice(0, 10):
		print(failure)
	print(JSON.stringify({"suite": "reforge", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

# A run with something in every field a Reforge touches or keeps.
func played(deepest: int = 20):
	var s = Session.new()
	s.mining.deepest = deepest
	s.guardians.beaten = s.guardians.passed_by(deepest)
	s.mining.floor_number = deepest - 2
	s.mining.repeating = true
	s.mining._reset_nodes()
	s.mining.nodes[0] = 0
	s.mining.ores.fill(40)
	s.mining.ore_fraction = 55
	s.refinery.stock.fill(300)
	s.automation_unlocked = true
	for id in ["pickaxe", "drill", "prospect", "edge", "seams", "bellows", "feeder"]:
		s.buy(id, 5)
	s.mining.ores[1] = 50
	s.refine_all()
	s.auto_enabled = true
	s.auto_ticks = 1
	s.respawn_ticks = 3
	s.chests.rocks_broken = 130
	s.chests.caches_opened = 2
	s.chests.coffers_opened = 2
	s.bastion.marks = 77
	s.bastion.power = 4
	s.bastion.best[0] = 26
	s.bastion.tier = 2
	s.bastion.workshop.force = 3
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
	for id in s.levels:
		check(int(id in Reforge.RESET.levels) + int(id in Reforge.KEPT.levels) == 1, "level %s is classified once" % id)
	for name in Reforge.RESET.session + Reforge.KEPT.session:
		check(name in script_fields(s), "no stale field " + name)

func _gate() -> void:
	var s = played(14)
	var offer: Dictionary = Reforge.preview(s)
	check(not offer.available and offer.temper_gain == 0, "locked below floor 15")
	var before: String = Save.new().encode(s, 1)
	check(not Reforge.apply(s, offer.revision) and Save.new().encode(s, 1) == before, "locked apply changes nothing")
	check(Reforge.temper_for(15, {}) == 1 and Reforge.temper_for(30, {}) == 16 and Reforge.temper_for(1, {}) == 0, "one Temper per floor from the gate")
	check(Reforge.temper_for(15, {"quench": 1}) == 2 and Reforge.temper_for(24, {"quench": 1}) == 11 and Reforge.temper_for(30, {"quench": 10}) == 32 and Reforge.temper_for(14, {"quench": 10}) == 0, "Quench Stone raises the pay, rounded up")
	check(Reforge.most_per_reforge() == 32, "largest single payment")

# Exercise the same domain actions used by the UI from a fresh game.
# With a fixed Heirloom seed, a repeat run must produce the same saved state.
func first_cycle(batch: int) -> String:
	var s = Session.new()
	s.heirloom_seed = 17
	while s.mining.deepest < Reforge.GATE_FLOOR:
		for index in range(s.mining.nodes.size()):
			while s.mining.nodes[index] > 0:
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
	check(s.bastion.best[0] == 1 and s.bastion.marks == 1, "first defense wave clears and pays")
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
	veteran.reforges = 1
	veteran.mining.deepest = Reforge.GATE_FLOOR
	veteran.guardians.beaten = veteran.guardians.passed_by(Reforge.GATE_FLOOR)
	check(Reforge.preview(veteran).available, "existing prestige players keep access")

func _preview_and_apply() -> void:
	var codec = Save.new()
	var s = played()
	var before: String = codec.encode(s, 1)
	var offer: Dictionary = Reforge.preview(s)
	check(codec.encode(s, 1) == before, "preview changes nothing")
	check(offer.available and offer.temper_gain == 6 and offer.reset == Reforge.RESET_TEXT and offer.kept == Reforge.KEPT_TEXT, "preview lists the offer")
	s.mining.deepest = 21
	s.guardians.beaten = s.guardians.passed_by(21)
	var deeper: String = codec.encode(s, 1)
	check(not Reforge.apply(s, offer.revision) and codec.encode(s, 1) == deeper, "an old preview is refused")
	s.temper = 3
	s.heirlooms = {"maul": 2, "compass": 1}
	s.heirloom_seed = 9
	s.apply_bonuses()
	offer = Reforge.preview(s)
	s.mining.ores[0] += 9
	var kept: Dictionary = {"levels": s.levels.duplicate(), "marks": s.bastion.marks, "power": s.bastion.power, "best": s.bastion.best.duplicate(), "workshop": s.bastion.workshop.duplicate()}
	s.automata.targets.assign([[3]])
	var chests = s.chests
	var bastion = s.bastion
	check(Reforge.apply(s, offer.revision), "applies with mining still running")
	check(not Reforge.apply(s, offer.revision), "cannot apply twice")
	var fresh = Session.new()
	check(s.mining.floor_number == 1 and s.mining.deepest == 1 and not s.mining.repeating and s.mining.ores == fresh.mining.ores and s.mining.ore_fraction == 0 and s.mining.nodes == fresh.mining.nodes, "mine starts over")
	check(s.refinery.stock == fresh.refinery.stock and s.refinery.batch_size() == 0 and s.refinery.remaining == 0, "forge is empty")
	check(s.damage == 1 and s.levels.drill == 0 and s.levels.prospect == 0 and s.auto_ticks == 0 and s.respawn_ticks == 0, "upgrades start over")
	for id in Reforge.KEPT.levels:
		check(s.levels[id] == kept.levels[id] and s.levels[id] > 0, "keeps " + id)
	check(s.auto_refine and s.auto_enabled and s.automation_unlocked, "keeps automation")
	check(s.chests == chests and chests.rocks_broken == 130 and chests.caches_opened == 2 and chests.coffers_opened == 2, "keeps chests and sigils")
	check(s.bastion == bastion and bastion.marks == kept.marks and bastion.power == kept.power and bastion.best == kept.best and bastion.workshop == kept.workshop and bastion.tier == 2, "keeps the Bastion")
	check(s.temper == 10 and s.reforges == 1, "pays Temper on top of what is held")
	check(s.heirlooms == {"maul": 2, "compass": 1} and s.heirloom_seed == 9 and s.mining.ore_percent == 110 * (100 + 10 * s.levels.seams) / 100, "keeps Heirlooms and what they do")
	check(s.automata.targets.is_empty(), "automatons forget the old floor")
	check(s.refinery.duration == 60 - 10 * chests.rank("ember") - 2 * s.levels.bellows, "kept bonuses apply to the new forge")
	check(s.cap("edge") == 3 and s.levels.edge == 5 and s.buy("edge") == 0, "kept levels stay above the depth cap")

func _bonus() -> void:
	var s = Session.new()
	s.temper = 20
	s.apply_bonuses()
	check(s.strike_damage() == 1 and s.mining.ore_percent == 100, "unspent Temper gives nothing")
	s.damage = 10
	s.levels.edge = 5
	s.levels.seams = 5
	s.heirlooms = {"maul": 4, "compass": 10}
	s.apply_bonuses()
	check(s.strike_damage() == 24 and s.mining.ore_percent == 300, "maul and compass multiply the Workshop")
	s = Session.new()
	s.damage = 10
	check(s.automaton_damage(0) == 2, "automaton share of the pickaxe")
	s.heirlooms = {"maul": 1, "spring": 5}
	check(s.strike_damage() == 12 and s.automaton_damage(0) == 4, "spring raises automaton damage")
	s = Session.new()
	s.heirlooms = {"maul": 1, "coal": 10, "pulse": 5}
	s.apply_bonuses()
	check(s.refinery.duration == 36 and s.respawn_delay() == 10, "coal and pulse shorten waits")
	s.heirlooms = {"maul": 1, "pulse": 1}
	check(s.respawn_delay() == 18, "one pulse level")
	var plain := _cogs_after_one_swing({})
	var richer := _cogs_after_one_swing({"maul": 1, "ledger": 10})
	check(plain > 0 and richer == plain * 2, "ledger raises Cogs")

func _cogs_after_one_swing(heirlooms: Dictionary) -> int:
	var s = Session.new()
	s.heirlooms = heirlooms
	s.damage = 100000
	s.automata.cogs = 0
	s.automata.count = 1
	s.automata.worn.assign([""])
	s.advance(30)
	return s.automata.cogs

func _heirlooms() -> void:
	var s = Session.new()
	check(s.unlock_heirloom() == "" and s.heirlooms.is_empty(), "no Temper, no unlock")
	check(not s.upgrade_heirloom("maul") and not s.upgrade_heirloom("nope"), "nothing to raise yet")
	s.temper = 100000
	s.heirloom_seed = 7
	var order: Array[String] = []
	for i in range(Heirlooms.ITEMS.size()):
		check(Heirlooms.unlock_price(s.heirlooms) == 1 << i, "unlock %d costs double the one before" % i)
		var expected := Heirlooms.next_pick(s.heirlooms, 7)
		var held: int = s.temper
		var id: String = s.unlock_heirloom()
		check(id == expected and held - s.temper == 1 << i and s.heirlooms.get(id, 0) == 1, "unlock %d gives level 1" % i)
		order.append(id)
	check(order[0] == Heirlooms.FIRST and s.heirlooms.size() == Heirlooms.ITEMS.size(), "maul first, then every other once")
	check(Heirlooms.unlock_price(s.heirlooms) == -1 and s.unlock_heirloom() == "", "nothing left to unlock")
	var again = Session.new()
	again.temper = 100000
	again.heirloom_seed = 7
	for id in order:
		check(again.unlock_heirloom() == id, "same seed, same order")
	var seconds: Dictionary = {}
	for seed_value in range(1, 201):
		seconds[Heirlooms.next_pick({"maul": 1}, seed_value)] = true
		check(Heirlooms.next_pick({}, seed_value) == "maul", "first is fixed")
	check(seconds.size() == Heirlooms.ITEMS.size() - 1 and not seconds.has("maul"), "every other one can come second")
	var prices: Array[int] = []
	for from in range(1, 6):
		prices.append(Heirlooms.price_at("maul", from))
	check(prices == ([2, 2, 3, 3, 4] as Array[int]), "level prices climb")
	var before: int = s.temper
	check(s.upgrade_heirloom("maul") and s.heirlooms.maul == 2 and before - s.temper == 2, "raise a level")
	while s.upgrade_heirloom("pulse"):
		pass
	check(s.heirlooms.pulse == 5 and Heirlooms.upgrade_price(s.heirlooms, "pulse") == -1, "stops at the top level")
	check(Heirlooms.spent(s.heirlooms) == 100000 - s.temper, "spent matches what was paid")
	s.temper = 0
	check(not s.upgrade_heirloom("maul") and s.heirlooms.maul == 2 and s.temper == 0, "cannot go below zero")

func _saves() -> void:
	var codec = Save.new()
	var s = played()
	s.heirloom_seed = 11
	Reforge.apply(s, Reforge.revision(s))
	s.unlock_heirloom()
	s.upgrade_heirloom("maul")
	s.unlock_heirloom()
	check(s.temper == 1 and s.heirlooms.size() == 2 and s.heirlooms.maul == 2, "spent 5 of 6 Temper")
	var raw: String = codec.encode(s, 100)
	var loaded: Dictionary = codec.decode(raw)
	check(not loaded.is_empty() and codec.encode(loaded.session, 100) == raw, "reforged run reloads")
	if not loaded.is_empty():
		var back = loaded.session
		check(back.temper == 1 and back.heirlooms == s.heirlooms and back.heirloom_seed == 11 and typeof(back.heirlooms.maul) == TYPE_INT, "Temper and Heirlooms restored")
		check(back.strike_damage() == s.strike_damage() and back.mining.ore_percent == s.mining.ore_percent and back.refinery.duration == s.refinery.duration, "effects restored")
	var data: Dictionary = JSON.parse_string(raw)
	for broken in [["temper", -1], ["temper", 28], ["temper", 1.5], ["temper", "1"], ["reforges", "0"], ["reforges", "7"], ["reforges", "-1"], ["reforges", 1], ["heirlooms", []], ["heirlooms", {"compass": 1}], ["heirlooms", {"maul": 21}], ["heirlooms", {"maul": 0}], ["heirlooms", {"maul": 1.5}], ["heirlooms", {"maul": 1, "nope": 1}], ["heirlooms", {"maul": 20}], ["heirloom_seed", -1], ["heirloom_seed", 1.5]]:
		var copy := data.duplicate(true)
		copy[broken[0]] = broken[1]
		check(codec.decode(JSON.stringify(copy)).is_empty(), "rejects bad %s %s" % broken)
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
	fifth.heat = 44
	fifth.reforges = "3"
	var migrated: Dictionary = codec.decode(JSON.stringify(fifth))
	check(not migrated.is_empty() and migrated.session.temper == 44 and migrated.session.reforges == 3 and migrated.session.heirlooms.is_empty(), "44 Heat becomes 44 Temper")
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
	check(not oldest.is_empty() and oldest.session.temper == 0 and oldest.session.reforges == 0, "version 4 loads with no Temper")
	if not migrated.is_empty() and not oldest.is_empty():
		check(migrated.session.strike_damage() == oldest.session.strike_damage() and migrated.session.mining.ore_percent == oldest.session.mining.ore_percent, "44 Temper adds no bonus until spent")

func _page() -> void:
	var page = Page.new()
	var seen: Array[String] = []
	page.reforge_requested.connect(func(revision: String): seen.append(revision))
	var s = played(14)
	page.show_state(s)
	check(page.start_button.disabled, "button locked below the gate")
	s.mining.deepest = 15
	s.guardians.beaten = s.guardians.passed_by(15)
	page.show_state(s)
	page.start_button.pressed.emit()
	check(seen.is_empty() and page.confirm_button.visible and not page.start_button.visible, "first press only asks")
	page.cancel_button.pressed.emit()
	check(seen.is_empty() and page.start_button.visible, "cancel backs out")
	page.start_button.pressed.emit()
	s.mining.deepest = 16
	s.guardians.beaten = s.guardians.passed_by(16)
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
	check(page.rows.size() == Heirlooms.ITEMS.size() and page.rows.maul.buy.disabled and page.rows.maul.title.text.contains("locked"), "locked rows are listed")
	s.temper = 10
	page.show_state(s)
	check(not page.unlock_button.disabled and page.heirloom_tab.text.contains("10 Temper"), "can unlock")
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
