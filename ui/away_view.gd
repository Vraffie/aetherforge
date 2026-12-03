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

func _init(seconds: int, lines: Array[String]) -> void:
	theme = ArtTheme.build()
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
	var minutes: int = seconds / 60
	Design.line(page, "%d h %02d min passed. You gained:" % [minutes / 60, minutes % 60], "detail")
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
