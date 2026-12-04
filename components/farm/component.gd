extends RefCounted
## Cultivation, bench and provision owner. Neighbours use only public capabilities.
signal effects_changed
signal venture_effects_changed
const Content=preload("res://content/farm.gd")
const Chance=preload("res://core/chance.gd")
const Materials=preload("res://content/materials.gd")
const Saved=preload("res://core/saved.gd")
const Context=preload("res://contracts/farm_context.gd")
const Ledger=preload("res://contracts/resource_ledger.gd")
const Lane=preload("res://contracts/resource_lane.gd")
const LIMIT: int=Content.LIMIT
const PLOT_MAX: int=Content.PLOT_MAX
const BURNER_MAX: int=Content.BURNER_MAX
const QUEUE_KEPT: int=Content.QUEUE_KEPT
const GROWTH: int=Content.GROWTH
const LAMP_PERCENT: int=Content.LAMP_PERCENT
var _plots: Array = [] # One entry for each plot there can be: {} or {crop, left}.
var _crops: Dictionary = {} # Crop id to amount.
var _held: Dictionary = {} # Item id to amount.
var _queue: Array = [] # The bench, first in line working: {id, left, cycle, tier}, plus `paid` (a saved receipt) for recipes with `inputs`.
var _recipes: Dictionary = {} # Extra or replacing recipes by id, for composition tests. Production passes none.
var _slots: Dictionary = {} # Slot id to {id, left}.
var _use_away: bool = false # Whether a meal keeps working, and being used up, while away.
var _away: bool = false # Set while time away is credited. Never saved.
var _eaten: int = 0 # Percent ore left behind by pies.
var _rolls: Dictionary = {} # Chance effect to draws made.
var _gleam_floor: int = 0 # The floor that gleams, or 0.
var _carry: Dictionary = {} # Effect to hundredths of an extra step owed.
var _now: Dictionary = {} # Effect to amount from what is working.

func _init(recipes: Dictionary = {}) -> void:
	_recipes=recipes.duplicate(true)
	for i in range(PLOT_MAX):
		_plots.append({})

func _yield(entry: Dictionary) -> int:
	return maxi(1, int(entry.get("yields", 1)))

func _recipe(id: String) -> Dictionary:
	return _recipes[id] if _recipes.has(id) else Content.item(id)

func crop_held(id: String) -> int:
	return _crops.get(id, 0)

func item_held(id: String) -> int:
	return _held.get(id, 0)

func open(context: Context) -> bool:
	return bool(context.value("open"))

func plot_count(context: Context) -> int:
	return mini(PLOT_MAX, Content.PLOTS + context.value("rank","farm_plots"))

func bench_room(context: Context) -> int:
	return 1 + context.value("rank","farm_burner")

func growth(context: Context) -> int:
	return GROWTH + LAMP_PERCENT * context.value("rank","farm_lamps")

# Plots.

func known(context: Context, entry: Dictionary) -> bool:
	return not entry.is_empty() and open(context) and context.value("best_floor") >= entry.floor and (not entry.get("chain", false) or chain_open(context))

# The common gate of the supply chains: a Reforge, Great Heirlooms and an owned crew.
func chain_open(context: Context) -> bool:
	return context.value("chain") == 1

func can_plant(context: Context, plot: int, id: String) -> bool:
	var entry := Content.crop(id)
	return plot >= 0 and plot < plot_count(context) and _plots[plot].is_empty() and known(context, entry) and context.costs.can_pay({"ore": entry.ore})

func plant(context: Context, plot: int, id: String) -> bool:
	if not can_plant(context, plot, id):
		return false
	var entry := Content.crop(id)
	if not context.costs.pay({"ore": entry.ore}): return false
	_plots[plot] = {"crop": id, "left": entry.ticks * GROWTH}
	return true

func ripe(plot: int) -> bool:
	return plot >= 0 and plot < PLOT_MAX and not _plots[plot].is_empty() and _plots[plot].left == 0

# A harvest that would not fit waits on the plot.

func can_harvest(plot: int) -> bool:
	return ripe(plot) and crop_held(_plots[plot].crop) + Content.crop(_plots[plot].crop).yields <= Content.CROP_LIMIT

func harvest(context: Context, plot: int) -> bool:
	if not can_harvest(plot):
		return false
	var id: String = _plots[plot].crop
	_crops[id] = crop_held(id) + Content.crop(id).yields
	_plots[plot] = {}
	return true

