extends RefCounted
## Owns earned Temper, Reforge count, permanent Heirlooms and their seed.
const Rules=preload("res://content/reforge.gd")
const Heirlooms=preload("res://content/heirlooms.gd")
const Bench=preload("res://content/bench.gd")
const PrestigeBalance=preload("res://content/balance/prestige.gd")
const AutomataBalance=preload("res://content/balance/automata.gd")
const UnlocksBalance=preload("res://content/balance/unlocks.gd")
const Saved=preload("res://core/saved.gd")
const Context=preload("res://contracts/prestige_context.gd")
const TEMPER_MAX=Rules.TEMPER_MAX
const COUNT_MAX=Rules.COUNT_MAX
const RESET=Rules.RESET
var _temper:int=0
# Temper that went into what is owned, at the prices it was bought for.
var _paid:int=0
var _reforges:int=0
var _heirlooms:Dictionary={}
var _great_heirlooms:Dictionary={}
var _tier_heirlooms:Dictionary={} # The later sets, by id.
var _auto_carve:bool=false # The player's switch for the carving Heirloom. Off until switched on.
var _auto_throw:bool=false # The player's switch for the throwing Heirloom. Off until switched on.
var _heirloom_seed:int=0

func defense_ready(context:Context) -> bool:
	return _reforges > 0 or context.flag("defense")

# The existing five-field confirmation includes held Temper, so spending it
# invalidates an older preview.

func revision(context:Context) -> String:
	return "%d:%d:%d:%d:%d" % [int(defense_ready(context)), _reforges, context.number("player_level"), Rules.temper_for(context.number("player_level"), _heirlooms, _great_heirlooms, _reforges == 0), _temper]

# The first higher player level that pays more, or 0 at the legal level maximum.

func affordable(context:Context, held: int) -> Array[String]:
	var out: Array[String] = []
	var price := Heirlooms.unlock_price(_heirlooms)
	if price >= 0 and price <= held:
		if _heirlooms.is_empty():
			out.append("Unlock %s, %s (%d Temper)" % [PrestigeBalance.heirlooms[Heirlooms.FIRST].title, Heirlooms.effect(Heirlooms.FIRST, 1), price])
		else:
			out.append("Unlock one of the %d locked Heirlooms, picked at random (%d Temper)" % [Heirlooms.locked(_heirlooms).size(), price])
	if context.gate(Heirlooms.GREAT_GATE):
		for id in PrestigeBalance.great_heirlooms:
			var level := Heirlooms.level(_great_heirlooms, id)
			price = Heirlooms.great_price(_great_heirlooms, id)
			if price >= 0 and price <= held:
				out.append("%s level %d, %s (%d Temper)" % [PrestigeBalance.great_heirlooms[id].title, level + 1, Heirlooms.effect(id, level + 1), price])
	for id in _heirlooms:
		price = Heirlooms.upgrade_price(_heirlooms, id)
		if price >= 0 and price <= held:
			var level := Heirlooms.level(_heirlooms, id)
			out.append("%s level %d, %s (%d Temper)" % [PrestigeBalance.heirlooms[id].title, level + 1, Heirlooms.effect(id, level + 1), price])
	for id in PrestigeBalance.tier_heirlooms:
		var level := Heirlooms.level(_tier_heirlooms, id)
		price = Heirlooms.tier_price(_tier_heirlooms, id)
		if tier_needs(context, id) == 0 and price >= 0 and price <= held:
			out.append("%s level %d, %s (%d Temper)" % [PrestigeBalance.tier_heirlooms[id].title, level + 1, Heirlooms.effect(id, level + 1), price])
	for id in PrestigeBalance.bench:
		price = context.number("bench_price",id,-1)
		if price >= 0 and price <= held and context.gate("bench."+id):
			out.append("Bench: %s, %s (%d Temper)" % [PrestigeBalance.bench[id].title, Bench.effect(id, context.number("bench_level",id) + 1), price])
	return out

# What this dig holds right now that a Reforge takes away.

# `write` writes the large amounts; the screen passes its short form.
func losses(context:Context, write:Callable=func(value:int)->String: return str(value)) -> String:
	var ore := 0
	for amount in context.list("ores"):
		ore += amount
	var bars := 0
	for amount in context.list("stock"):
		bars += amount
	var levels := 0
	for id in RESET.levels:
		levels += context.number("mining_level",id)
	var text := "Right now: deepest floor %d back to 1, player level %d back to 1, pickaxe damage %d back to %d, %s ore, %s %s, %s Gold, %d %s." % [context.number("deepest"), context.number("player_level"), context.number("damage"), 1 + context.number("bench_bonus","edge"), write.call(ore), write.call(bars), "bar or alloy" if bars == 1 else "bars and alloys", write.call(context.number("gold")), levels, "Upgrade or Field kit level" if levels == 1 else "Upgrade and Field kit levels"]
	if AutomataBalance.levels_reset_on_reforge:
		var crew: int = context.number("crew_power") + context.number("crew_speed") + context.number("crew_reach")
		text += " Also %d automaton upgrade %s." % [crew, "level" if crew == 1 else "levels"]
	return text

