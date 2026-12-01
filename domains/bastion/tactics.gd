extends RefCounted
# Bastion tactics kept between runs: tactic cards and modules found in cleared
# waves, research bought with Marks, the loadout the next run takes along and
# saved presets. A run copies its loadout when it starts (prototype.gd `kit`), so
# changing it here never touches a run already going. Tables: content/tactics.gd.
const Content = preload("res://content/tactics.gd")
const Geodes = preload("res://domains/vault/geodes.gd")
const Saved = preload("res://core/saved.gd")
const LIMIT: int = 9223372036854775807
const LOG_SIZE: int = 12
const PRESETS_KEPT: int = 100 # Saved loadouts a save may hold, shown or not.

var cards: Dictionary = {} # Found tactic cards, id to level.
var modules: Array[String] = [] # Found modules.
var research: Array[String] = [] # Bought research.
var loadout: Dictionary = blank()
var presets: Array = [] # PRESETS saved loadouts; {} is an empty one.
var rolls: Dictionary = {"cards": 0, "modules": 0} # Draws made, which seed the next.
var dry: Dictionary = {"cards": 0, "modules": 0} # Empty draws since the last find.
var history: Array[String] = []
var hound_waves: int = 0 # Waves cleared with the hound along.
var seals: int = 0 # Raid seals held.
var seal_waves: int = 0 # Waves cleared toward the next seal.

func _init() -> void:
	for i in range(Content.PRESETS):
		presets.append({})

static func blank() -> Dictionary:
	return {"targeting": Content.TARGETS[0], "cards": [], "modules": {}, "power": "", "drone": "", "hound": 0}

func slots() -> int:
	var out := Content.BASE_SLOTS
	for id in ["slot2", "slot3"]:
		if research.has(id):
			out += 1
	return out

# Sockets of the rings the open tiers have reached.
func open_sockets(s) -> Array[String]:
	var out: Array[String] = []
	for ring in Content.RINGS:
		if s.bastion.unlocked_tier() >= ring.tier:
			out.append_array(ring.sockets)
	return out

static func ring_of(socket: String) -> Dictionary:
	for ring in Content.RINGS:
		if ring.sockets.has(socket):
			return ring
	return {}

func hound_earned(s) -> bool:
	return s.bastion.best.max() >= 25

func hound_level() -> int:
	return mini(Content.HOUND_MAX, 1 + hound_waves / Content.HOUND_WAVES)

func drone_ready(id: String) -> bool:
	return research.has("bay") and research.has(id) and not Content.drone(id).is_empty()

# Whether play has earned a power.
func power_open(s, id: String) -> bool:
	var entry := Content.power(id)
	if entry.is_empty():
		return false
	match entry.unlock[0]:
		"best": return s.bastion.best.max() >= entry.unlock[1]
		"tier": return s.bastion.unlocked_tier() >= entry.unlock[1]
	return s.bastion.cleared_waves >= entry.unlock[1]

static func power_goal(entry: Dictionary) -> String:
	match entry.unlock[0]:
		"best": return "Reach wave %d on any tier" % entry.unlock[1]
		"tier": return "Open tier %d" % entry.unlock[1]
	return "Clear %d waves in all" % entry.unlock[1]

# The part of a wanted loadout that can be used now: found items, open sockets,
# no more cards than the slots.
func usable(s, wanted: Dictionary) -> Dictionary:
	var out := blank()
	if Content.is_target(wanted.get("targeting")):
		out.targeting = wanted.targeting
	for id in wanted.get("cards", []):
		if id is String and cards.has(id) and not out.cards.has(id) and out.cards.size() < slots():
			out.cards.append(id)
	var sockets: Variant = wanted.get("modules", {})
	if sockets is Dictionary:
		var open := open_sockets(s)
		for socket in sockets:
			var id: Variant = sockets[socket]
			if id is String and modules.has(id) and open.has(socket) and Content.module(id).socket == socket:
				out.modules[socket] = id
	var power: Variant = wanted.get("power", "")
	if power is String and power_open(s, power):
		out.power = power
	var helper: Variant = wanted.get("drone", "")
	if helper is String and drone_ready(helper):
		out.drone = helper
	if wanted.get("hound", 0) and hound_earned(s):
		out.hound = hound_level()
	return out

