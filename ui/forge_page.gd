extends VBoxContainer
# Everything the player holds, and the place where two bars become an alloy.
signal make_requested(alloy: int, limit: int)
const Materials = preload("res://content/materials.gd")
const Palette = preload("res://art/palette.gd")
const Icon = preload("res://art/icon.gd")
const ALL: int = 9223372036854775807
var ore_labels: Array[Label] = []
var bar_labels: Array[Label] = []
var alloy_rows: Array[Dictionary] = []

func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)
	_title("The Hollow  ·  ores and bars")
	var table := GridContainer.new()
	table.columns = 4
	table.add_theme_constant_override("h_separation", 24)
	table.add_theme_constant_override("v_separation", 2)
	add_child(table)
	for heading in ["Material", "Floors", "Ore", "Bars"]:
		var label := _cell(table, heading)
		label.add_theme_color_override("font_color", Palette.TEXT_DIM)
	for tier in range(Materials.BARS):
		var first := Materials.first_floor(tier)
		var named := HBoxContainer.new()
		named.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		table.add_child(named)
		_icon(named, tier)
		_cell(named, "%d  %s" % [tier + 1, Materials.ORES[tier]])
		_cell(table, "%d–%d" % [first, first + Materials.FLOORS_PER_ORE - 1])
		ore_labels.append(_cell(table, "0"))
		bar_labels.append(_cell(table, "0"))
	_title("Alloys  ·  two bars each")
	for alloy in range(Materials.ALLOYS.size()):
		var row := HBoxContainer.new()
		add_child(row)
		_icon(row, Materials.BARS + alloy)
		var text := _cell(row, "")
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.clip_text = true
		var one := _make_button(row, alloy, 1)
		var all := _make_button(row, alloy, ALL)
		alloy_rows.append({"text": text, "one": one, "all": all})

func _title(text_value: String) -> void:
	var label := _cell(self, text_value)
	label.add_theme_font_size_override("font_size", 18)

func _cell(parent: Control, text_value: String) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", 14)
	parent.add_child(label)
	return label

func _icon(parent: Control, item: int) -> void:
	var icon := Icon.new("icon.bar", 24.0)
	icon.set_accent(Palette.material(item))
	parent.add_child(icon)

func _make_button(parent: Control, alloy: int, limit: int) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(110, 48)
	button.pressed.connect(func(): make_requested.emit(alloy, limit))
	parent.add_child(button)
	return button

func show_state(session) -> void:
	for tier in range(Materials.BARS):
		ore_labels[tier].text = str(session.mining.ores[tier])
		bar_labels[tier].text = str(session.refinery.stock[tier])
	for alloy in range(alloy_rows.size()):
		var info: Dictionary = Materials.ALLOYS[alloy]
		var needs: Array[String] = []
		for part in info.parts:
			needs.append("1 %s bar (%d)" % [Materials.ORES[part], session.refinery.stock[part]])
		var row: Dictionary = alloy_rows[alloy]
		row.text.text = "%s: %d\n%s" % [info.name, session.refinery.stock[Materials.BARS + alloy], " + ".join(needs)]
		var room: int = session.alloy_room(alloy)
		row.one.text = "Make 1"
		row.all.text = "Make all (%d)" % room
		row.one.disabled = room == 0
		row.all.disabled = room == 0
