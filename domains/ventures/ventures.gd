extends RefCounted
# Compatibility presentation/wiring facade. Components own stocks and rules;
# World owns their aggregate effects, events and serializer ordering.
const Content = preload("res://content/ventures.gd")
const GoalContent = preload("res://content/goals.gd")
const FarmContent = preload("res://content/farm.gd")

const FindsContent=preload("res://content/finds.gd")
const WalletContent=preload("res://content/wallet.gd")
const CURRENCIES: Array[String]=WalletContent.CURRENCIES
const LIMIT: int=FindsContent.LIMIT
const LEVEL_LIMIT: int=FindsContent.LEVEL_LIMIT
const LOG_SIZE: int=FindsContent.LOG_SIZE
const UPGRADE_SHARDS: int=FindsContent.UPGRADE_SHARDS

signal effects_changed
var _finds
var _currency
var _wallet # Public wallet port, injected only by composition; no live balance map.
var jobs # Public legacy Jobs adapter, constructed by World.
var ranks
var farm # Public legacy Farm adapter, constructed by World.
var _composition:Dictionary={} # Injected aggregate operations; no gameplay state.
var goals # Public legacy Goal projection/action adapter, constructed by World.

func _init(wallet = null, currency = null) -> void:
	_wallet=wallet
	_currency=currency
func attach_finds(provider) -> void:
	_finds=provider
func attach_farm(provider) -> void:
	farm=provider
func attach_jobs(provider) -> void:
	jobs=provider
func attach_goals(provider) -> void:
	goals=provider
func attach_ranks(provider) -> void:
	ranks=provider
func currency_port():
	return _currency
func provider_changed() -> void:
	_refresh_totals()
	effects_changed.emit()
func finds_view() -> Dictionary:
	return _finds.view() if _finds!=null else FindsContent.empty_section()
func finds_encode() -> Dictionary:
	return _finds.encode() if _finds!=null else FindsContent.empty_section()
func is_equipped(id: String) -> bool:
	return _finds!=null and _finds.is_equipped(id)
func tracked(field: String, id: String) -> int:
	return _finds.tracked(field,id) if _finds!=null else 0
func record_note(words: String) -> void:
	if _finds!=null: _finds.record_note(words)
func wallet_view() -> Dictionary:
	return _wallet.view() if _wallet!=null else {}
func spend(currency: String, amount: int) -> bool:
	return _wallet!=null and _wallet.take(currency,amount)

static func group_of(item: String) -> Dictionary:
	return FindsContent.group_of(item)

static func item(id: String) -> Dictionary:
	return FindsContent.item(id)

# What every working item, rank and running job adds to this effect. Ore from
# spells is temporary and counts in temporary_ore() instead.
func bonus(effect: String) -> int:
	return int(_call("bonus",[effect],0))

# Ore from spells and meals together, as its own multiplier with a cap.
func temporary_ore() -> int:
	return int(_call("temporary_ore",[],0))

func level(id: String) -> int:
	return _finds.level(id) if _finds!=null else 0

func held(currency: String) -> int:
	return _wallet.held(currency) if _wallet!=null else 0

func count(event: String) -> int:
	return _finds.count(event) if _finds!=null else 0

# Items owned in a group, and their levels added up.
func owned_in(group_id: String) -> int:
	return _finds.owned_in(group_id) if _finds!=null else 0

func levels_in(group_id: String) -> int:
	return _finds.levels_in(group_id) if _finds!=null else 0

static func _group(id: String) -> Dictionary:
	return FindsContent._group(id)

# Whether one of the engine's screens is open. A screen never locks again.
func screen_open(s, screen: String) -> bool:
	return _call("unlocked",[s,screen],false)==true

func give(currency: String, amount: int) -> void:
	if _wallet!=null: _wallet.give(currency,amount)

func _refresh_totals() -> void:
	_call("refresh")

# One thing that happened in the game.
func event(s, name: String) -> void:
	_call("event",[s,name])

static func _top(entry: Dictionary) -> int:
	return FindsContent._top(entry)

# Something that gives an effect changed.
func changed(s) -> void:
	_call("changed",[s])