func can_replant(context: Context, plot: int) -> bool:
	return can_harvest(plot) and plot < plot_count(context) and known(context, Content.crop(_plots[plot].crop)) and context.costs.can_pay({"ore": Content.crop(_plots[plot].crop).ore})

func replant(context: Context, plot: int) -> bool:
	if not can_replant(context, plot):
		return false
	var id: String = _plots[plot].crop
	var old_plots: Array=_plots.duplicate(true)
	var old_crops: Dictionary=_crops.duplicate(true)
	harvest(context, plot)
	if plant(context, plot, id): return true
	_plots=old_plots
	_crops=old_crops
	return false

# Clears a growing plot. Nothing comes back.

func uproot(plot: int) -> bool:
	if plot < 0 or plot >= PLOT_MAX or _plots[plot].is_empty() or ripe(plot):
		return false
	_plots[plot] = {}
	return true

# The bench.

func queued(id: String) -> int:
	return _queue.filter(func(entry: Dictionary) -> bool: return entry.id == id).size()

func has_crops(entry: Dictionary) -> bool:
	for id in entry.crops:
		if crop_held(id) < entry.crops[id]:
			return false
	return true

func can_craft(context: Context, id: String) -> bool:
	var entry := _recipe(id)
	if not (known(context, entry) and _queue.size() < bench_room(context) and item_held(id) + queued(id) * _yield(entry) + _yield(entry) <= Content.ITEM_LIMIT):
		return false
	if entry.has("inputs"):
		return _ledger(context).can_pay(entry.inputs, context.value("tier"))
	return has_crops(entry) and context.costs.can_pay(entry.cost)

# Own crop and item stock as ledger lanes, so a recipe with `inputs` is paid and refunded
# in one atomic transaction with the neighbours' stocks. Both are kept through a Reforge.
func _ledger(context: Context) -> Ledger:
	return context.ledger.with_lane("crop",_lane("crop")).with_lane("item",_lane("item"))

func _lane(kind: String) -> Lane:
	return Lane.new(
		func(key: String) -> int: return crop_held(key) if kind=="crop" else item_held(key),
		func(key: String) -> int: return stock_room(kind,key),
		func(key: String, amount: int) -> bool: return stock_take(kind,key,amount),
		func(key: String, amount: int) -> bool: return stock_give(kind,key,amount),
		true)

# The stock port the ledger uses (kind "crop" or "item"): whole amounts, never below zero,
# never past the limit. Items waiting on the bench count against their own limit.
func stock_room(kind: String, id: String) -> int:
	# A crop stock may already sit above the limit (an older save or a retune), and a refund
	# must still return exactly what was taken, so the crop room is only bounded by overflow.
	if kind=="crop": return 9223372036854775807-crop_held(id) if not Content.crop(id).is_empty() else 0
	if kind=="item": return maxi(0, Content.ITEM_LIMIT-item_held(id)-queued(id)*_yield(_recipe(id))) if not _recipe(id).is_empty() else 0
	return 0

func stock_take(kind: String, id: String, amount: int) -> bool:
	if amount<0 or not (kind=="crop" or kind=="item"): return false
	return _move(_crops if kind=="crop" else _held,id,-amount)

func stock_give(kind: String, id: String, amount: int) -> bool:
	if amount<0 or amount>stock_room(kind,id): return false
	return _move(_crops if kind=="crop" else _held,id,amount)

# Adds a signed amount to one stock, never below zero, dropping an emptied entry.
func _move(stock: Dictionary, key: String, change: int) -> bool:
	var now: int=stock.get(key,0)
	if now+change<0: return false
	if now+change==0: stock.erase(key)
	else: stock[key]=now+change
	return true

func craft(context: Context, id: String) -> bool:
	if not can_craft(context, id):
		return false
	var entry := _recipe(id)
	if entry.has("inputs"):
		var epoch: int=context.value("epoch")
		var receipt: Dictionary=_ledger(context).pay(entry.inputs, context.value("tier"), id, epoch)
		if receipt.is_empty():
			return false
		_queue.append({"id": id, "left": entry.craft, "cycle": epoch, "tier": context.value("tier"), "paid": Ledger.encode(receipt)})
		return true
	var before: Dictionary=_crops.duplicate(true)
	for name in entry.crops:
		_crops[name] -= entry.crops[name]
	if not context.costs.pay(entry.cost):
		_crops=before
		return false
	_queue.append({"id": id, "left": entry.craft, "cycle": context.value("epoch"), "tier": context.value("tier")})
	return true

