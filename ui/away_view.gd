extends Control
# "While you were away": what the time away added, one line for everything that grew.
# Takes all input until closed. Changes nothing in the game.
const Design = preload("res://ui/design.gd")
const ArtTheme = preload("res://art/theme.gd")
const Palette = preload("res://art/palette.gd")
const Materials = preload("res://content/materials.gd")
const MIN_SECONDS: int = 60

# Everything the report compares, by name, in the order it is listed.
static func snapshot(s) -> Dictionary:
	var out: Dictionary = {}
	out["Gold"] = s.market.balance()
	out["Marks"] = s.bastion.marks()
	var ores: Array = s.mining.ores()
	var bars: Array = s.refinery.stock()
	for tier in mini(ores.size(), Materials.ORES.size()):
		out[Materials.ORES[tier] + " ore"] = ores[tier]
	for tier in mini(bars.size(), Materials.ORES.size()):
		out[Materials.ORES[tier] + " bars"] = bars[tier]
	out["Cogs"] = s.automata.cogs()
	out["Automatons"] = s.automata.count()
	out["Lode"] = s.lodes.count("held")
	out["Temper"] = s.prestige.temper()
	out["Rocks broken"] = s.chests.count("rocks")
	out["Caches opened"] = s.chests.count("caches")
	out["Coffers opened"] = s.chests.count("coffers")
	out["Geodes"] = s.ventures.count("geode")
	out["Guardians beaten"] = s.guardians.beaten()
	out["Deepest floor"] = s.mining.deepest()
	out["Bastion waves cleared"] = s.bastion.cleared_waves()
	var wallet: Dictionary = s.ventures.wallet_view()
	for id in wallet:
		out[str(id).capitalize()] = int(wallet[id])
	return out

# "+N Name" for each thing that grew, in listing order.
static func gains(before: Dictionary, after: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for key in after:
		var gained: int = int(after[key]) - int(before.get(key, 0))
		if gained > 0:
			out.append("+%s  %s" % [Design.amount(gained), key])
	return out

# Adds one catch-up job to a running total: real time away, the part of it that
# was counted (up to the limit) and the part played out.
static func add_job(total: Dictionary, job: Dictionary) -> Dictionary:
	for key in ["away", "counted", "seconds"]:
		total[key] = int(total.get(key, 0)) + int(job.get(key, 0))
	total["percent"] = int(job.get("percent", total.get("percent", 100)))
	return total

static func clock_text(seconds: int) -> String:
	var minutes: int = maxi(seconds, 0) / 60
	return "%d h %02d min" % [minutes / 60, minutes % 60]

# "8 h 00 min away, 6 h 00 min credited (75%)." Mentions the limit when it cut.
static func describe(total: Dictionary) -> String:
	var away: int = int(total.get("away", total.get("seconds", 0)))
	var counted: int = int(total.get("counted", away))
	var text := "%s away, %s credited (%d%%" % [clock_text(away), clock_text(int(total.get("seconds", 0))), int(total.get("percent", 100))]
	if counted < away:
		text += " of the first %s" % clock_text(counted)
	return text + ")."

func _init(total: Dictionary, lines: Array[String]) -> void:
	theme = ArtTheme.build()
	z_index = 10 # Above the gain labels that float under the top chips.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = Palette.BACKDROP
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	var page := Design.stack(margin)
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	Design.line(page, "While you were away", "title")
	Design.line(page, describe(total) + " You gained:", "detail")
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	var list := Design.stack(scroll)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for line in lines:
		Design.line(list, line)
	var ok := Design.button(page, "Continue", queue_free, "PrimaryButton")
	ok.grab_focus.call_deferred()