# What the next run takes along.
func kit(s) -> Dictionary:
	var parts := usable(s, loadout)
	parts["tuned"] = research.has("tuning")
	return Content.kit_for(parts, cards)

# Called once for each wave a run clears.
func wave_cleared(s, wave_number: int) -> void:
	if seals < Content.RAID_SEALS:
		seal_waves += 1
		if seal_waves >= Content.RAID_WAVES:
			seal_waves = 0
			seals += 1
			_note("A raid seal is ready")
	if s.bastion.mode == "raid" and wave_number == s.bastion.RAID_LAST:
		_roll(s, "cards", Content.CARDS, true)
		_roll(s, "modules", Content.MODULES, true)
		var paid: int = mini(Content.RAID_MARKS * s.bastion.tier, LIMIT - s.bastion.marks)
		s.bastion.marks += paid
		s.bastion.run_marks += paid
		if not s.bastion.summary.is_empty():
			s.bastion.summary.marks = s.bastion.run_marks
		s.stats.add("marks", paid)
		_note("Raid on tier %d won: %d Marks" % [s.bastion.tier, paid])
		return
	if s.bastion.kit.effects.get("hound", 0) > 0 and hound_waves < LIMIT:
		hound_waves += 1
	_roll(s, "cards", Content.CARDS)
	if wave_number % 10 == 0:
		_roll(s, "modules", Content.MODULES)

# `certain` finds without a roll, as a won raid does.
func _roll(s, group: String, table: Array, certain: bool = false) -> void:
	var drop: Dictionary = Content.DROPS[group]
	if rolls[group] >= LIMIT:
		return
	var draw := Geodes.draw(s.heirloom_seed, "tactics." + group, rolls[group])
	rolls[group] += 1
	if not certain and dry[group] < drop.limit - 1 and draw >= drop.percent:
		dry[group] += 1
		return
	dry[group] = 0
	var pool: Array = table.filter(func(entry: Dictionary) -> bool: return not _owned(group, entry.id))
	if pool.is_empty():
		pool = table
	var entry: Dictionary = pool[Geodes.draw(s.heirloom_seed, "tactics.which." + group, rolls[group]) % pool.size()]
	if group == "cards" and cards.get(entry.id, 0) < Content.CARD_MAX:
		cards[entry.id] = cards.get(entry.id, 0) + 1
		_note("Found %s (level %d)" % [entry.title, cards[entry.id]])
	elif group == "modules" and not modules.has(entry.id):
		modules.append(entry.id)
		_note("Found the %s module" % entry.title)
	else:
		var paid: int = mini(drop.marks, LIMIT - s.bastion.marks)
		s.bastion.marks += paid
		s.stats.add("marks", paid)
		_note("A spare %s paid %d Marks" % [entry.title, paid])

func _owned(group: String, id: String) -> bool:
	return cards.has(id) if group == "cards" else modules.has(id)

func _note(text: String) -> void:
	history.append(text)
	if history.size() > LOG_SIZE:
		history = history.slice(history.size() - LOG_SIZE)

