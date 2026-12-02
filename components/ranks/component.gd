extends RefCounted
# Levels from content/ranks.gd: what has been bought, what holds the next one back
# and the rows its screens show. The venture engine owns it and keeps the
# currencies.
const Content = preload("res://content/ranks.gd")
const Saved = preload("res://core/saved.gd")
const Payment=preload("res://contracts/job_costs.gd")
const Frame=preload("res://contracts/rank_frame.gd")
signal effects_changed

var _levels: Dictionary = {} # Rank id to level.

func level(id: String) -> int:
	return _levels.get(id, 0)

func levels_in(section: String) -> int:
	var total := 0
	for entry in Content.RANKS:
		if entry.section == section:
			total += level(entry.id)
	return total

# What the next level costs.
func price(entry: Dictionary) -> Dictionary:
	var out := {}
	for kind in entry.cost:
		out[kind] = entry.cost[kind] * (level(entry.id) + 1)
	return out

# What is still missing before the next level, or "" when nothing is.
func missing(facts: Dictionary, entry: Dictionary) -> String:
	var need: Dictionary = entry.get("need", {})
	if need.has("rank") and level(need.rank[0]) < need.rank[1]:
		return "Needs %s at level %d." % [Content.rank(need.rank[0]).title, need.rank[1]]
	if need.has("section") and levels_in(need.section[0]) < need.section[1]:
		return "Needs %d statue levels (%d)." % [need.section[1], levels_in(need.section[0])]
	if need.has("group"):
		var wanted: int = need.group[1] * (level(entry.id) + 1)
		var found: int = Frame.group_levels(facts,need.group[0])
		if found < wanted:
			return "Needs %d levels of %s (%d)." % [wanted, need.group[0], found]
	if need.has("shell") and not Frame.has_shell(facts,need.shell):
		return "Needs the %s shell." % Frame.shell_title(facts,need.shell)
	return ""

func can_raise(id: String, facts: Dictionary = {}, payment: Payment = null) -> bool:
	var entry := Content.rank(id)
	return not entry.is_empty() and Frame.screen_open(facts,Content.screen_of(entry)) and level(id) < entry.max and missing(facts, entry) == "" and payment!=null and payment.can_pay(price(entry))

func raise(id: String, facts: Dictionary = {}, payment: Payment = null) -> bool:
	if not can_raise(id,facts,payment):
		return false
	if not payment.pay(price(Content.rank(id))): return false
	_levels[id] = level(id) + 1
	effects_changed.emit()
	return true

# Sections in the form the venture engine's screens use.
func view(facts: Dictionary, screen: String, payment: Payment = null) -> Array:
	var sections: Array = []
	for section in Content.SECTIONS:
		if section.screen != screen:
			continue
		var rows: Array = []
		for entry in Content.RANKS:
			if entry.section == section.id:
				rows.append(_row(facts,entry,payment))
		sections.append({"title": section.title, "note": section.note, "rows": rows})
	return sections

func _row(facts: Dictionary, entry: Dictionary, payment: Payment) -> Dictionary:
	var now := level(entry.id)
	var lines: Array = []
	if now > 0:
		lines.append("Now: %s." % Content.effect_text(entry.effect, entry.step * now))
	var buttons: Array = []
	if now < entry.max:
		lines.append("%s: %s." % ["Next level adds" if now > 0 else "Each level" if entry.max > 1 else "Gives", Content.effect_text(entry.effect, entry.step)])
		lines.append("Costs %s." % (payment.describe(price(entry)) if payment!=null else str(price(entry))))
		var blocked := missing(facts, entry)
		if blocked != "":
			lines.append(blocked)
		buttons.append({"text": "Raise" if entry.max > 1 else "Build", "enabled": can_raise(entry.id,facts,payment), "action": "venture_raise", "args": {"id": entry.id}})
	var title: String = entry.title
	if entry.max > 1:
		title = "%s · level %d of %d" % [entry.title, now, entry.max]
	elif now > 0:
		title = "%s · built" % entry.title
	return {"title": title, "text": "\n".join(lines), "buttons": buttons}

func encode() -> Dictionary:
	return _levels.duplicate()

# Whatever cannot be right starts from nothing and never refuses a save.
func restore(saved: Variant) -> void:
	if not saved is Dictionary:
		return
	for entry in Content.RANKS:
		var value: Variant = saved.get(entry.id)
		if Saved.level(value, 1):
			_levels[entry.id] = int(value)

func levels_view() -> Dictionary:
	return _levels.duplicate()
func effects() -> Dictionary:
	var total: Dictionary={}
	for entry in Content.RANKS:
		if level(entry.id)>0: total[entry.effect]=total.get(entry.effect,0)+entry.step*level(entry.id)
	return total
func unlocked(facts: Dictionary, screen: String) -> bool:
	return Frame.screen_open(facts,screen)
func actions() -> Array[String]:
	return ["venture_raise"]
func advance(ticks: int, _away: bool = false) -> bool:
	return ticks>=0 # Ranks progress only through paid player actions.
func reforge_policy() -> Dictionary:
	return {"kept":[Content.SAVE_KEY],"reset":[]}
