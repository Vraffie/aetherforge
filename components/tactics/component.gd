extends RefCounted
# Bastion tactics kept between runs: tactic cards and modules found in cleared
# waves, research bought with Marks, the loadout the next run takes along and
# saved presets. A run copies its loadout when it starts (prototype.gd `kit`), so
# changing it here never touches a run already going. Tables: content/tactics.gd.
const Content = preload("res://content/tactics.gd")
const Chance = preload("res://core/chance.gd")
const Saved = preload("res://core/saved.gd")
const LIMIT=Content.LIMIT
const Context=preload("res://contracts/tactics_context.gd")
const UnlocksBalance=preload("res://content/balance/unlocks.gd")
const LOG_SIZE=Content.LOG_SIZE
const THREAT_TEXT=Content.THREAT_TEXT
const PRESETS_KEPT=Content.PRESETS_KEPT # Saved loadouts a save may hold, shown or not.

var _cards: Dictionary = {} # Found tactic cards, id to level.
var _modules: Array[String] = [] # Found modules.
var _research: Array[String] = [] # Bought research.
var _loadout: Dictionary = blank()
var _presets: Array = [] # PRESETS saved loadouts; {} is an empty one.
var _rolls: Dictionary = {"cards": 0, "modules": 0} # Draws made, which seed the next.
var _dry: Dictionary = {"cards": 0, "modules": 0} # Empty draws since the last find.
var _history: Array[String] = []
var _hound_waves: int = 0 # Waves cleared with the hound along.
var _seals: int = 0 # Raid seals held.
var _seal_waves: int = 0 # Waves cleared toward the next seal.
var _lab: Array[String] = [] # Studies waiting; the first one is running.
var _lab_left: int = 0 # Ticks the running study still needs.

func _init() -> void:
	for i in range(Content.PRESETS):
		_presets.append({})

static func blank() -> Dictionary:
	return Content.blank()
func slots() -> int:
	var out := Content.BASE_SLOTS
	for id in ["slot2", "slot3"]:
		if _research.has(id):
			out += 1
	return out

# Sockets of the rings the open tiers have reached.
func open_sockets(context:Context) -> Array[String]:
	var out: Array[String] = []
	for ring in Content.RINGS:
		if context.number("open_tier") >= ring.tier:
			out.append_array(ring.sockets)
	return out

static func ring_of(socket: String) -> Dictionary:
	return Content.ring_of(socket)
func hound_earned(context:Context) -> bool:
	return context.number("best_wave") >= 25

func hound_level() -> int:
	return mini(Content.HOUND_MAX, 1 + _hound_waves / Content.HOUND_WAVES)

func drone_ready(id: String) -> bool:
	return _research.has("bay") and _research.has(id) and not Content.drone(id).is_empty()

# Whether play has earned a power.
func power_open(context:Context, id: String) -> bool:
	var entry := Content.power(id)
	if entry.is_empty():
		return false
	match entry.unlock[0]:
		"best": return context.number("best_wave") >= entry.unlock[1]
		"tier": return context.number("open_tier") >= entry.unlock[1]
	return context.number("waves") >= entry.unlock[1]

static func power_goal(entry: Dictionary) -> String:
	return Content.power_goal(entry)
func usable(context:Context, wanted: Dictionary) -> Dictionary:
	var out := blank()
	if Content.is_target(wanted.get("targeting")):
		out.targeting = wanted.targeting
	for id in wanted.get("cards", []):
		if id is String and _cards.has(id) and not out.cards.has(id) and out.cards.size() < slots():
			out.cards.append(id)
	var sockets: Variant = wanted.get("modules", {})
	if sockets is Dictionary:
		var open := open_sockets(context)
		for socket in sockets:
			var id: Variant = sockets[socket]
			if id is String and _modules.has(id) and open.has(socket) and Content.module(id).socket == socket:
				out.modules[socket] = id
	Content.set_powers(out, Content.powers_of(wanted).filter(func(id: String) -> bool: return power_open(context, id)))
	var helper: Variant = wanted.get("drone", "")
	if helper is String and drone_ready(helper):
		out.drone = helper
	if wanted.get("hound", 0) and hound_earned(context):
		out.hound = hound_level()
	return out