# One request from the Tactics screen. `id` is a target, card, module, research
# or preset number (1 to PRESETS). False when nothing changed.
func act(s, op: String, id: String) -> bool:
	match op:
		"target":
			if not Content.TARGETS.has(id):
				return false
			var changed: bool = loadout.targeting != id
			loadout.targeting = id
			return s.bastion.set_targeting(id) or changed
		"card":
			if loadout.cards.has(id):
				loadout.cards.erase(id)
				return true
			if not cards.has(id) or usable(s, loadout).cards.size() >= slots():
				return false
			loadout.cards = usable(s, loadout).cards
			loadout.cards.append(id)
			return true
		"module":
			var socket: String = Content.module(id).get("socket", "")
			if socket == "" or not modules.has(id) or not open_sockets(s).has(socket):
				return false
			if loadout.modules.get(socket) == id:
				loadout.modules.erase(socket)
			else:
				loadout.modules[socket] = id
			return true
		"research":
			return buy(s, id)
		"power":
			if id != "" and loadout.get("power", "") == id:
				loadout.power = ""
				return true
			if not power_open(s, id):
				return false
			loadout.power = id
			return true
		"perk":
			return s.bastion.take_perk(id)
		"raid":
			if seals < 1 or not id.is_valid_int() or not s.start_raid(id.to_int()):
				return false
			seals -= 1
			return true
		"drone":
			if id != "" and loadout.get("drone", "") == id:
				loadout.drone = ""
				return true
			if not drone_ready(id):
				return false
			loadout.drone = id
			return true
		"hound":
			if not hound_earned(s):
				return false
			loadout.hound = 0 if loadout.get("hound", 0) else 1
			return true
		"save":
			var index := _preset(id)
			if index < 0:
				return false
			presets[index] = loadout.duplicate(true)
			return true
		"load":
			var index := _preset(id)
			if index < 0 or presets[index].is_empty():
				return false
			var wanted := usable(s, presets[index])
			if wanted == usable(s, loadout):
				return false
			loadout = wanted
			s.bastion.set_targeting(wanted.targeting)
			return true
	return false

func _preset(id: String) -> int:
	return id.to_int() - 1 if id.is_valid_int() and id.to_int() >= 1 and id.to_int() <= Content.PRESETS else -1

func can_buy(s, id: String) -> bool:
	var entry := Content.research(id)
	return not entry.is_empty() and not research.has(id) and s.bastion.unlocked_tier() >= entry.tier and s.bastion.marks >= entry.marks

func buy(s, id: String) -> bool:
	if not can_buy(s, id):
		return false
	s.bastion.marks -= Content.research(id).marks
	research.append(id)
	return true

# --- the screen --------------------------------------------------------------

static func _button(text: String, enabled: bool, op: String, id: String) -> Dictionary:
	return {"text": text, "enabled": enabled, "selected": false, "action": "tactics", "args": {"op": op, "id": id}}

