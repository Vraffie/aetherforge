extends RefCounted
## Stateless legacy Farm presentation/action adapter. World supplies the owner.
signal effects_changed
signal venture_effects_changed
const Content=preload("res://content/farm.gd")
const Jobs=preload("res://domains/ventures/jobs.gd")
const LIMIT: int=Content.LIMIT
const PLOT_MAX: int=Content.PLOT_MAX
const BURNER_MAX: int=Content.BURNER_MAX
const QUEUE_KEPT: int=Content.QUEUE_KEPT
const GROWTH: int=Content.GROWTH
const LAMP_PERCENT: int=Content.LAMP_PERCENT
var _provider
func _init(provider = null) -> void:
	_provider=provider
func attach_provider(provider) -> void:
	_provider=provider
func provider():
	return _provider
func state_view() -> Dictionary:
	return _provider.state_view()
func encode() -> Dictionary:
	return _provider.encode()
func restore(saved: Variant) -> void:
	_provider.restore(saved)
func permanent_ore() -> int:
	return _provider.permanent_ore()
func refresh() -> void:
	_provider.refresh()

static func crop(id: String) -> Dictionary:
	return Content.crop(id)

static func item(id: String) -> Dictionary:
	return Content.item(id)

static func effect_text(entry: Dictionary) -> String:
	return Content.effect_text(entry)

static func _time_left(entry: Dictionary, ticks: int) -> String:
	return Content._time_left(entry,ticks)

func crop_held(id: String) -> int:
	return _provider.crop_held(id)

func item_held(id: String) -> int:
	return _provider.item_held(id)

func stock_room(kind: String, id: String) -> int:
	return _provider.stock_room(kind,id)

func stock_take(kind: String, id: String, amount: int) -> bool:
	return _provider.stock_take(kind,id,amount)

func stock_give(kind: String, id: String, amount: int) -> bool:
	return _provider.stock_give(kind,id,amount)

func open(s) -> bool:
	return _provider.open(s.farm_context())

func plot_count(s) -> int:
	return _provider.plot_count(s.farm_context())

func bench_room(s) -> int:
	return _provider.bench_room(s.farm_context())

func growth(s) -> int:
	return _provider.growth(s.farm_context())

func _known(s, entry: Dictionary) -> bool:
	return _provider.known(s.farm_context(),entry)

func can_plant(s, plot: int, id: String) -> bool:
	return _provider.can_plant(s.farm_context(),plot,id)

func plant(s, plot: int, id: String) -> bool:
	return _provider.plant(s.farm_context(),plot,id)

func ripe(plot: int) -> bool:
	return _provider.ripe(plot)

func can_harvest(plot: int) -> bool:
	return _provider.can_harvest(plot)

func harvest(s, plot: int) -> bool:
	return _provider.harvest(s.farm_context(),plot)

func can_replant(s, plot: int) -> bool:
	return _provider.can_replant(s.farm_context(),plot)

func replant(s, plot: int) -> bool:
	return _provider.replant(s.farm_context(),plot)

func uproot(plot: int) -> bool:
	return _provider.uproot(plot)

func queued(id: String) -> int:
	return _provider.queued(id)

func has_crops(entry: Dictionary) -> bool:
	return _provider.has_crops(entry)

func can_craft(s, id: String) -> bool:
	return _provider.can_craft(s.farm_context(),id)

func craft(s, id: String) -> bool:
	return _provider.craft(s.farm_context(),id)

func refunds(s, index: int) -> bool:
	return _provider.refunds(s.farm_context(),index)

func lost_receipt(index: int) -> bool:
	return _provider.lost_receipt(index)

func refund_lines(s, index: int) -> Variant:
	return _provider.refund_lines(s.farm_context(),index)

func cancel(s, index: int) -> bool:
	return _provider.cancel(s.farm_context(),index)

func replaces(id: String) -> String:
	return _provider.replaces(id)

func use_refusal(s, id: String) -> String:
	return _provider.use_refusal(s.farm_context(),id)

func use(s, id: String, replace: bool) -> bool:
	return _provider.use(s.farm_context(),id,replace)

func working(slot: String) -> bool:
	return _provider.working(slot)

func effect(key: String) -> int:
	return _provider.effect(key)

func set_away(s, on: bool) -> void:
	_provider.set_away(s.farm_context(),on)

func set_use_away(s, on: bool) -> bool:
	return _provider.set_use_away(s.farm_context(),on)

func extra(key: String, owner: String = "") -> int:
	return _provider.extra(key,owner)

func roll(s, key: String) -> bool:
	return _provider.roll(s.farm_context(),key)

func respawned(s) -> void:
	_provider.respawned(s.farm_context())

func ore_percent(floor_number: int) -> int:
	return _provider.ore_percent(floor_number)

func spend(s, clock: String) -> void:
	_provider.spend(s.farm_context(),clock)

func quiet_ticks() -> int:
	return _provider.quiet_ticks()