# Reads the session and changes nothing.

func preview(context:Context) -> Dictionary:
	var first: bool = _reforges == 0
	var gain := mini(Rules.temper_for(context.number("player_level"), _heirlooms, _great_heirlooms, first), TEMPER_MAX - _temper)
	var higher := Rules.next_level(context.number("player_level"), _heirlooms, _great_heirlooms, first)
	return {
		"revision": revision(context),
		"available": context.reset_ready() and defense_ready(context) and gain > 0 and _reforges < COUNT_MAX,
		"temper_gain": gain,
		"temper_after": _temper + gain,
		"level_pay": Rules.base_gain(context.number("player_level"), first),
		"bonus_percent": Rules.bonus_percent(_heirlooms, _great_heirlooms),
		"next_level": higher,
		"next_gain": Rules.temper_for(higher, _heirlooms, _great_heirlooms, first),
		"buys": affordable(context, _temper + gain),
		"losing": losses(context),
		"reset": Rules.reset_text(),
		"kept": Rules.kept_text(),
	}

# Whether automatic Reforge, if the player switched it on, should happen now.

func due(context:Context) -> bool:
	return context.flag("bench_due") and preview(context).available

# All or nothing, and only for the preview the player saw.

func apply(context:Context,seen:String)->bool:
	if not context.reset_ready():return false
	var offer:=preview(context)
	if not offer.available or offer.revision!=seen:return false
	_temper=offer.temper_after
	_reforges+=1
	context.reset_world(offer.temper_gain)
	return true

# Why a later Heirloom cannot be touched yet: the rank its set needs, or 0.
func tier_needs(context:Context, id: String) -> int:
	if not PrestigeBalance.tier_heirlooms.has(id) or Heirlooms.level(_tier_heirlooms, id) > 0:
		return 0
	var rank: int = PrestigeBalance.heirloom_tiers[PrestigeBalance.tier_heirlooms[id].tier].gate_rank
	return 0 if context.number("guardian_rank") >= rank else rank

# Unlocks or raises one of a later set.
func buy_tier(context:Context, id: String) -> bool:
	if not context.effects_ready():return false
	if tier_needs(context, id) > 0:return false
	var price := Heirlooms.tier_price(_tier_heirlooms, id)
	if price < 0 or _temper < price:
		return false
	_temper -= price
	_record(price)
	_tier_heirlooms[id] = Heirlooms.level(_tier_heirlooms, id) + 1
	context.changed()
	return true

func buy_great(context:Context, id: String) -> bool:
	if not context.effects_ready():return false
	if not context.gate(Heirlooms.GREAT_GATE):return false
	var price := Heirlooms.great_price(_great_heirlooms, id)
	if price < 0 or _temper < price:
		return false
	_temper -= price
	_record(price)
	_great_heirlooms[id] = Heirlooms.level(_great_heirlooms, id) + 1
	context.changed()
	return true

# All Temper that went into the Great Heirlooms.

func unlock(context:Context) -> String:
	if not context.effects_ready():return ""
	var price := Heirlooms.unlock_price(_heirlooms)
	if price < 0 or _temper < price:
		return ""
	var id := Heirlooms.next_pick(_heirlooms, _heirloom_seed)
	_temper -= price
	_record(price)
	_heirlooms[id] = 1
	context.changed()
	return id

func upgrade(context:Context, id: String) -> bool:
	if not context.effects_ready():return false
	if not PrestigeBalance.heirlooms.has(id):
		return false
	var price := Heirlooms.upgrade_price(_heirlooms, id)
	if price < 0 or _temper < price:
		return false
	_temper -= price
	_record(price)
	_heirlooms[id] += 1
	context.changed()
	return true

# A save is refused only for damage: wrong types, unknown ids, negative numbers.
# Never for what things cost today. If what is owned now costs less than was paid
# for it, the difference comes back as Temper. If it costs more, it is all kept.

