extends RefCounted
# Shared presentation API. See docs/UI_DESIGN.md before adding a screen.
const Palette = preload("res://art/palette.gd")
const AdaptiveGrid = preload("res://ui/adaptive_grid.gd")
const SPACE: int = 12
const TOUCH: int = 48
const BODY: int = 16
const DETAIL: int = 14
const TITLE: int = 26

static func line(parent: Node, words: String = "", role: String = "body") -> Label:
	var label := Label.new()
	label.text = words
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sizes := {"title": TITLE, "section": 18, "body": BODY, "detail": DETAIL}
	label.add_theme_font_size_override("font_size", sizes.get(role, BODY))
	label.add_theme_color_override("font_color", Palette.TEXT_DIM if role == "detail" else Palette.TEXT)
	parent.add_child(label)
	return label

static func stack(parent: Node) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", SPACE)
	parent.add_child(column)
	return column

static func grid(parent: Node, column_width: float = 260.0, maximum: int = 3) -> GridContainer:
	var layout := AdaptiveGrid.new(column_width, maximum)
	parent.add_child(layout)
	return layout

static func button(parent: Node, words: String, action: Callable, role: String = "Button") -> Button:
	var control := Button.new()
	control.text = words
	control.theme_type_variation = role
	control.custom_minimum_size.y = TOUCH
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	control.pressed.connect(action)
	parent.add_child(control)
	return control

static func amount(value: int) -> String:
	for entry in [[1000000000000000000, "Qn"], [1000000000000000, "Qd"], [1000000000000, "t"], [1000000000, "b"], [1000000, "m"], [1000, "k"]]:
		if value >= entry[0]:
			# From a hundred up the decimal goes, so the chip stays four characters wide.
			if value / entry[0] >= 100:
				return "%d%s" % [value / entry[0], entry[1]]
			return "%.1f%s" % [float(value) / entry[0], entry[1]]
	return str(value)

# Mobile safe rectangles are physical pixels; margins belong to the logical canvas.
static func safe_margins(canvas: Vector2, physical: Vector2i, safe: Rect2i) -> Dictionary:
	var result := {"left": 16, "right": 16, "top": 16, "bottom": 16}
	if physical.x <= 0 or physical.y <= 0 or not safe.has_area():
		return result
	result.left += ceili(float(maxi(0, safe.position.x)) * canvas.x / physical.x)
	result.top += ceili(float(maxi(0, safe.position.y)) * canvas.y / physical.y)
	result.right += ceili(float(maxi(0, physical.x - safe.end.x)) * canvas.x / physical.x)
	result.bottom += ceili(float(maxi(0, physical.y - safe.end.y)) * canvas.y / physical.y)
	return result