func skip(s, ticks: int) -> void:
	_provider.skip(s.farm_context(),ticks)

func advance_tick(s, fought: bool) -> void:
	_provider.advance_tick(s.farm_context(),fought)

func banner(screen: String) -> String:
	var state: Dictionary=state_view()
	var lines: Array = []
	for slot in Content.SLOTS:
		if not state.slots.has(slot.id):
			continue
		var entry := item(state.slots[slot.id].id)
		var matters: bool
		match screen:
			"bastion": matters = entry.clock == "combat"
			"guardians": matters = entry.clock == "fight" or entry.effects.has("damage")
			_: matters = entry.clock == "play"
		if matters:
			lines.append("%s: %s · %s left" % [entry.title, effect_text(entry), _time_left(entry, state.slots[slot.id].left)])
	return "\n".join(lines)

static func _button(text: String, enabled: bool, action: String, args: Dictionary, confirm: String = "") -> Dictionary:
	var out := {"text": text, "enabled": enabled, "action": action, "args": args}
	if confirm != "":
		out["confirm"] = confirm
	return out

func _crops_text(values: Dictionary) -> String:
	var state: Dictionary=state_view()
	var parts: Array = []
	for id in values:
		parts.append("%d %s (%d held)" % [values[id], crop(id).title, crop_held(id)])
	return ", ".join(parts)

# The sections of the Cultivation or the Provisions screen.

func view(s, screen: String) -> Array:
	if screen == "cultivation":
		return [_plot_section(s), _crop_section(s)]
	var sections: Array = [_working_section(s), _bench_section(s)]
	for slot in Content.SLOTS:
		sections.append(_item_section(s, slot))
	if _provider.chain_open(s.farm_context()):
		sections.append(_material_section(s))
	return sections

func intro(screen: String) -> String:
	var state: Dictionary=state_view()
	if screen == "cultivation":
		return "Plant a culture with ore, come back when it is ripe. Crops keep growing while you are away and never wither."
	return "Crops become meals, tonics and flasks. One meal and one tonic work at a time."

func _plot_section(s) -> Dictionary:
	var state: Dictionary=state_view()
	var rows: Array = []
	for index in range(plot_count(s)):
		var title := "Plot %d" % (index + 1)
		var plot: Dictionary = state.plots[index]
		if plot.is_empty():
			rows.append({"title": title, "text": "Empty. Plant a culture from the list below.", "buttons": []})
			continue
		var entry := crop(plot.crop)
		if ripe(index):
			var room := can_harvest(index)
			var ready := "Ready: %d %s." % [entry.yields, entry.title]
			if not room:
				ready += " The store has no room for them: use some first."
			rows.append({"title": "%s · %s, ripe" % [title, entry.title], "text": ready, "buttons": [
				_button("Harvest" if room else "Store full", room, "farm_harvest", {"plot": index}),
				_button("Harvest and replant · %s" % Jobs.items_text(s, {"ore": entry.ore}), can_replant(s, index), "farm_replant", {"plot": index})]})
		else:
			var ticks: int = (plot.left + growth(s) - 1) / growth(s)
			rows.append({"title": "%s · %s" % [title, entry.title], "text": "Growing, %s left." % Jobs.time_text(ticks), "buttons": [
				_button("Uproot", true, "farm_uproot", {"plot": index}, "Uproot? The ore is not returned")]})
	return {"title": "Plots", "note": "", "rows": rows}

func _crop_section(s) -> Dictionary:
	var state: Dictionary=state_view()
	var rows: Array = []
	var free := -1 # The first empty plot, where planting goes.
	for index in range(plot_count(s)):
		if state.plots[index].is_empty():
			free = index
			break
	for entry in Content.CROPS:
		var row := {"title": entry.title, "text": "Opens when floor %d is reached." % entry.floor, "buttons": []}
		if _known(s, entry):
			row.text = "%d held. Grows in %s, gives %d, costs %s to plant." % [crop_held(entry.id), Jobs.time_text((entry.ticks * GROWTH + growth(s) - 1) / growth(s)), entry.yields, Jobs.items_text(s, {"ore": entry.ore})]
			row.buttons.append(_button("Plant" if free >= 0 else "No free plot", can_plant(s, free, entry.id), "farm_plant", {"plot": free, "crop": entry.id}))
		rows.append(row)
	return {"title": "Cultures", "note": "A culture, once open, can be planted as often as you like.", "rows": rows}

