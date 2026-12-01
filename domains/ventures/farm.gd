extends RefCounted
# Cultivation and provisions, from content/farm.gd: plots grow crops, one bench
# turns crops into meals, tonics and flasks, and a meal and a tonic work for a
# while. The venture engine owns it. It all stays through a Reforge.
const Content = preload("res://content/farm.gd")
const Jobs = preload("res://domains/ventures/jobs.gd")
const Geodes = preload("res://domains/vault/geodes.gd") # For the seeded draw.
const Materials = preload("res://content/materials.gd")
const Saved = preload("res://core/saved.gd")

const LIMIT: int = 9223372036854775807
const PLOT_MAX: int = 4
const BURNER_MAX: int = 2
const QUEUE_KEPT: int = 100 # Paid work a save may hold, whatever today's room is.
const GROWTH: int = 100 # Hundredths of a tick a plot grows in one tick, before lamps.
const LAMP_PERCENT: int = 10

var plots: Array = [] # One entry for each plot there can be: {} or {crop, left}.
var crops: Dictionary = {} # Crop id to amount.
var held: Dictionary = {} # Item id to amount.
var queue: Array = [] # The bench, first in line working: {id, left, cycle, tier}.
var slots: Dictionary = {} # Slot id to {id, left}.
var use_away: bool = false # Whether a meal keeps working, and being used up, while away.
var away: bool = false # Set while time away is credited. Never saved.
var eaten: int = 0 # Percent ore left behind by pies.
var rolls: Dictionary = {} # Chance effect to draws made.
var gleam_floor: int = 0 # The floor that gleams, or 0.
var carry: Dictionary = {} # Effect to hundredths of an extra step owed.
var _now: Dictionary = {} # Effect to amount from what is working.

static var _crops: Dictionary = {}
static var _items: Dictionary = {}

func _init() -> void:
	for i in range(PLOT_MAX):
		plots.append({})

static func crop(id: String) -> Dictionary:
	if _crops.is_empty():
		for entry in Content.CROPS:
			_crops[entry.id] = entry
	return _crops.get(id, {})

static func item(id: String) -> Dictionary:
	if _items.is_empty():
		for entry in Content.ITEMS:
			_items[entry.id] = entry
	return _items.get(id, {})

func crop_held(id: String) -> int:
	return crops.get(id, 0)

func item_held(id: String) -> int:
	return held.get(id, 0)

func open(s) -> bool:
	return s.ventures.screen_open(s, "cultivation")

func plot_count(s) -> int:
	return mini(PLOT_MAX, Content.PLOTS + s.ventures.ranks.level("farm_plots"))

func bench_room(s) -> int:
	return 1 + s.ventures.ranks.level("farm_burner")

func growth(s) -> int:
	return GROWTH + LAMP_PERCENT * s.ventures.ranks.level("farm_lamps")

# Plots.

func _known(s, entry: Dictionary) -> bool:
	return not entry.is_empty() and open(s) and s.best_floor() >= entry.floor

func can_plant(s, plot: int, id: String) -> bool:
	var entry := crop(id)
	return plot >= 0 and plot < plot_count(s) and plots[plot].is_empty() and _known(s, entry) and Jobs.can_pay(s, {"ore": entry.ore})

func plant(s, plot: int, id: String) -> bool:
	if not can_plant(s, plot, id):
		return false
	var entry := crop(id)
	Jobs.pay(s, {"ore": entry.ore})
	plots[plot] = {"crop": id, "left": entry.ticks * GROWTH}
	return true

func ripe(plot: int) -> bool:
	return plot >= 0 and plot < PLOT_MAX and not plots[plot].is_empty() and plots[plot].left == 0

# A harvest that would not fit waits on the plot.
func can_harvest(plot: int) -> bool:
	return ripe(plot) and crop_held(plots[plot].crop) + crop(plots[plot].crop).yields <= Content.CROP_LIMIT