# What the next run takes along.
func kit(context:Context) -> Dictionary:
	var parts := usable(context, _loadout)
	parts["tuned"] = _research.has("tuning")
	parts["lab"] = _research.filter(func(id): return Content.is_lab(id))
	return Content.kit_for(parts, _cards)

# Called once for each wave a run clears.
func wave_cleared(context:Context, wave_number: int) -> void:
	if not context.ready_wave():return
	if _seals < Content.RAID_SEALS:
		_seal_waves += 1
		if _seal_waves >= Content.RAID_WAVES:
			_seal_waves = 0
			_seals += 1
			_note("A raid seal is ready")
	if context.text("mode") == "raid" and wave_number == context.number("raid_last"):
		_roll(context, "cards", Content.CARDS, true)
		_roll(context, "modules", Content.MODULES, true)
		var paid: int = mini(Content.RAID_MARKS * context.number("tier"), LIMIT - context.number("marks"))
		context.credit(paid,true)
		_note("Raid on tier %d won: %d Marks" % [context.number("tier"), paid])
		return
	if context.number("hound") > 0 and _hound_waves < LIMIT:
		_hound_waves += 1
	_roll(context, "cards", Content.CARDS)
	if wave_number % 10 == 0:
		_roll(context, "modules", Content.MODULES)

# `certain` finds without a roll, as a won raid does.
func _roll(context:Context, group: String, table: Array, certain: bool = false) -> void:
	var drop: Dictionary = Content.DROPS[group]
	if _rolls[group] >= LIMIT:
		return
	var draw := Chance.draw(context.number("seed"), "tactics." + group, _rolls[group])
	_rolls[group] += 1
	if not certain and _dry[group] < drop.limit - 1 and draw >= drop.percent:
		_dry[group] += 1
		return
	_dry[group] = 0
	var pool: Array = table.filter(func(entry: Dictionary) -> bool: return not _owned(group, entry.id))
	if pool.is_empty():
		pool = table
	var entry: Dictionary = pool[Chance.draw(context.number("seed"), "tactics.which." + group, _rolls[group]) % pool.size()]
	if group == "cards" and _cards.get(entry.id, 0) < Content.CARD_MAX:
		_cards[entry.id] = _cards.get(entry.id, 0) + 1
		_note("Found %s (level %d)" % [entry.title, _cards[entry.id]])
	elif group == "modules" and not _modules.has(entry.id):
		_modules.append(entry.id)
		_note("Found the %s module" % entry.title)
	else:
		var paid: int = mini(drop.marks, LIMIT - context.number("marks"))
		context.credit(paid,false)
		_note("A spare %s paid %d Marks" % [entry.title, paid])

func _owned(group: String, id: String) -> bool:
	return _cards.has(id) if group == "cards" else _modules.has(id)

func _note(text: String) -> void:
	_history.append(text)
	if _history.size() > LOG_SIZE:
		_history = _history.slice(_history.size() - LOG_SIZE)

# One request from the Tactics screen. `id` is a target, card, module, research
# or preset number (1 to PRESETS). False when nothing changed.
func act(context:Context, op: String, id: String) -> bool:
	match op:
		"target":
			if not Content.TARGETS.has(id):
				return false
			var changed: bool = _loadout.targeting != id
			_loadout.targeting = id
			return context.action("target",id) or changed
		"card":
			if _loadout.cards.has(id):
				_loadout.cards.erase(id)
				return true
			if not _cards.has(id) or usable(context, _loadout).cards.size() >= slots():
				return false
			_loadout.cards = usable(context, _loadout).cards
			_loadout.cards.append(id)
			return true
		"module":
			var socket: String = Content.module(id).get("socket", "")
			if socket == "" or not _modules.has(id) or not open_sockets(context).has(socket):
				return false
			if _loadout.modules.get(socket) == id:
				_loadout.modules.erase(socket)
			else:
				_loadout.modules[socket] = id
			return true
		"research":
			return buy(context, id)
		"power":
			var carried: Array = Content.powers_of(_loadout)
			if carried.has(id):
				carried.erase(id)
				Content.set_powers(_loadout, carried)
				return true
			if not power_open(context, id) or carried.size() >= Content.POWER_SLOTS:
				return false
			carried.append(id)
			Content.set_powers(_loadout, carried)
			return true
		"perk":
			return context.action("perk",id)
		"raid":
			if _seals < 1 or not id.is_valid_int() or not context.action("raid",id):
				return false
			_seals -= 1
			return true
		"drone":
			if id != "" and _loadout.get("drone", "") == id:
				_loadout.drone = ""
				return true
			if not drone_ready(id):
				return false
			_loadout.drone = id
			return true
		"hound":
			if not hound_earned(context):
				return false
			_loadout.hound = 0 if _loadout.get("hound", 0) else 1
			return true
		"save":
			var index := _preset(id)
			if index < 0:
				return false
			_presets[index] = _loadout.duplicate(true)
			return true
		"load":
			var index := _preset(id)
			if index < 0 or _presets[index].is_empty():
				return false
			var wanted := usable(context, _presets[index])
			if wanted == usable(context, _loadout):
				return false
			_loadout = wanted
			context.action("target",wanted.targeting)
			return true
	return false

