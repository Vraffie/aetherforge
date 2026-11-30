extends RefCounted
# Levels from content/ranks.gd: what has been bought, what holds the next one back
# and the rows its screens show. The venture engine owns it and keeps the
# currencies.
const Content = preload("res://content/ranks.gd")
const Effects = preload("res://content/ventures.gd")
const Jobs = preload("res://domains/ventures/jobs.gd")
const Swarm = preload("res://domains/automata/swarm.gd")

var levels: Dictionary = {} # Rank id to level.

static func rank(id: String) -> Dictionary:
	for entry in Content.RANKS:
		if entry.id == id:
			return entry
	return {}

static func screen_of(entry: Dictionary) -> String:
	for section in Content.SECTIONS:
		if section.id == entry.section:
			return section.screen
	return ""

func level(id: String) -> int:
	return levels.get(id, 0)

func levels_in(section: String) -> int:
	var total := 0
	for entry in Content.RANKS:
		if entry.section == section:
			total += level(entry.id)
	return total

func add_to(totals: Dictionary) -> void:
	for entry in Content.RANKS:
		if level(entry.id) > 0:
			totals[entry.effect] = totals.get(entry.effect, 0) + entry.step * level(entry.id)

# What the next level costs.
func price(entry: Dictionary) -> Dictionary:
	var out := {}
	for kind in entry.cost:
		out[kind] = entry.cost[kind] * (level(entry.id) + 1)
	return out

# What is still missing before the next level, or "" when nothing is.
func missing(s, entry: Dictionary) -> String:
	var need: Dictionary = entry.get("need", {})
	if need.has("rank") and level(need.rank[0]) < need.rank[1]:
		return "Needs %s at level %d." % [rank(need.rank[0]).title, need.rank[1]]
	if need.has("section") and levels_in(need.section[0]) < need.section[1]:
		return "Needs %d statue levels (%d)." % [need.section[1], levels_in(need.section[0])]
	if need.has("group"):
		var wanted: int = need.group[1] * (level(entry.id) + 1)
		var found: int = s.ventures.levels_in(need.group[0])
		if found < wanted:
			return "Needs %d levels of %s (%d)." % [wanted, need.group[0], found]
	if need.has("shell") and not s.automata.shells.has(need.shell):
		return "Needs the %s shell." % Swarm.SHELLS[need.shell].title
	return ""

func can_raise(s, id: String) -> bool:
	var entry := rank(id)
	return not entry.is_empty() and s.ventures.screen_open(s, screen_of(entry)) and level(id) < entry.max and missing(s, entry) == "" and Jobs.can_pay(s, price(entry))

func raise(s, id: String) -> bool:
	if not can_raise(s, id):
		return false
	Jobs.pay(s, price(rank(id)))
	levels[id] = level(id) + 1
	s.ventures.changed(s)
	return true

# Sections in the form the venture engine's screens use.
func view(s, screen: String) -> Array:
	var sections: Array = []
	for section in Content.SECTIONS:
		if section.screen != screen:
			continue
		var rows: Array = []
		for entry in Content.RANKS:
			if entry.section == section.id:
				rows.append(_row(s, entry))
		sections.append({"title": section.title, "note": section.note, "rows": rows})
	return sections

func _row(s, entry: Dictionary) -> Dictionary:
	var now := level(entry.id)
	var lines: Array = []
	if now > 0:
		lines.append("Now: %s." % Effects.effect_text(entry.effect, entry.step * now))
	var buttons: Array = []
	if now < entry.max:
		lines.append("%s: %s." % ["Next level adds" if now > 0 else "Each level" if entry.max > 1 else "Gives", Effects.effect_text(entry.effect, entry.step)])
		lines.append("Costs %s." % Jobs.items_text(s, price(entry)))
		var blocked := missing(s, entry)
		if blocked != "":
			lines.append(blocked)
		buttons.append({"text": "Raise" if entry.max > 1 else "Build", "enabled": can_raise(s, entry.id), "action": "venture_raise", "args": {"id": entry.id}})
	var title: String = entry.title
	if entry.max > 1:
		title = "%s · level %d of %d" % [entry.title, now, entry.max]
	elif now > 0:
		title = "%s · built" % entry.title
	return {"title": title, "text": "\n".join(lines), "buttons": buttons}

func encode() -> Dictionary:
	return levels

# Whatever cannot be right starts from nothing and never refuses a save.
func restore(saved: Variant) -> void:
	if not saved is Dictionary:
		return
	for entry in Content.RANKS:
		var value: Variant = saved.get(entry.id)
		if (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT) and value >= 1 and value <= entry.max and value == floor(value):
			levels[entry.id] = int(value)