# Whether cancelling gives back the ore and bars: a Reforge since the start has
# already settled those.

func refunds(context: Context, index: int) -> bool:
	if _recipe(_queue[index].id).has("inputs") and Ledger.decode(_queue[index].get("paid"), _queue[index].id).is_empty():
		return false
	return _queue[index].cycle == context.value("epoch")

# Whether this work is paid by receipt and has none left that can be read.
func lost_receipt(index: int) -> bool:
	return index>=0 and index<_queue.size() and _recipe(_queue[index].id).has("inputs") and Ledger.decode(_queue[index].get("paid"), _queue[index].id).is_empty()

# What cancelling would return, as [{id, amount}], read from the receipt; null when the
# work has no receipt (the shipped recipes, which refund by price) or it cannot be read.
func refund_lines(context: Context, index: int) -> Variant:
	if index<0 or index>=_queue.size() or not _recipe(_queue[index].id).has("inputs"): return null
	var receipt: Dictionary=Ledger.decode(_queue[index].get("paid"), _queue[index].id)
	if receipt.is_empty(): return null
	var out: Array=[]
	for line in receipt.lines:
		if line.keep or receipt.epoch==context.value("epoch"): out.append({"id": line.id, "amount": line.amount})
	return out

func cancel(context: Context, index: int) -> bool:
	if not context.has_facts() or index < 0 or index >= _queue.size():
		return false
	var work: Dictionary = _queue[index]
	var entry := _recipe(work.id)
	if entry.has("inputs"):
		# Paid by receipt: it alone says what returns. A refund that cannot be paid in
		# full changes nothing and keeps the work and its receipt. A missing or damaged
		# receipt cannot be refunded safely, so the cancel is refused and the work finishes.
		var receipt: Dictionary=Ledger.decode(work.get("paid"), work.id)
		if receipt.is_empty(): return false
		# The work leaves the bench first, so its own queued output no longer takes up room
		# when it is also one of its inputs. It goes back where it was if the refund fails.
		_queue.remove_at(index)
		if _ledger(context).refund(receipt, context.value("epoch")).is_empty():
			_queue.insert(index,work)
			return false
		return true
	if refunds(context,index) and not context.can_refund(entry.cost,work.tier): return false
	for name in entry.crops:
		_crops[name] = maxi(crop_held(name), mini(Content.CROP_LIMIT, crop_held(name) + entry.crops[name]))
	if refunds(context, index):
		for kind in entry.cost:
			var amount: int = entry.cost[kind]
			context.refund(kind,amount,work.tier)
	_queue.remove_at(index)
	return true

# Using.

# The item whose time would be lost by using this one, or "".

func replaces(id: String) -> String:
	var entry := _recipe(id)
	if entry.is_empty() or not _slots.has(entry.slot) or _slots[entry.slot].id == id:
		return ""
	return _slots[entry.slot].id

# "" when it can be used, otherwise why not. Replacing is asked about separately.

func use_refusal(context: Context, id: String) -> String:
	var entry := _recipe(id)
	if entry.is_empty() or not open(context) or item_held(id) == 0:
		return "None held"
	if entry.slot == "material":
		return "Not usable alone"
	if entry.slot == "flask":
		return "" if _flask(context, entry, false) else "Nothing for it to do"
	if _slots.has(entry.slot) and _slots[entry.slot].id == id and _slots[entry.slot].left > entry.ticks:
		return "Already topped up"
	return ""

# The same item again adds its time, up to twice over. Another item in the slot is
# replaced only when asked for.

func use(context: Context, id: String, replace: bool) -> bool:
	if use_refusal(context, id) != "" or (replaces(id) != "" and not replace):
		return false
	var entry := _recipe(id)
	var before: Dictionary=_held.duplicate(true)
	_held[id] -= 1
	if _held[id] == 0:
		_held.erase(id)
	if entry.slot == "flask":
		if _flask(context, entry, true): return true
		_held=before
		return false
	if _slots.has(entry.slot) and _slots[entry.slot].id == id:
		_slots[entry.slot].left += entry.ticks
	else:
		_slots[entry.slot] = {"id": id, "left": entry.ticks}
	_recount()
	_eaten = maxi(_eaten, mini(Content.PERMANENT_CAP, _eaten + entry.get("permanent", 0)))
	venture_effects_changed.emit()
	return true