func _preset(id: String) -> int:
	return id.to_int() - 1 if id.is_valid_int() and id.to_int() >= 1 and id.to_int() <= Content.PRESETS else -1

func can_buy(context:Context, id: String) -> bool:
	var entry := Content.research(id)
	if Content.is_lab(id) and (_lab.has(id) or _lab.size() >= Content.LAB_QUEUE):
		return false
	return not entry.is_empty() and not _research.has(id) and context.number("open_tier") >= entry.tier and context.number("marks") >= entry.marks

func buy(context:Context, id: String) -> bool:
	if not can_buy(context, id):
		return false
	if not context.pay_marks(Content.research(id).marks):return false
	if Content.is_lab(id):
		_lab.append(id)
		if _lab.size() == 1:
			_lab_left = Content.research(id).ticks
		return true
	_research.append(id)
	return true

# --- the screen --------------------------------------------------------------

static func _button(text: String, enabled: bool, op: String, id: String) -> Dictionary:
	return Content._button(text,enabled,op,id)
func view(context:Context) -> Dictionary:
	var now := usable(context, _loadout)
	var next := kit(context)
	var intro := "Your next run starts with this loadout; a run keeps what it started with. Targeting also changes a run that is going."
	# Perks only appear during a run, so say beforehand that they will.
	if not context.flag("active"):
		intro += " Every %d waves, a run offers a perk to choose here." % context.number("perk_every")
	var sections: Array = []
	var top: Array = []
	var aim: Array = []
	for target in Content.TARGETS:
		var choice := _button(target.capitalize(), now.targeting != target or (context.flag("active") and context.map("kit").targeting != target), "target", target)
		choice.selected = now.targeting == target
		aim.append(choice)
	top.append({"title": "Targeting: %s" % now.targeting.capitalize(), "text": Content.TARGET_TEXT[now.targeting], "buttons": aim})
	top.append({"title": "Next run", "text": Content.effects_text(next.effects), "buttons": []})
	if context.flag("active"):
		top.append({"title": "This run", "text": "%s · %s" % [context.map("kit").targeting.capitalize(), Content.effects_text(context.map("kit").effects)], "buttons": []})
	sections.append({"title": "Loadout", "note": "", "rows": top})
	if context.flag("active"):
		var picks: Array = []
		for id in context.list("offer"):
			var perk := Content.perk(id)
			picks.append({"title": perk.title, "text": Content.effects_text(perk.effects), "buttons": [_button("Take", true, "perk", id)]})
		var taken: Array = context.list("perks").map(func(id: String) -> String: return Content.perk(id).title)
		var note := "Taken: %s." % ", ".join(taken) if not taken.is_empty() else "None taken yet."
		note += " Choose one now; it lasts until the run ends." if not context.list("offer").is_empty() else " The next choice comes after wave %d." % ((context.number("wave") - 1) / context.number("perk_every") * context.number("perk_every") + context.number("perk_every"))
		# A waiting choice goes first, so it is on the first screenful.
		sections.insert(0 if not context.list("offer").is_empty() else sections.size(), {"title": "Run perks", "note": note, "rows": picks})

	var rows: Array = []
	for i in range(Content.PRESETS):
		var preset: Dictionary = _presets[i]
		var text := "Empty" if preset.is_empty() else _describe(preset)
		rows.append({"title": "Preset %d" % (i + 1), "text": text, "buttons": [_button("Save here", true, "save", str(i + 1)), _button("Use", not preset.is_empty() and usable(context, preset) != now, "load", str(i + 1))]})
	sections.append({"title": "Presets", "note": "Save a loadout for farming, holding or pushing, and switch in one tap.", "rows": rows})

	rows = []
	for entry in Content.CARDS:
		var level: int = _cards.get(entry.id, 0)
		var on: bool = now.cards.has(entry.id)
		var text := Content.effects_text(Content.card_effects(entry.id, maxi(1, level)))
		if entry.counter != "":
			text += ". Counters %s" % entry.counter
		rows.append({"title": "%s · %s" % [entry.title, "level %d/%d" % [level, Content.CARD_MAX] if level > 0 else "not found"], "text": text,
			"buttons": [_button("Remove" if on else "Equip", level > 0 and (on or now.cards.size() < slots()), "card", entry.id)]})
	var drop: Dictionary = Content.DROPS.cards
	sections.append({"title": "Tactic cards", "note": "%d of %d slots used. %s: %d%% chance of a card, certain within %d more. A copy raises its level; past level %d it pays %d Marks." % [now.cards.size(), slots(), drop.text, drop.percent, drop.limit - _dry.cards, Content.CARD_MAX, drop.marks], "rows": rows})

	rows = []
	var open := open_sockets(context)
	for entry in Content.MODULES:
		var found := _modules.has(entry.id)
		var ring := ring_of(entry.socket)
		var on: bool = now.modules.get(entry.socket) == entry.id
		var text := Content.effects_text(entry.effects)
		if not open.has(entry.socket):
			text += ". The %s opens with tier %d" % [ring.title.to_lower(), ring.tier]
		rows.append({"title": "%s · %s socket%s" % [entry.title, entry.socket, "" if found else " · not found"], "text": text,
			"buttons": [_button("Remove" if on else "Fit", found and open.has(entry.socket), "module", entry.id)]})
	drop = Content.DROPS.modules
	sections.append({"title": "Rings and modules", "note": "Open sockets: %s. %s: %d%% chance of a module, certain within %d more. A copy pays %d Marks." % [", ".join(open), drop.text, drop.percent, drop.limit - _dry.modules, drop.marks], "rows": rows})

	rows = []
	for entry in Content.POWERS:
		var earned := power_open(context, entry.id)
		var on: bool = Content.powers_of(now).has(entry.id)
		var text: String = entry.text % context.number("shock_crowd") if entry.text.contains("%d") else entry.text.replace("%%", "%")
		if not earned:
			text += " " + power_goal(entry) + "."
		rows.append({"title": entry.title + ("" if earned else " · locked"), "text": text, "buttons": [_button("Remove" if on else "Carry", earned, "power", entry.id)]})
	sections.append({"title": "Automatic powers", "note": "Up to %d are carried into each run; each goes off by itself on its own cooldown." % Content.POWER_SLOTS, "rows": rows})

	rows = []
	for entry in Content.DRONES:
		var ready := drone_ready(entry.id)
		var on: bool = now.drone == entry.id
		var effects: Dictionary = entry.effects.duplicate()
		if _research.has("tuning"):
			Content._add(effects, entry.tuned)
		var text: String = entry.text + " " + Content.effects_text(effects) + "."
		if not ready:
			text += " Research the Drone bay and the %s first." % entry.title
		rows.append({"title": entry.title, "text": text, "buttons": [_button("Remove" if on else "Launch", ready, "drone", entry.id)]})
	var hound := hound_earned(context)
	var next_level := Content.HOUND_WAVES - _hound_waves % Content.HOUND_WAVES
	var hound_text := "Catches one strike meant for the core every %d s. Level %d of %d; %s." % [12 - hound_level(), hound_level(), Content.HOUND_MAX, "top level" if hound_level() >= Content.HOUND_MAX else "%d more waves with it to the next" % next_level]
	if not hound:
		hound_text = "Reach wave 25 on any tier to earn it. " + hound_text
	rows.append({"title": "Ember hound · companion", "text": hound_text, "buttons": [_button("Leave home" if now.hound else "Bring along", hound, "hound", "hound")]})
	sections.append({"title": "Drones and companion", "note": "One defense drone flies with a run; mining automatons stay in the mine.", "rows": rows})

	rows = []
	var best: Array = context.list("best")
	for tier_number in range(1, mini(context.number("max_tier"), best.size()) + 1):
		if best[tier_number - 1] >= context.number("raid_last"):
			rows.append({"title": "Raid tier %d" % tier_number, "text": "Waves %d to %d, an elite in every %d. Wins a card, a module and %d Marks." % [context.number("raid_first"), context.number("raid_last"), context.number("raid_elite"), Content.RAID_MARKS * tier_number],
				"buttons": [_button("Raid", _seals > 0 and not context.flag("active"), "raid", str(tier_number))]})
	if rows.is_empty():
		rows.append({"title": "No tier to raid yet", "text": "Reach wave %d on a tier to raid it." % context.number("raid_last"), "buttons": [_button("Raid", false, "raid", "1")]})
	var seal_note := "%d of %d raid seals. One comes with every %d cleared waves%s." % [_seals, Content.RAID_SEALS, Content.RAID_WAVES, "" if _seals >= Content.RAID_SEALS else " (%d more)" % (Content.RAID_WAVES - _seal_waves)]
	sections.append({"title": "Local raids", "note": seal_note, "rows": rows})

	rows = []
	for entry in Content.RESEARCH:
		var owned := _research.has(entry.id)
		var text := "Done" if owned else ("%d Marks" % entry.marks if context.number("open_tier") >= entry.tier else "Open tier %d first" % entry.tier)
		rows.append({"title": entry.title, "text": text, "buttons": [] if owned else [_button("Research", can_buy(context, entry.id), "research", entry.id)]})
	sections.append({"title": "Research", "note": "%d Marks. Paid once, kept through a Reforge." % context.number("marks"), "rows": rows})

	rows = []
	for entry in Content.LAB:
		var done := _research.has(entry.id)
		var at := _lab.find(entry.id)
		var text := "Done"
		if not done:
			if at == 0:
				text = "Running: %d s left" % ceili(_lab_left / 20.0)
			elif at > 0:
				text = "Queued, place %d" % (at + 1)
			else:
				text = "%d Marks, %d min. %s" % [entry.marks, entry.ticks / 1200, Content.effects_text(entry.effects)] if context.number("open_tier") >= entry.tier else "Open tier %d first" % entry.tier
		rows.append({"title": entry.title, "text": text, "buttons": [] if done or at >= 0 else [_button("Queue", can_buy(context, entry.id), "research", entry.id)]})
	sections.append({"title": "Lab", "note": "%d of %d places used. One study runs at a time, also while you are away." % [_lab.size(), Content.LAB_QUEUE], "rows": rows})

	rows = []
	for threat in context.list("threats"):
		rows.append({"title": threat[0].capitalize(), "text": THREAT_TEXT[threat[0]] + " From wave %d." % threat[1], "buttons": []})
	rows.append({"title": "Titan and Siege engine", "text": "Bosses that take turns with the first from wave 50. A Titan wears a carapace (Piercing rounds); a Siege engine strikes past the shield (core health, the hound).", "buttons": []})
	sections.append({"title": "Threats and counters", "note": "", "rows": rows})
	if not _history.is_empty():
		sections.append({"title": "Recent finds", "note": "\n".join(_history.slice(maxi(0, _history.size() - 5))), "rows": []})
	return {"intro": intro, "sections": sections}