func harvest(s, plot: int) -> bool:
	if not can_harvest(plot):
		return false
	var id: String = plots[plot].crop
	crops[id] = crop_held(id) + crop(id).yields
	plots[plot] = {}
	return true

func can_replant(s, plot: int) -> bool:
	return can_harvest(plot) and plot < plot_count(s) and _known(s, crop(plots[plot].crop)) and Jobs.can_pay(s, {"ore": crop(plots[plot].crop).ore})

func replant(s, plot: int) -> bool:
	if not can_replant(s, plot):
		return false
	var id: String = plots[plot].crop
	harvest(s, plot)
	return plant(s, plot, id)

# Clears a growing plot. Nothing comes back.
func uproot(plot: int) -> bool:
	if plot < 0 or plot >= PLOT_MAX or plots[plot].is_empty() or ripe(plot):
		return false
	plots[plot] = {}
	return true

# The bench.

func queued(id: String) -> int:
	return queue.filter(func(entry: Dictionary) -> bool: return entry.id == id).size()

func has_crops(entry: Dictionary) -> bool:
	for id in entry.crops:
		if crop_held(id) < entry.crops[id]:
			return false
	return true

func can_craft(s, id: String) -> bool:
	var entry := item(id)
	return _known(s, entry) and queue.size() < bench_room(s) and item_held(id) + queued(id) < Content.ITEM_LIMIT and has_crops(entry) and Jobs.can_pay(s, entry.cost)

func craft(s, id: String) -> bool:
	if not can_craft(s, id):
		return false
	var entry := item(id)
	for name in entry.crops:
		crops[name] -= entry.crops[name]
	Jobs.pay(s, entry.cost)
	queue.append({"id": id, "left": entry.craft, "cycle": s.reforges, "tier": Materials.tier_of(s.mining.deepest)})
	return true

# Whether cancelling gives back the ore and bars: a Reforge since the start has
# already settled those.
func refunds(s, index: int) -> bool:
	return queue[index].cycle == s.reforges

func cancel(s, index: int) -> bool:
	if index < 0 or index >= queue.size():
		return false
	var work: Dictionary = queue[index]
	var entry := item(work.id)
	for name in entry.crops:
		crops[name] = maxi(crop_held(name), mini(Content.CROP_LIMIT, crop_held(name) + entry.crops[name]))
	if refunds(s, index):
		for kind in entry.cost:
			var amount: int = entry.cost[kind]
			if kind == "ore":
				s.mining.ores[work.tier] += mini(amount, LIMIT - s.mining.ores[work.tier])
			elif kind.begins_with("bar"):
				s.refinery.add(kind.trim_prefix("bar").to_int(), amount)
			else:
				s.ventures.give(kind, amount)
	queue.remove_at(index)
	return true

# Using.

# The item whose time would be lost by using this one, or "".
func replaces(id: String) -> String:
	var entry := item(id)
	if entry.is_empty() or not slots.has(entry.slot) or slots[entry.slot].id == id:
		return ""
	return slots[entry.slot].id

# "" when it can be used, otherwise why not. Replacing is asked about separately.
func use_refusal(s, id: String) -> String:
	var entry := item(id)
	if entry.is_empty() or not open(s) or item_held(id) == 0:
		return "None held"
	if entry.slot == "flask":
		return "" if _flask(s, entry, false) else "Nothing for it to do"
	if slots.has(entry.slot) and slots[entry.slot].id == id and slots[entry.slot].left > entry.ticks:
		return "Already topped up"
	return ""

# The same item again adds its time, up to twice over. Another item in the slot is
# replaced only when asked for.
func use(s, id: String, replace: bool) -> bool:
	if use_refusal(s, id) != "" or (replaces(id) != "" and not replace):
		return false
	var entry := item(id)
	held[id] -= 1
	if held[id] == 0:
		held.erase(id)
	if entry.slot == "flask":
		_flask(s, entry, true)
		return true
	if slots.has(entry.slot) and slots[entry.slot].id == id:
		slots[entry.slot].left += entry.ticks
	else:
		slots[entry.slot] = {"id": id, "left": entry.ticks}
	_recount()
	eaten = maxi(eaten, mini(Content.PERMANENT_CAP, eaten + entry.get("permanent", 0)))
	s.ventures.changed(s)
	return true