func _working_section(s) -> Dictionary:
	var state: Dictionary=state_view()
	var rows: Array = []
	for slot in Content.SLOTS:
		if slot.id == "flask":
			continue
		var row := {"title": "%s: nothing working" % slot.title, "text": "Use one from the list below.", "buttons": []}
		if state.slots.has(slot.id):
			var entry := item(state.slots[slot.id].id)
			row.title = "%s: %s" % [slot.one, entry.title]
			row.text = "%s. %s left, used up by %s." % [effect_text(entry), _time_left(entry, state.slots[slot.id].left), Content.CLOCKS[entry.clock]]
		rows.append(row)
	var note := "Time away: nothing works and nothing is used up."
	if state.use_away:
		note = "Time away: the meal keeps working and is used up. Tonics wait."
	rows.append({"title": "While you are away", "text": note, "buttons": [
		_button("Keep meals for playing" if state.use_away else "Use meals while away", true, "provision_away", {"on": not state.use_away})]})
	var left := "Pies eaten leave +%d%% ore for good, up to %d%%." % [state.eaten, Content.PERMANENT_CAP] if state.eaten > 0 else ""
	return {"title": "Working now", "note": left, "rows": rows}

func _bench_section(s) -> Dictionary:
	var state: Dictionary=state_view()
	var rows: Array = []
	for index in range(state.queue.size()):
		var work: Dictionary = state.queue[index]
		var entry := item(work.id)
		var text := "%s left." % Jobs.time_text(work.left) if index == 0 else "Waiting."
		var warning := _cancel_warning(s, index)
		rows.append({"title": entry.title, "text": text, "buttons": [_button("Cancel", not _cancel_blocked(s, index), "provision_cancel", {"index": index}, warning)]})
	if rows.is_empty():
		rows.append({"title": "The bench is free", "text": "Craft something below.", "buttons": []})
	return {"title": "Bench · %d of %d places used" % [state.queue.size(), bench_room(s)], "note": "", "rows": rows}

func _cancel_blocked(s, index: int) -> bool:
	return lost_receipt(index)

# Work paid by receipt says what returns; shipped recipes keep the price-based wording.
func _cancel_warning(s, index: int) -> String:
	var lines: Variant=refund_lines(s,index)
	if lost_receipt(index):
		return "Cannot cancel: this work lost its receipt, so it finishes instead" # Saved by a build that did not know receipts.
	if lines==null:
		return "Cancel? Crops and materials come back" if refunds(s, index) else "Cancel? Only the crops come back"
	if lines.is_empty(): return "Cancel? Nothing comes back"
	var back: Array=[]
	for line in lines: back.append("%s %s" % [line.amount, _input_name(line.id)])
	return "Cancel? Back: %s" % ", ".join(back)

func _material_section(s) -> Dictionary:
	var rows: Array = []
	for entry in Content.materials():
		var make := "%d %s" % [entry.yields, entry.title]
		var cost: Array = []
		for line in entry.inputs:
			cost.append("%s %s" % [line.amount, _input_name(line.id)])
		var text := "%s.\nMakes %s in %s from %s." % [effect_text(entry), make, Jobs.time_text(entry.craft), ", ".join(cost)]
		var held := "%s · %d held" % [entry.title, item_held(entry.id)]
		if not _known(s, entry) and item_held(entry.id) == 0:
			rows.append({"title": entry.title, "text": "%s.\nOpens when floor %d is reached." % [effect_text(entry), entry.floor], "buttons": []})
			continue
		rows.append({"title": held, "text": text, "buttons": [_button("Craft", can_craft(s, entry.id), "provision_craft", {"id": entry.id})]})
	return {"title": "Materials", "note": "Stocked for later chains. Kept through a Reforge.", "rows": rows}

func _input_name(id: String) -> String:
	if id.begins_with("crop:"):
		return crop(id.substr(5)).title
	if id.begins_with("ore:"):
		return "%s ore" % Jobs.Materials.ORES[int(id.substr(4))]
	return id

func _item_section(s, slot: Dictionary) -> Dictionary:
	var state: Dictionary=state_view()
	var rows: Array = []
	for entry in Content.ITEMS:
		if entry.slot != slot.id:
			continue
		if not _known(s, entry) and item_held(entry.id) == 0:
			rows.append({"title": entry.title, "text": "%s.\nOpens when floor %d is reached." % [effect_text(entry), entry.floor], "buttons": []})
			continue
		var lasts := ""
		if entry.slot != "flask":
			lasts = "\nLasts %s." % _time_left(entry, entry.ticks)
		var text := "%s.%s\nTo craft: %s, %s, %s." % [effect_text(entry), lasts, Jobs.time_text(entry.craft), _crops_text(entry.crops), Jobs.items_text(s, entry.cost)]
		var refusal := use_refusal(s, entry.id)
		var label := "Use" if refusal == "" or item_held(entry.id) == 0 else refusal
		var warning := ""
		if replaces(entry.id) != "":
			warning = "Replace %s? Its time left is lost" % item(replaces(entry.id)).title
		rows.append({"title": "%s · %d held" % [entry.title, item_held(entry.id)], "text": text, "buttons": [
			_button("Craft", can_craft(s, entry.id), "provision_craft", {"id": entry.id}),
			_button(label, refusal == "", "provision_use", {"id": entry.id, "replace": warning != ""}, warning)]})
	return {"title": slot.title, "note": "", "rows": rows}

# Saving.
