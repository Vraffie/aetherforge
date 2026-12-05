extends VBoxContainer
# Regions: the nine regions in order, what each Work asks and how far it is, and what
# the next Seal still needs. A Work stays done once met; a Seal opens the next
# region for good. Reads the session and changes nothing.
const Gates = preload("res://content/region_gates.gd")
const ContentCard = preload("res://ui/content_card.gd")
const Design = preload("res://ui/design.gd")
const Palette = preload("res://art/palette.gd")

var seal_label: Label
var cards: Array = [] # Per region: {"card": ContentCard, "state": Label, "works": Array[Label]}.

func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", Design.SPACE)
	seal_label = Design.line(self, "", "body")
	seal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for region_index in range(Gates.REGIONS.size()):
		var region: Dictionary = Gates.REGIONS[region_index]
		var card := ContentCard.new("%s · floors %d-%d" % [region.name, region.first, region.last], Palette.AMBER if region_index == 0 else Palette.TEAL)
		add_child(card)
		var state := _line(card.body, "detail")
		_line(card.body, "detail", facts(region))
		var works: Array[Label] = []
		for place in range(Gates.WORKS.size()):
			works.append(_line(card.body, "body"))
		cards.append({"card": card, "state": state, "works": works})
	_line(self, "detail", "Each region has eight Works. They count only once the region is open, ore and bars from the moment it opened, and each stays done once met. A Seal needs the region's guardians, %d Works and a Bastion wave; it opens the next region for good. Regions are kept through a Reforge." % Gates.WORKS_NEEDED)

func _line(parent: Node, role: String, words: String = "") -> Label:
	var label := Design.line(parent, words, role)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

# What a region is: its system, Pressure, Hazard and the Bastion wave its Seal asks.
static func facts(region: Dictionary) -> String:
	var words: Array[String] = [String(region.system)]
	if int(region.pressure) > 0:
		words.append("Pressure %d%%" % region.pressure)
	if region.hazard != "none":
		words.append("Hazard %s" % region.hazard)
	words.append("Seal: Bastion tier %d wave %d" % [region.tier, region.wave])
	return " · ".join(words)

static func amount(progress: Array, key: String) -> String:
	var have: float = minf(float(progress[0]), float(progress[1]))
	if key in ["haul", "refine", "return_bars", "return_ore"]:
		return "%s / %s" % [Gates.short_number(have), Gates.short_number(float(progress[1]))]
	return "%d / %d" % [int(have), int(progress[1])]

func show_state(s) -> void:
	var view: Dictionary = s.regions_view()
	var opened: int = view.open
	var needs: Array = view.needs
	if opened >= Gates.REGIONS.size() - 1:
		seal_label.text = "Every Seal is broken."
	else:
		var next: Dictionary = Gates.REGIONS[opened]
		seal_label.text = "The %s Seal is ready to break." % next.name if needs.is_empty() else "The %s Seal needs %s." % [next.name, ", ".join(needs)]
	for region_index in range(cards.size()):
		var region: Dictionary = view.regions[region_index]
		var row: Dictionary = cards[region_index]
		var open: bool = region.open
		row.card.modulate.a = 1.0 if open else 0.55
		if region.sealed:
			row.state.text = "Sealed · %d of %d Works done" % [region.works_done, Gates.WORKS.size()]
		elif open:
			row.state.text = "Open · %d of %d Works done, %d needed for the Seal" % [region.works_done, Gates.WORKS.size(), Gates.WORKS_NEEDED]
		else:
			row.state.text = "Opens when the %s Seal breaks" % Gates.REGIONS[region_index - 1].name
		for place in range(row.works.size()):
			var work: Dictionary = region.works[place]
			var label: Label = row.works[place]
			if work.done:
				label.text = "Done · %s" % work.text
			elif open:
				label.text = "%s · %s" % [work.text, amount(work.progress, work.key)]
			else:
				label.text = work.text
			label.add_theme_color_override("font_color", Palette.TEAL if work.done else (Palette.TEXT if open else Palette.TEXT_DIM))