# Does what a flask does, or only says whether it would do anything.
func _flask(s, entry: Dictionary, apply: bool) -> bool:
	var jobs = s.ventures.jobs
	match entry.instant:
		"forge":
			if s.refinery.remaining == 0:
				return false
			if apply:
				if entry.amount >= s.refinery.remaining:
					s.stats.add("bars", s.refinery.batch_size())
				s.refinery.advance(entry.amount)
			return true
		"kegs":
			if not s.kegs_open() or s.kegs.stored >= s.kegs.capacity(s.lodes):
				return false
			if apply:
				s.kegs.stored = s.kegs.capacity(s.lodes)
				s.kegs.progress = 0
			return true
		"work":
			var shortened := false
			for id in jobs.left:
				var work: Dictionary = Jobs.job(id)
				if work.kind != "work" or work.has("while") or jobs.left[id] <= 1:
					continue
				shortened = true
				if apply:
					jobs.left[id] = maxi(1, jobs.left[id] - entry.amount)
			return shortened
		"arcane":
			var resting: Array = jobs.cooling.keys().filter(func(id: String) -> bool: return Jobs.job(id).get("pool", "") == "spell")
			if apply:
				for id in resting:
					jobs.cooling.erase(id)
			return not resting.is_empty()
	return false

# What is working.

func working(slot: String) -> bool:
	return slots.has(slot) and (not away or (slot == "meal" and use_away))

func effect(key: String) -> int:
	return _now.get(key, 0)

func _recount() -> void:
	_now.clear()
	for slot in slots:
		if working(slot):
			var effects: Dictionary = item(slots[slot].id).effects
			for key in effects:
				_now[key] = _now.get(key, 0) + effects[key]

func set_away(s, on: bool) -> void:
	away = on
	_recount()
	s.apply_bonuses()

func set_use_away(s, on: bool) -> bool:
	if use_away == on or not open(s):
		return false
	use_away = on
	_recount()
	return true

# Whole extra steps this tick for an effect that speeds something up by a percent.
func extra(key: String, owner: String = "") -> int:
	var percent := effect(key)
	if percent == 0:
		return 0
	var name := key if owner == "" else owner
	var total: int = carry.get(name, 0) + percent
	carry[name] = total % 100
	return total / 100

# One draw for a chance effect. Nothing is drawn while it is not working.
func roll(s, key: String) -> bool:
	var chance := effect(key)
	if chance <= 0:
		return false
	rolls[key] = rolls.get(key, 0) + 1
	return Geodes.draw(s.heirloom_seed, "farm." + key, rolls[key]) < chance

# A cleared floor has come back: it may gleam.
func respawned(s) -> void:
	gleam_floor = s.mining.floor_number if roll(s, "gleam") else 0

func ore_percent(floor_number: int) -> int:
	return 200 if gleam_floor == floor_number else 100

# Uses up one tick of whatever is working on this clock.
func spend(s, clock: String) -> void:
	for slot in slots.keys():
		if not working(slot) or item(slots[slot].id).clock != clock:
			continue
		slots[slot].left -= 1
		if slots[slot].left <= 0:
			slots.erase(slot)
			_recount()
			s.apply_bonuses()

# The end of one tick of session time. `fought` says a guardian fight used it.
func advance_tick(s, fought: bool) -> void:
	for plot in plots:
		if not plot.is_empty() and plot.left > 0:
			plot.left = maxi(0, plot.left - growth(s))
	if not queue.is_empty():
		queue[0].left -= 1
		if queue[0].left <= 0:
			held[queue[0].id] = item_held(queue[0].id) + 1
			queue.pop_front()
	if not slots.is_empty():
		spend(s, "play")
		if fought:
			spend(s, "fight")