func _describe(wanted: Dictionary) -> String:
	var parts: Array[String] = [str(wanted.get("targeting", "")).capitalize()]
	for id in wanted.get("cards", []):
		parts.append(Content.card(id).get("title", id))
	var sockets: Dictionary = wanted.get("modules", {})
	for socket in Content.SOCKETS:
		if sockets.has(socket):
			parts.append(Content.module(sockets[socket]).get("title", sockets[socket]))
	for id in Content.powers_of(wanted):
		parts.append(Content.power(id).get("title", ""))
	if wanted.get("drone", "") != "":
		parts.append(Content.drone(wanted.drone).get("title", ""))
	if wanted.get("hound", 0):
		parts.append("Ember hound")
	return ", ".join(parts)

# --- saving ------------------------------------------------------------------

func encode() -> Dictionary:
	return {"cards": _cards.duplicate(), "modules": _modules.duplicate(), "research": _research.duplicate(), "loadout": _loadout.duplicate(true), "presets": _presets.duplicate(true),
		"rolls": {"cards": str(_rolls.cards), "modules": str(_rolls.modules)}, "dry": _dry.duplicate(), "history": _history.duplicate(), "hound": str(_hound_waves), "seals": _seals, "seal_waves": _seal_waves}.merged({"lab": {"queue": _lab.duplicate(), "left": _lab_left}} if not _lab.is_empty() else {})

