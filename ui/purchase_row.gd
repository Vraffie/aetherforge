extends Button
## A single purchase target. Funding is presentation only; the caller validates cost.
const P = preload("res://art/palette.gd")
var title: Label
var rank: Label
var delta: Label
var cost: Label
var reason: Label
var funding: float = 0.0:
	set(value):
		funding = clampf(value, 0.0, 1.0)
		queue_redraw()

func _init() -> void:
	custom_minimum_size = Vector2(48, 56)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + edge, 10)
	for edge in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 7)
	var row := HBoxContainer.new()
	margin.add_child(row)
	row.add_theme_constant_override("separation", 8)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 2)
	row.add_child(left)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 6)
	left.add_child(heading)
	title = _label(heading, false, 14)
	title.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

	rank = _label(heading, true, 13)
	rank.custom_minimum_size.x = 24
	delta = _label(left, true, 12)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 132
	right.add_theme_constant_override("separation", 2)
	row.add_child(right)
	cost = _label(right, true, 12)
	reason = _label(right, true, 11)
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# Decorative children must never consume the row's mouse/hold interaction.
	for child in find_children("*", "Control", true, false):
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	resized.connect(_fit_title)
	_fit_title()

func _fit_title() -> void:
	var natural := title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	title.custom_minimum_size.x = minf(natural, maxf(48, size.x - 190))

func _label(parent: Node, numeric: bool, pixels: int) -> Label:
	var label := Label.new()
	label.theme_type_variation = "Numbers" if numeric else "Label"
	label.add_theme_font_size_override("font_size", pixels)
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(label)
	return label

func set_available(available: bool, complete: bool = false) -> void:
	_fit_title()
	disabled = not available
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if available else Control.CURSOR_ARROW
	title.add_theme_color_override("font_color", P.TEXT if available else P.TEXT_DIM)
	rank.add_theme_color_override("font_color", P.TEXT_DIM)
	delta.add_theme_color_override("font_color", P.TEAL if available else P.TEXT_DIM)
	cost.add_theme_color_override("font_color", P.TEXT if available else (P.TEXT_DIM if complete or funding >= 1 else P.DANGER))
	cost.modulate.a = 1.0 if available else 0.7
	reason.add_theme_color_override("font_color", P.TEXT_DIM)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), P.NAVY)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * funding, size.y)), P.FUNDING)
	if is_hovered() and not disabled:
		draw_rect(Rect2(Vector2.ZERO, size), P.SLATE)
	if not disabled:
		draw_rect(Rect2(Vector2.ZERO, Vector2(2, size.y)), P.AMBER)
	if has_focus():
		draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2), P.AMBER, false, 2)