# Words.

static func effect_text(entry: Dictionary) -> String:
	if entry.slot == "flask":
		return Content.FLASKS[entry.instant]
	var parts: Array = []
	for key in entry.effects:
		var words: String = Content.EFFECTS[key]
		parts.append(words % entry.effects[key] if words.contains("%d") else words)
	if entry.has("permanent"):
		parts.append("and +%d%% ore for good, up to %d%%" % [entry.permanent, Content.PERMANENT_CAP])
	return ", ".join(parts)

static func _time_left(entry: Dictionary, ticks: int) -> String:
	var words := Jobs.time_text(ticks)
	match entry.clock:
		"fight": return "%s of guardian fighting" % words
		"combat": return "%s of Bastion combat" % words
	return words

# Lines about what is working that matters on a screen, or "".
func banner(screen: String) -> String:
	var lines: Array = []
	for slot in Content.SLOTS:
		if not slots.has(slot.id):
			continue
		var entry := item(slots[slot.id].id)
		var matters: bool
		match screen:
			"bastion": matters = entry.clock == "combat"
			"guardians": matters = entry.clock == "fight" or entry.effects.has("damage")
			_: matters = entry.clock == "play"
		if matters:
			lines.append("%s: %s · %s left" % [entry.title, effect_text(entry), _time_left(entry, slots[slot.id].left)])
	return "\n".join(lines)

static func _button(text: String, enabled: bool, action: String, args: Dictionary, confirm: String = "") -> Dictionary:
	var out := {"text": text, "enabled": enabled, "action": action, "args": args}
	if confirm != "":
		out["confirm"] = confirm
	return out

func _crops_text(values: Dictionary) -> String:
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
	return sections

func intro(screen: String) -> String:
	if screen == "cultivation":
		return "Plant a culture with ore, come back when it is ripe. Crops keep growing while you are away and never wither."
	return "Crops become meals, tonics and flasks. One meal and one tonic work at a time."

func _plot_section(s) -> Dictionary:
	var rows: Array = []
	for index in range(plot_count(s)):
		var title := "Plot %d" % (index + 1)
		var plot: Dictionary = plots[index]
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
	var rows: Array = []
	var free := -1 # The first empty plot, where planting goes.
	for index in range(plot_count(s)):
		if plots[index].is_empty():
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
	var rows: Array = []
	for slot in Content.SLOTS:
		if slot.id == "flask":
			continue
		var row := {"title": "%s: nothing working" % slot.title, "text": "Use one from the list below.", "buttons": []}
		if slots.has(slot.id):
			var entry := item(slots[slot.id].id)
			row.title = "%s: %s" % [slot.one, entry.title]
			row.text = "%s. %s left, used up by %s." % [effect_text(entry), _time_left(entry, slots[slot.id].left), Content.CLOCKS[entry.clock]]
		rows.append(row)
	var note := "Time away: nothing works and nothing is used up."
	if use_away:
		note = "Time away: the meal keeps working and is used up. Tonics wait."
	rows.append({"title": "While you are away", "text": note, "buttons": [
		_button("Keep meals for playing" if use_away else "Use meals while away", true, "provision_away", {"on": not use_away})]})
	var left := "Pies eaten leave +%d%% ore for good, up to %d%%." % [eaten, Content.PERMANENT_CAP] if eaten > 0 else ""
	return {"title": "Working now", "note": left, "rows": rows}

func _bench_section(s) -> Dictionary:
	var rows: Array = []
	for index in range(queue.size()):
		var work: Dictionary = queue[index]
		var entry := item(work.id)
		var text := "%s left." % Jobs.time_text(work.left) if index == 0 else "Waiting."
		var warning := "Cancel? Crops and materials come back" if refunds(s, index) else "Cancel? Only the crops come back"
		rows.append({"title": entry.title, "text": text, "buttons": [_button("Cancel", true, "provision_cancel", {"index": index}, warning)]})
	if rows.is_empty():
		rows.append({"title": "The bench is free", "text": "Craft something below.", "buttons": []})
	return {"title": "Bench · %d of %d places used" % [queue.size(), bench_room(s)], "note": "", "rows": rows}