func view(s) -> Dictionary:
	var now := usable(s, loadout)
	var next := kit(s)
	var b = s.bastion
	var intro := "Your next run starts with this loadout; a run keeps what it started with. Targeting also changes a run that is going."
	# Perks only appear during a run, so say beforehand that they will.
	if not b.has_active_run():
		intro += " Every %d waves, a run offers a perk to choose here." % b.PERK_EVERY
	var sections: Array = []
	var top: Array = []
	var aim: Array = []
	for target in Content.TARGETS:
		var choice := _button(target.capitalize(), now.targeting != target or (b.has_active_run() and b.kit.targeting != target), "target", target)
		choice.selected = now.targeting == target
		aim.append(choice)
	top.append({"title": "Targeting: %s" % now.targeting.capitalize(), "text": Content.TARGET_TEXT[now.targeting], "buttons": aim})
	top.append({"title": "Next run", "text": Content.effects_text(next.effects), "buttons": []})
	if b.has_active_run():
		top.append({"title": "This run", "text": "%s · %s" % [b.kit.targeting.capitalize(), Content.effects_text(b.kit.effects)], "buttons": []})
	sections.append({"title": "Loadout", "note": "", "rows": top})
	if b.has_active_run():
		var picks: Array = []
		for id in b.offer:
			var perk := Content.perk(id)
			picks.append({"title": perk.title, "text": Content.effects_text(perk.effects), "buttons": [_button("Take", true, "perk", id)]})
		var taken: Array = b.perks.map(func(id: String) -> String: return Content.perk(id).title)
		var note := "Taken: %s." % ", ".join(taken) if not taken.is_empty() else "None taken yet."
		note += " Choose one now; it lasts until the run ends." if not b.offer.is_empty() else " The next choice comes after wave %d." % ((b.wave - 1) / b.PERK_EVERY * b.PERK_EVERY + b.PERK_EVERY)
		# A waiting choice goes first, so it is on the first screenful.
		sections.insert(0 if not b.offer.is_empty() else sections.size(), {"title": "Run perks", "note": note, "rows": picks})

	var rows: Array = []
	for i in range(Content.PRESETS):
		var preset: Dictionary = presets[i]
		var text := "Empty" if preset.is_empty() else _describe(preset)
		rows.append({"title": "Preset %d" % (i + 1), "text": text, "buttons": [_button("Save here", true, "save", str(i + 1)), _button("Use", not preset.is_empty() and usable(s, preset) != now, "load", str(i + 1))]})
	sections.append({"title": "Presets", "note": "Save a loadout for farming, holding or pushing, and switch in one tap.", "rows": rows})

	rows = []
	for entry in Content.CARDS:
		var level: int = cards.get(entry.id, 0)
		var on: bool = now.cards.has(entry.id)
		var text := Content.effects_text(Content.card_effects(entry.id, maxi(1, level)))
		if entry.counter != "":
			text += ". Counters %s" % entry.counter
		rows.append({"title": "%s · %s" % [entry.title, "level %d/%d" % [level, Content.CARD_MAX] if level > 0 else "not found"], "text": text,
			"buttons": [_button("Remove" if on else "Equip", level > 0 and (on or now.cards.size() < slots()), "card", entry.id)]})
	var drop: Dictionary = Content.DROPS.cards
	sections.append({"title": "Tactic cards", "note": "%d of %d slots used. %s: %d%% chance of a card, certain within %d more. A copy raises its level; past level %d it pays %d Marks." % [now.cards.size(), slots(), drop.text, drop.percent, drop.limit - dry.cards, Content.CARD_MAX, drop.marks], "rows": rows})

	rows = []
	var open := open_sockets(s)
	for entry in Content.MODULES:
		var found := modules.has(entry.id)
		var ring := ring_of(entry.socket)
		var on: bool = now.modules.get(entry.socket) == entry.id
		var text := Content.effects_text(entry.effects)
		if not open.has(entry.socket):
			text += ". The %s opens with tier %d" % [ring.title.to_lower(), ring.tier]
		rows.append({"title": "%s · %s socket%s" % [entry.title, entry.socket, "" if found else " · not found"], "text": text,
			"buttons": [_button("Remove" if on else "Fit", found and open.has(entry.socket), "module", entry.id)]})
	drop = Content.DROPS.modules
	sections.append({"title": "Rings and modules", "note": "Open sockets: %s. %s: %d%% chance of a module, certain within %d more. A copy pays %d Marks." % [", ".join(open), drop.text, drop.percent, drop.limit - dry.modules, drop.marks], "rows": rows})

	rows = []
	for entry in Content.POWERS:
		var earned := power_open(s, entry.id)
		var on: bool = now.power == entry.id
		var text: String = entry.text % b.SHOCK_CROWD if entry.text.contains("%d") else entry.text.replace("%%", "%")
		if not earned:
			text += " " + power_goal(entry) + "."
		rows.append({"title": entry.title + ("" if earned else " · locked"), "text": text, "buttons": [_button("Remove" if on else "Carry", earned, "power", entry.id)]})
	sections.append({"title": "Automatic powers", "note": "One is carried into each run and goes off by itself.", "rows": rows})

	rows = []
	for entry in Content.DRONES:
		var ready := drone_ready(entry.id)
		var on: bool = now.drone == entry.id
		var effects: Dictionary = entry.effects.duplicate()
		if research.has("tuning"):
			Content._add(effects, entry.tuned)
		var text: String = entry.text + " " + Content.effects_text(effects) + "."
		if not ready:
			text += " Research the Drone bay and the %s first." % entry.title
		rows.append({"title": entry.title, "text": text, "buttons": [_button("Remove" if on else "Launch", ready, "drone", entry.id)]})
	var hound := hound_earned(s)
	var next_level := Content.HOUND_WAVES - hound_waves % Content.HOUND_WAVES
	var hound_text := "Catches one strike meant for the core every %d s. Level %d of %d; %s." % [12 - hound_level(), hound_level(), Content.HOUND_MAX, "top level" if hound_level() >= Content.HOUND_MAX else "%d more waves with it to the next" % next_level]
	if not hound:
		hound_text = "Reach wave 25 on any tier to earn it. " + hound_text
	rows.append({"title": "Ember hound · companion", "text": hound_text, "buttons": [_button("Leave home" if now.hound else "Bring along", hound, "hound", "hound")]})
	sections.append({"title": "Drones and companion", "note": "One defense drone flies with a run; mining automatons stay in the mine.", "rows": rows})

	rows = []
	for tier_number in range(1, b.MAX_TIER + 1):
		if b.best[tier_number - 1] >= b.RAID_LAST:
			rows.append({"title": "Raid tier %d" % tier_number, "text": "Waves %d to %d, an elite in every %d. Wins a card, a module and %d Marks." % [b.RAID_FIRST, b.RAID_LAST, b.RAID_ELITE, Content.RAID_MARKS * tier_number],
				"buttons": [_button("Raid", seals > 0 and not b.has_active_run(), "raid", str(tier_number))]})
	if rows.is_empty():
		rows.append({"title": "No tier to raid yet", "text": "Reach wave %d on a tier to raid it." % b.RAID_LAST, "buttons": [_button("Raid", false, "raid", "1")]})
	var seal_note := "%d of %d raid seals. One comes with every %d cleared waves%s." % [seals, Content.RAID_SEALS, Content.RAID_WAVES, "" if seals >= Content.RAID_SEALS else " (%d more)" % (Content.RAID_WAVES - seal_waves)]
	sections.append({"title": "Local raids", "note": seal_note, "rows": rows})

	rows = []
	for entry in Content.RESEARCH:
		var owned := research.has(entry.id)
		var text := "Done" if owned else ("%d Marks" % entry.marks if b.unlocked_tier() >= entry.tier else "Open tier %d first" % entry.tier)
		rows.append({"title": entry.title, "text": text, "buttons": [] if owned else [_button("Research", can_buy(s, entry.id), "research", entry.id)]})
	sections.append({"title": "Research", "note": "%d Marks. Paid once, kept through a Reforge." % b.marks, "rows": rows})

	rows = []
	for threat in b.THREATS:
		rows.append({"title": threat[0].capitalize(), "text": THREAT_TEXT[threat[0]] + " From wave %d." % threat[1], "buttons": []})
	rows.append({"title": "Titan and Siege engine", "text": "Bosses that take turns with the first from wave 50. A Titan wears a carapace (Piercing rounds); a Siege engine strikes past the shield (core health, the hound).", "buttons": []})
	sections.append({"title": "Threats and counters", "note": "", "rows": rows})
	if not history.is_empty():
		sections.append({"title": "Recent finds", "note": "\n".join(history.slice(maxi(0, history.size() - 5))), "rows": []})
	return {"intro": intro, "sections": sections}

