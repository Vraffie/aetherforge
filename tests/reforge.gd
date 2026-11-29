extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Page = preload("res://ui/reforge_page.gd")
var failures: Array[String] = []

func check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)

func _init() -> void:
	_classified()
	_gate()
	_preview_and_apply()
	_bonus()
	_saves()
	_page()
	for failure in failures.slice(0, 10):
		print(failure)
	print(JSON.stringify({"suite": "reforge", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

# A run with something in every field a Reforge touches or keeps.
func played(deepest: int = 20):
	var s = Session.new()
	s.mining.deepest = deepest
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
	check(not offer.available and offer.heat_gain == 0, "locked below floor 15")
	var before: String = Save.new().encode(s, 1)
	check(not Reforge.apply(s, offer.revision) and Save.new().encode(s, 1) == before, "locked apply changes nothing")
	check(Reforge.heat_for(15) == 1 and Reforge.heat_for(30) == 16 and Reforge.heat_for(1) == 0, "one Heat per floor from the gate")

func _preview_and_apply() -> void:
	var codec = Save.new()
	var s = played()
	var before: String = codec.encode(s, 1)
	var offer: Dictionary = Reforge.preview(s)
	check(codec.encode(s, 1) == before, "preview changes nothing")
	check(offer.available and offer.heat_gain == 6 and offer.reset == Reforge.RESET_TEXT and offer.kept == Reforge.KEPT_TEXT, "preview lists the offer")
	s.mining.deepest = 21
	var deeper: String = codec.encode(s, 1)
	check(not Reforge.apply(s, offer.revision) and codec.encode(s, 1) == deeper, "an old preview is refused")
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
	check(s.heat == 7 and s.reforges == 1, "pays Heat")
	check(s.automata.targets.is_empty(), "automatons forget the old floor")
	check(s.refinery.duration == 60 - 10 * chests.rank("ember") - 2 * s.levels.bellows, "kept bonuses apply to the new forge")
	check(s.cap("edge") == 3 and s.levels.edge == 5 and s.buy("edge") == 0, "kept levels stay above the depth cap")

func _bonus() -> void:
	var s = Session.new()
	check(s.strike_damage() == 1 and s.mining.ore_percent == 100, "no Heat, no bonus")
	s.heat = 20
	s.apply_bonuses()
	check(s.strike_damage() == 2 and s.mining.ore_percent == 200, "20 Heat doubles")
	s.damage = 10
	s.levels.edge = 5
	s.levels.seams = 5
	s.apply_bonuses()
	check(s.strike_damage() == 30 and s.mining.ore_percent == 300, "Heat multiplies the Workshop")

func _saves() -> void:
	var codec = Save.new()
	var s = played()
	Reforge.apply(s, Reforge.revision(s))
	var raw: String = codec.encode(s, 100)
	var loaded: Dictionary = codec.decode(raw)
	check(not loaded.is_empty() and codec.encode(loaded.session, 100) == raw, "reforged run reloads")
	if not loaded.is_empty():
		check(loaded.session.heat == 6 and loaded.session.strike_damage() == s.strike_damage() and loaded.session.mining.ore_percent == s.mining.ore_percent, "bonus restored")
	var data: Dictionary = JSON.parse_string(raw)
	for broken in [["heat", -1], ["heat", 17], ["heat", 0], ["heat", 1.5], ["reforges", 1], ["reforges", "-1"], ["reforges", "0"]]:
		var copy := data.duplicate(true)
		copy[broken[0]] = broken[1]
		check(codec.decode(JSON.stringify(copy)).is_empty(), "rejects bad %s %s" % broken)
	for key in ["heat", "reforges"]:
		var missing := data.duplicate(true)
		missing.erase(key)
		check(codec.decode(JSON.stringify(missing)).is_empty(), "version 5 needs " + key)
	var older := data.duplicate(true)
	older.erase("heat")
	older.erase("reforges")
	older.version = 4
	var migrated: Dictionary = codec.decode(JSON.stringify(older))
	check(not migrated.is_empty() and migrated.session.heat == 0 and migrated.session.reforges == 0, "version 4 loads without Heat")

func _page() -> void:
	var page = Page.new()
	var seen: Array[String] = []
	page.reforge_requested.connect(func(revision: String): seen.append(revision))
	var s = played(14)
	page.show_state(s)
	check(page.start_button.disabled, "button locked below the gate")
	s.mining.deepest = 15
	page.show_state(s)
	page.start_button.pressed.emit()
	check(seen.is_empty() and page.confirm_button.visible and not page.start_button.visible, "first press only asks")
	page.cancel_button.pressed.emit()
	check(seen.is_empty() and page.start_button.visible, "cancel backs out")
	page.start_button.pressed.emit()
	s.mining.deepest = 16
	page.show_state(s)
	check(page.start_button.visible and page.notice_label.text != "", "changed offer asks again")
	page.start_button.pressed.emit()
	page.confirm_button.pressed.emit()
	check(seen == [Reforge.revision(s)], "confirm sends the offer shown")
	page.free()
