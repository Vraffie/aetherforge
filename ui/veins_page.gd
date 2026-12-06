extends VBoxContainer
# Veins: every kind with what its survey takes or what its carving gives, the forms
# found so far and every chance behind them. The odds are always on show. Reads the
# session and changes nothing.
signal survey_requested(kind: int)
signal carve_requested(kind: int)
const Veins = preload("res://content/veins.gd")
const Materials = preload("res://content/materials.gd")
const AdaptiveRow = preload("res://ui/adaptive_row.gd")
const Palette = preload("res://art/palette.gd")
const ContentCard = preload("res://ui/content_card.gd")
const DropBalance = preload("res://content/balance/drops.gd")
const Icon = preload("res://art/icon.gd")
var bonus_label: Label
var limits_label: Label
var rows: Array = [] # Per kind: {"art": VBoxContainer, "words": Label, "button": Button}.

func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	bonus_label = _line(self, 14, Palette.TEXT)
	var group: VBoxContainer = self
	for kind in range(DropBalance.vein_kinds.size()):
		if kind == 0:
			group = ContentCard.add(self, "Ore veins", Palette.TEAL)
		elif kind == Materials.BARS:
			group = ContentCard.add(self, "Alloy veins", Palette.AMBER)
		group.add_theme_constant_override("separation", 14)
		var row := AdaptiveRow.new()
		row.add_theme_constant_override("separation", 8)
		group.add_child(row)
		var head := HBoxContainer.new()
		head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_theme_constant_override("separation", 8)
		row.add_child(head)
		var art := _art(kind)
		head.add_child(art)
		var words := _line(head, 14, Palette.TEXT)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var button := Button.new()
		button.custom_minimum_size = Vector2(120, 48)
		button.pressed.connect(_pressed.bind(kind))
		row.add_child(button)
		rows.append({"art": art, "words": words, "button": button, "surveyed": false})
	var forms := ContentCard.add(self, "Forms", Palette.VIOLET)
	for form in DropBalance.vein_forms:
		var limit := ", this or better within %d veins" % form.limit if form.limit > 0 else ""
		var chance: String = "%d" % (form.permille / 10) if form.permille % 10 == 0 else "%.1f" % (form.permille / 10.0)
		_line(forms, 14, Palette.TEXT, "%s %s%%, pays %d%s" % [form.title, chance, form.pays, limit])
	limits_label = _line(forms, 14, Palette.TEXT_DIM)
	_line(self, 12, Palette.TEXT_DIM, "A vein turns up when a rock breaks on its floors. Each of the %d versions you have found adds 1%% to what every vein pays. Veins only come from mining and are kept through a Reforge." % Veins.versions())

# The ore a kind lies in: one lump, or both parts of an alloy.
func _art(kind: int) -> VBoxContainer:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 2)
	for tier in Veins.tiers(kind):
		stack.add_child(Icon.new(Icon.Shapes.OreShapes.id_for(tier), 36))
	return stack

func _line(parent: Control, font_size: int, color: Color, words: String = "") -> Label:
	var label := Label.new()
	label.text = words
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _pressed(kind: int) -> void:
	if rows[kind].surveyed:
		carve_requested.emit(kind)
	else:
		survey_requested.emit(kind)

static func floors(kind: int) -> String:
	var ranges: Array[String] = []
	for tier in Veins.tiers(kind):
		var first: int = Materials.first_floor(tier)
		ranges.append("%d-%d" % [first, first + Materials.FLOORS_PER_ORE - 1])
	return "floors " + " and ".join(ranges)

static func survey_price(kind: int) -> String:
	var price := Veins.survey_cost(kind)
	var parts: Array[String] = []
	for row in price.bars:
		parts.append("%d %s" % [row[1], Materials.item_name(row[0], row[1]) if row[0] < Materials.BARS else Materials.short_name(row[0])])
	for row in price.veins:
		parts.append("%d %s veins" % [row[1], Materials.short_name(row[0])])
	return ", ".join(parts)