const THREAT_TEXT: Dictionary = {
	"skitter": "Fast and frail, in numbers. Counter: Scatter shot, fire rate, weakest-first targeting.",
	"carapace": "Its shell stops half of every hit. Counter: Piercing rounds, heavy single shots.",
	"brood": "Breaks into two skitters when it falls. Counter: Scatter shot, farthest-first targeting.",
	"veiler": "Hangs back through its wave; while it lives the others take 15% less damage. Counter: farthest-first targeting, range.",
}

func _describe(wanted: Dictionary) -> String:
	var parts: Array[String] = [str(wanted.get("targeting", "")).capitalize()]
	for id in wanted.get("cards", []):
		parts.append(Content.card(id).get("title", id))
	var sockets: Dictionary = wanted.get("modules", {})
	for socket in Content.SOCKETS:
		if sockets.has(socket):
			parts.append(Content.module(sockets[socket]).get("title", sockets[socket]))
	if wanted.get("power", "") != "":
		parts.append(Content.power(wanted.power).get("title", ""))
	if wanted.get("drone", "") != "":
		parts.append(Content.drone(wanted.drone).get("title", ""))
	if wanted.get("hound", 0):
		parts.append("Ember hound")
	return ", ".join(parts)

# --- saving ------------------------------------------------------------------