func _item_section(s, slot: Dictionary) -> Dictionary:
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

func encode() -> Dictionary:
	var drawn := {}
	for key in rolls:
		drawn[key] = str(rolls[key])
	return {"plots": plots, "crops": crops, "held": held, "queue": queue, "slots": slots, "use_away": use_away, "eaten": eaten, "rolls": drawn, "gleam_floor": gleam_floor, "carry": carry}

static func _whole(value: Variant, low: int, high: int) -> bool:
	return (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT) and value >= low and value <= high and value == floor(value)

static func _amounts(saved: Variant, known: Array, high: int) -> Dictionary:
	var out := {}
	if saved is Dictionary:
		for entry in known:
			if _whole(saved.get(entry.id), 1, high):
				out[entry.id] = int(saved[entry.id])
	return out

# Missing in earlier saves. Whatever cannot be right is left out: none of this is
# a reason to refuse a save.
func restore(saved: Variant) -> void:
	if not saved is Dictionary:
		return
	var ground: Variant = saved.get("plots")
	if ground is Array:
		for index in range(mini(ground.size(), PLOT_MAX)):
			var plot: Variant = ground[index]
			if plot is Dictionary and typeof(plot.get("crop")) == TYPE_STRING and not crop(plot.crop).is_empty():
				var growing := Saved.cut(plot.get("left"), 0, crop(plot.crop).ticks * GROWTH)
				if growing >= 0:
					plots[index] = {"crop": plot.crop, "left": growing}
	# Stores above today's room were gathered and stay.
	crops = _amounts(saved.get("crops"), Content.CROPS, Saved.HELD_MAX)
	held = _amounts(saved.get("held"), Content.ITEMS, Saved.HELD_MAX)
	var line: Variant = saved.get("queue")
	if line is Array:
		for work in line:
			if queue.size() >= QUEUE_KEPT:
				break
			if not (work is Dictionary and typeof(work.get("id")) == TYPE_STRING) or item(work.id).is_empty():
				continue
			var craft := Saved.cut(work.get("left"), 1, item(work.id).craft)
			if craft >= 1 and _whole(work.get("cycle"), 0, 1000000000) and _whole(work.get("tier"), 0, Materials.BARS - 1):
				queue.append({"id": work.id, "left": craft, "cycle": int(work.cycle), "tier": int(work.tier)})
	var worn: Variant = saved.get("slots")
	if worn is Dictionary:
		for slot in ["meal", "tonic"]:
			var one: Variant = worn.get(slot)
			if not (one is Dictionary and typeof(one.get("id")) == TYPE_STRING):
				continue
			var entry := item(one.id)
			if not entry.is_empty() and entry.slot == slot:
				var lasting := Saved.cut(one.get("left"), 1, 2 * entry.ticks)
				if lasting >= 1:
					slots[slot] = {"id": one.id, "left": lasting}
	use_away = saved.get("use_away") is bool and saved.use_away
	if Saved.level(saved.get("eaten")):
		eaten = int(saved.eaten)
	var drawn: Variant = saved.get("rolls")
	if drawn is Dictionary:
		for key in ["crit", "rich", "gleam"]:
			var value: Variant = drawn.get(key)
			if value is String and value.length() <= 18 and value.is_valid_int() and value.to_int() > 0:
				rolls[key] = value.to_int()
	if _whole(saved.get("gleam_floor"), 0, 1000):
		gleam_floor = int(saved.gleam_floor)
	var owed: Variant = saved.get("carry")
	if owed is Dictionary:
		for key in ["speed", "crew", "keg"]:
			if _whole(owed.get(key), 0, 99):
				carry[key] = int(owed[key])
	_recount()
