extends RefCounted
# Shared presentation API. See docs/UI_DESIGN.md before adding a screen.
const Palette = preload("res://art/palette.gd")
const Fx = preload("res://art/fx.gd")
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
	if role == "title" or role == "section":
		label.theme_type_variation = &"TitleLabel" if role == "title" else &"SectionLabel"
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
	control.button_down.connect(func(): press_pop(control))
	parent.add_child(control)
	return control

# A quick dip and return when a button goes down, so a tap is felt. Reduced motion skips it.
static func press_pop(control: Button) -> void:
	if Fx.reduced or not control.is_inside_tree() or control.disabled:
		return
	control.pivot_offset = control.size * 0.5
	var tween := control.create_tween()
	control.scale = Vector2(0.96, 0.96)
	tween.tween_property(control, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# How large numbers are written, as chosen in Settings. Anything unknown reads as
# standard. Stock, health and damage all come through here.
const NOTATIONS: Array[String] = ["standard", "scientific", "engineering"]
const SUFFIXES: Array = [[1e18, "Qn"], [1e15, "Qd"], [1e12, "t"], [1e9, "b"], [1e6, "m"], [1e3, "k"]]
const SUFFIXES_END: float = 1e21 # From here standard writes scientific.
static var notation: String = "standard"

# The short form. Takes whole numbers of any size.
static func amount(value: float) -> String:
	if absf(value) < 1000:
		return "%.0f" % value
	if (notation == "scientific" or notation == "engineering") or value >= SUFFIXES_END:
		return _powered(value, 3 if notation == "engineering" else 1)
	for entry in SUFFIXES:
		if value >= entry[0]:
			var scaled: float = value / entry[0]
			# From a hundred up the decimal goes, so the chip stays four characters wide.
			if scaled >= 100:
				return "%d%s" % [int(scaled), entry[1]]
			return "%.1f%s" % [scaled, entry[1]]
	return "%.0f" % value

# Every digit up to a million, then the short form. For text with room to spare.
static func full(value: float) -> String:
	return "%.0f" % value if absf(value) < 1e6 else amount(value)

# Three digits and a power of ten that is a multiple of `step`: 1.23e24, or with
# steps of three 12.3e21. Cut, not rounded, so it never shows more than there is.
static func _powered(value: float, step: int) -> String:
	var power := int(floor(log(value) / log(10.0)))
	var digits: float = value / pow(10.0, power) # From 1 to 10, give or take the log.
	if digits >= 9.9999999999:
		digits /= 10.0
		power += 1
	elif digits < 0.99999999999:
		digits *= 10.0
		power -= 1
	var shift := power % step
	power -= shift
	var hundredths := int(floor(digits * 100.0 + 1e-7))
	var shown: float = hundredths * pow(10.0, shift) / 100.0
	var places := 2 - shift
	return "%.*fe%d" % [places, shown, power]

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