func slots_used(group: Dictionary) -> int:
	return _finds.slots_used(group) if _finds!=null else 0

# Puts an owned item in a free slot, or takes it out.
func equip(_s, id: String) -> bool:
	return _finds!=null and _finds.equip(id)

# Shards for the next level of an owned item, or -1 when none is sold.
func upgrade_price(id: String) -> int:
	return _finds.upgrade_price(id) if _finds!=null else -1

func upgrade(_s, id: String) -> bool:
	return _finds!=null and _finds.upgrade(id)

# What a screen shows: {"intro", "sections": [{"title", "note", "rows":
# [{"title", "text", "buttons": [{"text", "enabled", "action", "args"}]}]}]}.
func view(s, screen: String) -> Dictionary:
	if GoalContent.SCREENS.has(screen):
		return goals.view(s, screen)
	if Content.FARM_SCREENS.has(screen):
		var farming: Array = farm.view(s, screen)
		farming.append_array(ranks.view(s.rank_frame(),screen,s.job_costs()))
		return {"intro": farm.intro(screen), "sections": farming}
	var sections: Array = jobs.view(s, screen)
	sections.append_array(ranks.view(s.rank_frame(),screen,s.job_costs()))
	for group in Content.GROUPS:
		if group.screen == screen:
			sections.append(_group_view(group))
	return {"intro": _intro(screen), "sections": sections}

func _intro(screen: String) -> String:
	var parts: Array = Content.SCREEN_WALLET.get(screen, []).map(func(kind: String): return "%d %s" % [held(kind), kind])
	var words := "Held: %s." % ", ".join(parts)
	if screen == "collections":
		words += " A copy of an item at its top level pays a shard, and shards buy levels."
	return words

func _group_view(group: Dictionary) -> Dictionary:
	var sources: Array = group.sources.map(func(name: String): return Content.SOURCES[name])
	var note := "%d%% from each %s." % [group.percent, " or ".join(sources)]
	if group.limit > 1:
		note += " Certain within %d more." % (group.limit - tracked("dry",group.id))
	if group.slots > 0:
		note += "\nOnly equipped ones work: %d of %d slots used." % [slots_used(group), group.slots]
	if group.has("grows"):
		note += "\nAn equipped one also grows: %d %ss for each level it has." % [group.grows.per, Content.SOURCES[group.grows.event]]
	var rows: Array = []
	for entry in group.items:
		var held_level := level(entry.id)
		var row := {"title": entry.title, "text": "Not found yet. Each level: %s." % (Content.effect_text(entry.effect, entry.step)), "buttons": []}
		if held_level > 0:
			row.title = "%s · level %d%s" % [entry.title, held_level, " of %d" % entry.max if entry.max > 0 else ""]
			row.text = Content.effect_text(entry.effect, entry.step * held_level)
			if group.slots > 0:
				var on := is_equipped(entry.id)
				row.text += " · equipped" if on else " · not equipped"
				row.buttons.append({"text": "Remove" if on else "Equip", "enabled": on or slots_used(group) < group.slots, "action": "venture_equip", "args": {"id": entry.id}})
			var price := upgrade_price(entry.id)
			if price >= 0:
				row.buttons.append({"text": "Raise a level · %d shards" % price, "enabled": held("shards") >= price, "action": "venture_upgrade", "args": {"id": entry.id}})
		rows.append(row)
	return {"title": group.title, "note": note, "rows": rows}

func encode() -> Dictionary:
	return _call("encode",[],{})

# Missing in earlier saves. Whatever cannot be right starts from nothing: none
# of this is a reason to refuse a save.
func restore(saved: Variant) -> void:
	_call("restore",[saved])


func attach_composition(operations:Dictionary)->void:_composition=operations.duplicate()
func _call(name:String,args:Array=[],fallback:Variant=null)->Variant:
	var operation:Callable=_composition.get(name,Callable())
	return operation.callv(args) if operation.is_valid() else fallback
# Public provider capabilities for the one composition point, never raw state.
func source(id:String):
	match id:
		"finds":return _finds
		"wallet":return _wallet
		"jobs":return jobs
		"ranks":return ranks
		"farm":return farm
		"goals":return goals
	return null