func encode() -> Dictionary:
	return {"cards": cards.duplicate(), "modules": modules.duplicate(), "research": research.duplicate(), "loadout": loadout.duplicate(true), "presets": presets.duplicate(true),
		"rolls": {"cards": str(rolls.cards), "modules": str(rolls.modules)}, "dry": dry.duplicate(), "history": history.duplicate(), "hound": str(hound_waves), "seals": seals, "seal_waves": seal_waves}

static func _whole(value: Variant, low: int, high: int) -> bool:
	return (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) and value >= low and value <= high and value == floor(value)

static func _counter(value: Variant) -> bool:
	return value is String and value.length() <= 19 and value.is_valid_int() and value.to_int() >= 0 and str(value.to_int()) == value

# Keeps whatever reads soundly; anything else is left at its start.
func restore(saved: Variant) -> void:
	if not saved is Dictionary:
		return
	var found: Variant = saved.get("cards")
	if found is Dictionary:
		for id in found:
			# A card above today's top level was found and stays.
			if id is String and not Content.card(id).is_empty() and Saved.level(found[id], 1):
				cards[id] = int(found[id])
	for key in ["modules", "research"]:
		var list: Variant = saved.get(key)
		if list is Array:
			for id in list:
				var known: bool = id is String and not (Content.module(id) if key == "modules" else Content.research(id)).is_empty()
				var into: Array[String] = modules if key == "modules" else research
				if known and not into.has(id):
					into.append(id)
	loadout = _loadout(saved.get("loadout"))
	var kept: Variant = saved.get("presets")
	if kept is Array:
		for i in range(mini(kept.size(), PRESETS_KEPT)):
			if i == presets.size():
				presets.append({})
			presets[i] = _loadout(kept[i]) if kept[i] is Dictionary and not kept[i].is_empty() else {}
	var counts: Variant = saved.get("rolls")
	var empties: Variant = saved.get("dry")
	for group in Content.DROPS:
		if counts is Dictionary and _counter(counts.get(group)):
			rolls[group] = counts[group].to_int()
		var misses := Saved.cut(empties.get(group), 0, Content.DROPS[group].limit - 1) if empties is Dictionary else -1
		if misses >= 0:
			dry[group] = misses
	if Saved.level(saved.get("seals")):
		seals = int(saved.seals)
	var waves := Saved.cut(saved.get("seal_waves"), 0, Content.RAID_WAVES - 1)
	if waves >= 0:
		seal_waves = waves
	if _counter(saved.get("hound")):
		hound_waves = saved.hound.to_int()
	var notes: Variant = saved.get("history")
	if notes is Array:
		for note in notes.slice(maxi(0, notes.size() - LOG_SIZE)):
			if note is String and note.length() <= 80:
				history.append(note)

# A saved loadout with only known parts. Ownership is checked when it is used.
static func _loadout(saved: Variant) -> Dictionary:
	var out := blank()
	if not saved is Dictionary:
		return out
	if Content.is_target(saved.get("targeting")):
		out.targeting = saved.targeting
	var list: Variant = saved.get("cards")
	if list is Array:
		for id in list:
			if id is String and not Content.card(id).is_empty() and not out.cards.has(id) and out.cards.size() < Content.BASE_SLOTS + 2:
				out.cards.append(id)
	var sockets: Variant = saved.get("modules")
	if sockets is Dictionary:
		for socket in sockets:
			var id: Variant = sockets[socket]
			if id is String and Content.module(id).get("socket") == socket:
				out.modules[socket] = id
	if saved.get("power") is String and not Content.power(saved.power).is_empty():
		out.power = saved.power
	if saved.get("drone") is String and not Content.drone(saved.drone).is_empty():
		out.drone = saved.drone
	if saved.get("hound") is int or saved.get("hound") is float:
		out.hound = 1 if saved.hound > 0 else 0
	return out