# What a disabled Survey is still short of, in words, or "" when nothing is.
static func survey_short(s, kind: int) -> String:
	var price := Veins.survey_cost(kind)
	var stock: Array = s.refinery.stock()
	var parts: Array[String] = []
	for row in price.bars:
		var have: int = stock[row[0]] if row[0] < stock.size() else 0
		if have < row[1]:
			parts.append("%d more %s bars" % [row[1] - have, Materials.short_name(row[0])])
	for row in price.veins:
		var held: int = s.veins.value("held", row[0])
		if held < row[1]:
			parts.append("%d more %s veins" % [row[1] - held, Materials.short_name(row[0])])
	return ", ".join(parts)

static func _goal(s, kind: int) -> String:
	if kind < Materials.BARS:
		return "Reach floor %d." % Materials.first_floor(kind)
	var names: Array[String] = []
	for part in Veins.tiers(kind):
		if not s.veins.value("surveyed",part):
			names.append(Materials.short_name(part))
	return "First survey %s." % " and ".join(names)

func _found_forms(s, kind: int) -> String:
	var names: Array[String] = []
	for form in range(DropBalance.vein_forms.size()):
		if (s.veins.value("seen",kind) >> form) & 1:
			names.append(DropBalance.vein_forms[form].title)
	return "Found %d/%d%s" % [names.size(), DropBalance.vein_forms.size(), ": " + ", ".join(names) if not names.is_empty() else ""]

func show_state(s) -> void:
	var veins = s.veins
	bonus_label.text = "%d vein%s found. Veins pay +%d%%." % [veins.count("found"), "" if veins.count("found") == 1 else "s", veins.yield_percent() - 100]
	for kind in range(rows.size()):
		var info: Dictionary = DropBalance.vein_kinds[kind]
		var words: Label = rows[kind].words
		var button: Button = rows[kind].button
		rows[kind].surveyed = veins.value("surveyed",kind)
		var open: bool = veins.value("surveyed",kind) or veins.reached(kind, s.best_floor())
		words.add_theme_color_override("font_color", Palette.TEXT if open else Palette.TEXT_DIM)
		button.visible = open
		rows[kind].art.modulate.a = 1.0 if open else 0.45
		if not open:
			words.text = "%s · %s" % [Veins.title(kind), _goal(s, kind)]
		elif not veins.value("surveyed",kind):
			words.text = "%s · %s\nSurvey: %s\nEach carving: +%d%% %s" % [Veins.title(kind), floors(kind), survey_price(kind), info.per, Veins.EFFECTS[info.effect]]
			button.text = "Survey"
			button.disabled = not veins.can_survey(kind, s.vein_payment(), s.best_floor())
			if button.disabled:
				words.text += "\nStill needs %s." % survey_short(s, kind)
		else:
			var level: int = veins.value("carved",kind)
			var full: bool = level >= DropBalance.vein_carve_max
			var effect := "%s+%d%% %s" % ["" if full else "next ", (level if full else level + 1) * info.per, Veins.EFFECTS[info.effect]]
			var left: int = Veins.certain_within(kind) - veins.value("dry",kind)
			words.text = "%s · %d held · carving %d/%d, %s\n%.2f%% per rock on %s, certain within %d\n%s" % [Veins.title(kind), veins.value("held",kind), level, DropBalance.vein_carve_max, effect, veins.threshold(kind) * 100.0 / Veins.CHANCE_BASE, floors(kind), left, _found_forms(s, kind)]
			button.text = "Complete" if full else "Carve · %d" % veins.carve_cost(kind)
			button.disabled = not veins.can_carve(kind)
			if button.disabled and not full:
				var need: int = veins.carve_cost(kind) - veins.value("held", kind)
				words.text += "\nNeeds %d more %s veins to carve. Veins turn up while you mine." % [need, Materials.short_name(kind)]
	var waits: Array[String] = []
	for form in range(1, DropBalance.vein_forms.size()):
		waits.append("%s %d" % [DropBalance.vein_forms[form].title, DropBalance.vein_forms[form].limit - veins.value("since",form)])
	limits_label.text = "Certain within this many more veins: %s." % ", ".join(waits)