# Does what a flask does, or only says whether it would do anything.

func _flask(context: Context, entry: Dictionary, apply: bool) -> bool:
	match entry.instant:
		"forge":
			if context.value("forge_remaining")==0: return false
			return context.operation("forge",entry.amount,apply)
		"kegs":
			if not bool(context.value("kegs_open")) or context.value("keg_room")<=0: return false
			return context.operation("kegs",0,apply)
		"work": return context.operation("work",entry.amount,apply)
		"arcane": return context.operation("arcane",0,apply)
	return false

func working(slot: String) -> bool:
	return _slots.has(slot) and (not _away or (slot == "meal" and _use_away))

func effect(key: String) -> int:
	return _now.get(key, 0)

func _recount() -> void:
	_now.clear()
	for slot in _slots:
		if working(slot):
			var effects: Dictionary = _recipe(_slots[slot].id).effects
			for key in effects:
				_now[key] = _now.get(key, 0) + effects[key]

func set_away(context: Context, on: bool) -> void:
	_away = on
	_recount()
	effects_changed.emit()

func set_use_away(context: Context, on: bool) -> bool:
	if _use_away == on or not open(context):
		return false
	_use_away = on
	_recount()
	return true

# Whole extra steps this tick for an effect that speeds something up by a percent.

func extra(key: String, owner: String = "") -> int:
	var percent := effect(key)
	if percent == 0:
		return 0
	var name := key if owner == "" else owner
	var total: int = _carry.get(name, 0) + percent
	_carry[name] = total % 100
	return total / 100

# One draw for a chance effect. Nothing is drawn while it is not working.

func roll(context: Context, key: String) -> bool:
	if not context.has_facts(): return false
	var chance := effect(key)
	if chance <= 0:
		return false
	_rolls[key] = _rolls.get(key, 0) + 1
	return Chance.draw(context.value("seed"), "farm." + key, _rolls[key]) < chance

# A cleared floor has come back: it may gleam.

func respawned(context: Context) -> void:
	_gleam_floor = context.value("floor") if roll(context, "gleam") else 0

func ore_percent(floor_number: int) -> int:
	return 200 if _gleam_floor == floor_number else 100

# Uses up one tick of whatever is working on this clock.

func spend(context: Context, clock: String) -> void:
	for slot in _slots.keys():
		if not working(slot) or _recipe(_slots[slot].id).clock != clock:
			continue
		_slots[slot].left -= 1
		if _slots[slot].left <= 0:
			_slots.erase(slot)
			_recount()
			effects_changed.emit()

# The end of one tick of session time. `fought` says a guardian fight used it.

func advance_tick(context: Context, fought: bool) -> void:
	for plot in _plots:
		if not plot.is_empty() and plot.left > 0:
			plot.left = maxi(0, plot.left - growth(context))
	if not _queue.is_empty():
		_queue[0].left -= 1
		if _queue[0].left <= 0:
			_held[_queue[0].id] = mini(maxi(item_held(_queue[0].id), Content.ITEM_LIMIT), item_held(_queue[0].id) + _yield(_recipe(_queue[0].id)))
			_queue.pop_front()
	if not _slots.is_empty():
		spend(context, "play")
		if fought:
			spend(context, "fight")

# Words.