static func _whole(value: Variant, low: int, high: int) -> bool:
	return Content._whole(value,low,high)
static func _counter(value: Variant) -> bool:
	return Content._counter(value)
func restore(saved: Variant) -> void:
	if not saved is Dictionary:
		return
	var found: Variant = saved.get("cards")
	if found is Dictionary:
		for id in found:
			# A card above today's top level was found and stays.
			if id is String and not Content.card(id).is_empty() and Saved.level(found[id], 1):
				_cards[id] = int(found[id])
	for key in ["modules", "research"]:
		var list: Variant = saved.get(key)
		if list is Array:
			for id in list:
				var known: bool = id is String and not (Content.module(id) if key == "modules" else Content.research(id)).is_empty()
				var into: Array[String] = _modules if key == "modules" else _research
				if known and not into.has(id):
					into.append(id)
	# After the research list, so a study already finished is not queued again.
	var lab: Variant = saved.get("lab")
	if lab is Dictionary and lab.get("queue") is Array:
		for id in lab.queue:
			if id is String and Content.is_lab(id) and not _lab.has(id) and not _research.has(id) and _lab.size() < Content.LAB_QUEUE:
				_lab.append(id)
		if not _lab.is_empty():
			# The time left belongs to the saved first study; any other first study starts from the top.
			var left: Variant = lab.get("left") if lab.queue[0] is String and lab.queue[0] == _lab[0] else Content.research(_lab[0]).ticks
			_lab_left = clampi(int(left) if (left is int or left is float) else 0, 1, Content.research(_lab[0]).ticks)
	_loadout = _parse_loadout(saved.get("loadout"))
	var kept: Variant = saved.get("presets")
	if kept is Array:
		for i in range(mini(kept.size(), PRESETS_KEPT)):
			if i == _presets.size():
				_presets.append({})
			_presets[i] = _parse_loadout(kept[i]) if kept[i] is Dictionary and not kept[i].is_empty() else {}
	var counts: Variant = saved.get("rolls")
	var empties: Variant = saved.get("dry")
	for group in Content.DROPS:
		if counts is Dictionary and _counter(counts.get(group)):
			_rolls[group] = counts[group].to_int()
		var misses := Saved.cut(empties.get(group), 0, Content.DROPS[group].limit - 1) if empties is Dictionary else -1
		if misses >= 0:
			_dry[group] = misses
	if Saved.level(saved.get("seals")):
		_seals = int(saved.seals)
	var waves := Saved.cut(saved.get("seal_waves"), 0, Content.RAID_WAVES - 1)
	if waves >= 0:
		_seal_waves = waves
	if _counter(saved.get("hound")):
		_hound_waves = saved.hound.to_int()
	var notes: Variant = saved.get("history")
	if notes is Array:
		for note in notes.slice(maxi(0, notes.size() - LOG_SIZE)):
			if note is String and note.length() <= 80:
				_history.append(note)