func restore(saved_data:Variant,context:Context)->bool:
	if not saved_data is Dictionary:return false
	var d:Dictionary=saved_data.duplicate(true)
	if not d.has("version"):d.version=7
	if not _counter(d.get("reforges")):
		return false
	var count: int = d.reforges.to_int()
	if count > Rules.COUNT_MAX:
		return false
	var held: Variant = d.get("temper")
	var owned: Dictionary = {}
	if int(d.version) == 5:
		# Version 5 paid Heat, within limits that are history and never change.
		held = d.get("heat")
		if not Saved.whole(held,0,Rules.HEAT_MAX) or held < mini(count, Rules.HEAT_MAX) or held > count * PrestigeBalance.LEGACY_BASE_PAY_CEILING:
			return false
	else:
		var saved: Variant = d.get("heirlooms")
		if not Saved.whole(held,0,Saved.HELD_MAX) or not Heirlooms.valid(saved) or not Saved.whole(d.get("heirloom_seed"),0,Heirlooms.SEED_MAX):
			return false
		for id in saved:
			owned[id] = int(saved[id])
		if not context.can_restore_bench(d.get("bench")):return false
		_heirloom_seed = int(d.heirloom_seed)
		if not context.restore_bench(d.get("bench")):return false
	# Optional. What cannot be read in it is left out, and refunded below.
	var great := Heirlooms.restore_great(d.get("great_heirlooms") if int(d.version) > 5 else null)
	var tiers := Heirlooms.restore_tiers(d.get("tier_heirlooms") if int(d.version) > 5 else null)
	# Without the Bench its Temper cannot be told apart, so nothing is refunded.
	var bench_cost: int = context.number("bench_spent", "", -1)
	var cost: int = Heirlooms.spent(owned) + Heirlooms.great_spent(great) + Heirlooms.tier_spent(tiers) + maxi(0, bench_cost)
	var refund: int = 0
	var paid: int = cost # A save from before the record was kept paid today's prices.
	if int(d.version) > 5 and Saved.whole(d.get("temper_paid"),0,Saved.HELD_MAX):
		paid = int(d.temper_paid)
		if bench_cost >= 0 and paid > cost:
			refund = paid - cost
			paid = cost
	_reforges = count
	_temper = mini(int(held) + refund, TEMPER_MAX)
	_paid = paid
	_heirlooms = owned
	_great_heirlooms = great
	_tier_heirlooms = tiers
	# Optional, missing in earlier saves: anything but true leaves it off.
	_auto_carve = d.get("auto_carve") is bool and d.auto_carve and Heirlooms.carve_interval(tiers) > 0
	_auto_throw = d.get("auto_throw") is bool and d.auto_throw and Heirlooms.throws(tiers)
	return true

static func _counter(value:Variant)->bool:
	return value is String and value.is_valid_int() and value.to_int()>=0 and str(value.to_int())==value
func temper()->int:return _temper
func paid()->int:return _paid
func reforges()->int:return _reforges
func heirlooms()->Dictionary:return _heirlooms.duplicate(true)
func great_heirlooms()->Dictionary:return _great_heirlooms.duplicate(true)
func tier_heirlooms()->Dictionary:return _tier_heirlooms.duplicate(true)
func tier_percent(kind:String)->int:return Heirlooms.tier_percent(_tier_heirlooms,kind)
# Ticks between automatic carvings while switched on, else 0.
func auto_carve_interval()->int:return Heirlooms.carve_interval(_tier_heirlooms) if _auto_carve else 0
func auto_carve_on()->bool:return _auto_carve
# Only an owned carving Heirloom can be switched on; off always works.
func set_auto_carve(on:bool)->bool:
	if on and Heirlooms.carve_interval(_tier_heirlooms) <= 0:return false
	_auto_carve=on
	return true
# True while full keg stores are thrown on their own.
func auto_throw_on()->bool:return _auto_throw
# Only an owned throwing Heirloom can be switched on; off always works.
func set_auto_throw(on:bool)->bool:
	if on and not Heirlooms.throws(_tier_heirlooms):return false
	_auto_throw=on
	return true
func heirloom_seed()->int:return _heirloom_seed
# For things bought for good outside this owner (the Bench).
func take_temper(amount:int)->bool:
	if amount<0 or _temper<amount:return false
	_temper-=amount
	_record(amount)
	return true
func _record(amount:int)->void:
	_paid=mini(_paid+amount,Saved.HELD_MAX)
func set_seed(value:int)->bool:
	if _heirloom_seed!=0 or value<1 or value>Heirlooms.SEED_MAX:return false
	_heirloom_seed=value
	return true
func bonus(id:String)->int:return Heirlooms.bonus(_heirlooms,id)
func great_bonus(id:String)->int:return Heirlooms.great_bonus(_great_heirlooms,id)
func encode()->Dictionary:
	var saved := {"temper":_temper,"temper_paid":_paid,"reforges":str(_reforges),"heirlooms":_heirlooms.duplicate(true),"great_heirlooms":_great_heirlooms.duplicate(true),"heirloom_seed":_heirloom_seed}
	if not _tier_heirlooms.is_empty():
		saved["tier_heirlooms"] = _tier_heirlooms.duplicate(true)
	if _auto_carve:
		saved["auto_carve"] = true
	if _auto_throw:
		saved["auto_throw"] = true
	return saved
func unlocked(context:Context)->bool:
	return context.flag("automation") or context.number("player_level")>=PrestigeBalance.gate_level or context.number("best_level")>=PrestigeBalance.gate_level or context.number("best_floor")>=UnlocksBalance.LEGACY_REFORGE_SCREEN_FLOOR or _reforges>0 or _temper>0 or not _heirlooms.is_empty()
func advance(_ticks:int)->bool:return false
func reforge_policy()->String:return "kept"