func encode() -> Dictionary:
	var drawn := {}
	for key in _rolls:
		drawn[key] = str(_rolls[key])
	return {"plots": _plots.duplicate(true), "crops": _crops.duplicate(true), "held": _held.duplicate(true), "queue": _queue.duplicate(true), "slots": _slots.duplicate(true), "use_away": _use_away, "eaten": _eaten, "rolls": drawn, "gleam_floor": _gleam_floor, "carry": _carry.duplicate(true)}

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
			if plot is Dictionary and typeof(plot.get("crop")) == TYPE_STRING and not Content.crop(plot.crop).is_empty():
				var growing := Saved.cut(plot.get("left"), 0, Content.crop(plot.crop).ticks * GROWTH)
				if growing >= 0:
					_plots[index] = {"crop": plot.crop, "left": growing}
	# Stores above today's room were gathered and stay.
	_crops = _amounts(saved.get("crops"), Content.CROPS, Saved.HELD_MAX)
	_held = _amounts(saved.get("held"), Content.ITEMS + Content.materials() + _recipes.values(), Saved.HELD_MAX)
	var line: Variant = saved.get("queue")
	if line is Array:
		for work in line:
			if _queue.size() >= QUEUE_KEPT:
				break
			if not (work is Dictionary and typeof(work.get("id")) == TYPE_STRING) or _recipe(work.id).is_empty():
				continue
			var craft := Saved.cut(work.get("left"), 1, _recipe(work.id).craft)
			if craft >= 1 and _whole(work.get("cycle"), 0, 1000000000) and _whole(work.get("tier"), 0, Materials.BARS - 1):
				var placed := {"id": work.id, "left": craft, "cycle": int(work.cycle), "tier": int(work.tier)}
				if _recipe(work.id).has("inputs"):
					# Optional. A receipt for another time, or one that cannot be right, is left out.
					var receipt := Ledger.decode(work.get("paid"), work.id)
					if not receipt.is_empty() and receipt.epoch == placed.cycle:
						placed.paid = Ledger.encode(receipt)
				_queue.append(placed)
	var worn: Variant = saved.get("slots")
	if worn is Dictionary:
		for slot in ["meal", "tonic"]:
			var one: Variant = worn.get(slot)
			if not (one is Dictionary and typeof(one.get("id")) == TYPE_STRING):
				continue
			var entry := _recipe(one.id)
			if not entry.is_empty() and entry.slot == slot:
				var lasting := Saved.cut(one.get("left"), 1, 2 * entry.ticks)
				if lasting >= 1:
					_slots[slot] = {"id": one.id, "left": lasting}
	_use_away = saved.get("use_away") is bool and saved.use_away
	if Saved.level(saved.get("eaten")):
		_eaten = int(saved.eaten)
	var drawn: Variant = saved.get("rolls")
	if drawn is Dictionary:
		for key in ["crit", "rich", "gleam"]:
			var value: Variant = drawn.get(key)
			if value is String and value.length() <= 18 and value.is_valid_int() and value.to_int() > 0:
				_rolls[key] = value.to_int()
	if _whole(saved.get("gleam_floor"), 0, 1000):
		_gleam_floor = int(saved.gleam_floor)
	var owed: Variant = saved.get("carry")
	if owed is Dictionary:
		for key in ["speed", "crew", "keg"]:
			if _whole(owed.get(key), 0, 99):
				_carry[key] = int(owed[key])
	_recount()

func state_view() -> Dictionary:
	return {"plots":_plots.duplicate(true),"crops":_crops.duplicate(true),"held":_held.duplicate(true),"queue":_queue.duplicate(true),"slots":_slots.duplicate(true),"use_away":_use_away,"away":_away,"eaten":_eaten,"rolls":_rolls.duplicate(true),"gleam_floor":_gleam_floor,"carry":_carry.duplicate(true)}
func permanent_ore() -> int:
	return _eaten
func refresh() -> void:
	_recount()
func actions() -> Array[String]:
	return ["farm_plant","farm_harvest","farm_replant","farm_uproot","provision_craft","provision_cancel","provision_use","provision_away"]
# Ticks that can pass in one go with nothing crafted and no working item used
# up. Fights are never skipped, so the fight clock is not counted.
func quiet_ticks() -> int:
	var most: int = 1 << 40
	if not _queue.is_empty():
		most = mini(most, _queue[0].left - 1)
	for slot in _slots:
		if working(slot) and _recipe(_slots[slot].id).clock == "play":
			most = mini(most, _slots[slot].left - 1)
	return maxi(0, most)
# The same as `ticks` quiet calls of advance_tick, in one step.
func skip(context: Context, ticks: int) -> void:
	var step := mini(ticks, quiet_ticks())
	if step <= 0:
		return
	for plot in _plots:
		if not plot.is_empty() and plot.left > 0:
			plot.left = maxi(0, plot.left - growth(context) * step)
	if not _queue.is_empty():
		_queue[0].left -= step
	for slot in _slots:
		if working(slot) and _recipe(_slots[slot].id).clock == "play":
			_slots[slot].left -= step
func advance(ticks: int, context: Context, fought: bool = false) -> bool:
	if ticks<0: return false
	for tick in range(ticks): advance_tick(context,fought)
	return true
func reforge_policy() -> Dictionary:
	return {"kept":[Content.SAVE_KEY],"reset":[]}