# A saved loadout with only known parts. Ownership is checked when it is used.
static func _parse_loadout(saved: Variant) -> Dictionary:
	return Content._loadout(saved)

func cards()->Dictionary:return _cards.duplicate(true)

func modules()->Array[String]:return _modules.duplicate(true)

func research()->Array[String]:return _research.duplicate(true)

func loadout()->Dictionary:return _loadout.duplicate(true)

func presets()->Array:return _presets.duplicate(true)

func rolls()->Dictionary:return _rolls.duplicate(true)

func dry()->Dictionary:return _dry.duplicate(true)

func history()->Array[String]:return _history.duplicate(true)

func hound_waves()->int:return _hound_waves

func seals()->int:return _seals

func seal_waves()->int:return _seal_waves

func unlocked(context:Context)->bool:
	return context.number("waves")>=UnlocksBalance.tactics_waves or not _cards.is_empty() or not _modules.is_empty()
func reforge_policy()->String:return "kept"
func advance(ticks:int)->bool:
	if _lab.is_empty() or ticks <= 0:
		return false
	_lab_left -= ticks
	while _lab_left <= 0 and not _lab.is_empty():
		var carry := -_lab_left
		_research.append(_lab.pop_front())
		_lab_left = 0 if _lab.is_empty() else Content.research(_lab[0]).ticks - carry
		_note("Study finished")
	return true
