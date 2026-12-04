extends SceneTree
const Session=preload("res://domains/excavation_session.gd")
const Save=preload("res://persistence/excavation_save.gd")
const Reforge=preload("res://content/reforge.gd")
const Run=preload("res://domains/prestige/reforge.gd")
const Heirlooms=preload("res://domains/prestige/heirlooms.gd")
const PrestigeBalance=preload("res://content/balance/prestige.gd")
const Saved=preload("res://core/saved.gd")
const Fixture=preload("res://tests/component_fixture.gd")

var failures := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func _pay() -> void:
	var table := {14: 0, 15: 8, 20: 11, 30: 22, 40: 45, 55: 128, 70: 362, 85: 1024, 100: 2896}
	for level in table:
		check(Reforge.base_gain(level) == table[level], "pay at %d: %d" % [level, Reforge.base_gain(level)])
	for level in range(PrestigeBalance.gate_level, 101):
		check(Reforge.base_gain(level) >= Reforge.base_gain(level - 1), "pay never falls at %d" % level)
		check(Reforge.base_gain(level, true) >= Reforge.base_gain(level - 1, true), "first pay never falls at %d" % level)
	# The first Reforge keeps its straight line up to the anchor.
	for level in range(PrestigeBalance.gate_level, PrestigeBalance.pay_anchor_level + 1):
		check(Reforge.base_gain(level, true) == 8 + (level - 15) * 8 / 15, "first pay at %d" % level)
	check(Reforge.base_gain(40, true) == 32, "first pay doubles above the anchor: %d" % Reforge.base_gain(40, true))
	check(Reforge.base_gain(1000) == Reforge.base_gain(100), "the level is capped")
	check(Reforge.base_gain(100, true) > 0 and Reforge.base_gain(100, true) < Saved.HELD_MAX, "no overflow")
	PrestigeBalance.pay_curve = "linear"
	check(Reforge.base_gain(60) == 8 + 45 * 8 / 15, "the straight line is still there")
	PrestigeBalance.pay_curve = "exponential"

func _tiers() -> void:
	var s = Session.new()
	Fixture.prestige(s.prestige, {"temper": 100000, "reforges": 1})
	check(not s.buy_tier_heirloom("sledge") and not s.buy_tier_heirloom("nope"), "closed without a guardian rank")
	Fixture.guardians(s.guardians, {"beaten": 10, "ranked": 10})
	s.apply_bonuses()
	var damage: int = s._heirloom_percent("maul")
	check(s.buy_tier_heirloom("sledge") and s.prestige.temper() == 99500, "the first of a set costs its unlock")
	check(s._heirloom_percent("maul") == damage * 110 / 100, "it multiplies damage")
	check(Heirlooms.tier_price(s.prestige.tier_heirlooms(), "sluice") == 1000, "the next unlock costs twice")
	check(Heirlooms.tier_price(s.prestige.tier_heirlooms(), "sledge") == 60, "level 2 costs the base")
	check(s.buy_tier_heirloom("sledge") and Heirlooms.tier_price(s.prestige.tier_heirlooms(), "sledge") == 78, "then it grows")
	check(not s.buy_tier_heirloom("deeppick"), "the third set needs rank 4")
	check(s.buy_tier_heirloom("sluice") and s.buy_tier_heirloom("yoke") and s.buy_tier_heirloom("ratchet") and s.buy_tier_heirloom("primer"), "any order")
	while s.buy_tier_heirloom("primer"):
		pass
	check(s.prestige.tier_heirlooms().primer == 15, "stops at the top level")
	var held: Dictionary = s.prestige.tier_heirlooms()
	var spent := Heirlooms.tier_spent(held)
	check(spent == 100000 - s.prestige.temper(), "spent matches what was paid: %d" % spent)

	var codec = Save.new()
	var raw: String = codec.encode(s, 100)
	var loaded: Dictionary = codec.decode(raw)
	check(not loaded.is_empty() and codec.encode(loaded.session, 100) == raw and loaded.session.prestige.tier_heirlooms() == held, "the later sets reload")
	var data: Dictionary = JSON.parse_string(raw)
	for bad in [[], 7, "x", {"nope": 1}, {"sledge": 0}, {"sledge": 1.5}]:
		var copy := data.duplicate(true)
		copy.tier_heirlooms = bad
		var kept: Dictionary = codec.decode(JSON.stringify(copy))
		check(not kept.is_empty() and kept.session.prestige.tier_heirlooms().is_empty() and kept.session.prestige.temper() == s.prestige.temper() + spent, "unreadable is refunded: %s" % str(bad))
	var older := data.duplicate(true)
	older.erase("tier_heirlooms")
	older.erase("temper_paid")
	var plain: Dictionary = codec.decode(JSON.stringify(older))
	check(not plain.is_empty() and plain.session.prestige.tier_heirlooms().is_empty() and plain.session.prestige.temper() == s.prestige.temper(), "a save without them loads")

	Fixture.mining(s.mining, {"deepest": 30})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(24))
	check(Run.apply(s, Run.revision(s)) and s.prestige.tier_heirlooms() == held, "a Reforge keeps them")

func _init() -> void:
	_pay()
	_tiers()
	print(JSON.stringify({"suite": "reforge_curve", "passed": failures == 0}))
	quit(1 if failures else 0)
