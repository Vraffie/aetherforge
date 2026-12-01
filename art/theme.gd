extends RefCounted
const Palette = preload("res://art/palette.gd")
const Bevel = preload("res://art/bevel.gd")

static func _box(fill: Color, edge: Color = Color.TRANSPARENT, width: int = 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(width)
	box.set_corner_radius_all(0)
	box.corner_detail = 1
	box.anti_aliasing = false
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box

# A raised block with the usual text margins. The lower margin holds the lip.
static func block(face: Color, lip: float = 4.0, outline: Color = Palette.VOID) -> StyleBox:
	var box := Bevel.new(face, lip)
	box.outline = outline
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 8
	box.content_margin_bottom = 8 + lip
	return box

# The same block pushed down onto its surface: the text moves with it.
static func _down(face: Color, lip: float, outline: Color = Palette.VOID) -> StyleBox:
	var box := block(face, 1.0, outline)
	box.content_margin_top = 8 + lip - 1
	box.content_margin_bottom = 9
	return box

static func _buttons(theme: Theme, kind: String, fill: Color, ink: Color, active: Color, lip: float = 4.0) -> void:
	if kind != "Button":
		theme.set_type_variation(kind, "Button")
	theme.set_stylebox("normal", kind, block(fill, lip))
	theme.set_stylebox("hover", kind, block(fill.lightened(0.05), lip))
	theme.set_stylebox("pressed", kind, _down(active, lip))
	theme.set_stylebox("hover_pressed", kind, _down(active.lightened(0.04), lip))
	theme.set_stylebox("disabled", kind, block(Palette.NAVY.lightened(0.02), minf(lip, 2.0)))
	var focus := _box(Color.TRANSPARENT, Palette.AMBER, 2)
	focus.set_corner_radius_all(6)
	focus.corner_detail = 4
	focus.draw_center = false
	theme.set_stylebox("focus", kind, focus)
	for state in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(state, kind, ink)
	theme.set_color("font_disabled_color", kind, Palette.TEXT_DIM)
	theme.set_font_size("font_size", kind, 16)

static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font = load("res://art/fonts/Inter.ttf")
	theme.default_font_size = 16
	_buttons(theme, "Button", Palette.RAISED, Palette.TEXT, Palette.FUNDING)
	_buttons(theme, "PrimaryButton", Palette.AMBER, Palette.VOID, Palette.AMBER.darkened(0.1))
	_buttons(theme, "EmberButton", Palette.EMBER, Palette.VOID, Palette.EMBER.darkened(0.1))
	_buttons(theme, "QuietButton", Palette.SLATE, Palette.TEXT_DIM, Palette.FUNDING, 3.0)
	# A one-sign button such as ‹ or ›: no wider than its touch target.
	_buttons(theme, "StepButton", Palette.SLATE, Palette.TEXT_DIM, Palette.FUNDING, 3.0)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var narrow := theme.get_stylebox(state, "StepButton")
		narrow.content_margin_left = 4
		narrow.content_margin_right = 4
	_buttons(theme, "TabButton", Palette.SLATE, Palette.TEXT, Palette.FUNDING, 3.0)
	_buttons(theme, "NavButton", Palette.SLATE, Palette.TEXT, Palette.FUNDING, 3.0)
	# The choice in force among several. It stays bright while it cannot be pressed.
	_buttons(theme, "SelectedButton", Palette.RAISED, Palette.TEXT, Palette.RAISED)
	var chosen := block(Palette.RAISED, 4.0, Palette.AMBER)
	theme.set_stylebox("normal", "SelectedButton", chosen)
	theme.set_stylebox("disabled", "SelectedButton", chosen)
	theme.set_color("font_disabled_color", "SelectedButton", Palette.TEXT)
	for kind in ["NavButton", "TabButton"]:
		var selected := _down(Palette.RAISED, 3.0, Palette.AMBER)
		theme.set_stylebox("pressed", kind, selected)
		theme.set_stylebox("hover_pressed", kind, selected)
	theme.set_color("font_color", "CheckButton", Palette.TEXT)
	theme.set_color("font_color", "Label", Palette.TEXT)
	theme.set_type_variation("Numbers", "Label")
	theme.set_font("font", "Numbers", load("res://art/fonts/Numbers.ttf"))
	theme.set_constant("separation", "VBoxContainer", 12)
	theme.set_constant("separation", "HBoxContainer", 8)
	# Bars sit in a slot and have a lit top edge.
	var track := _box(Palette.VOID, Palette.EDGE, 1)
	var filled := _box(Palette.TEAL_DIM, Palette.TEAL.lightened(0.3))
	filled.border_width_top = 2
	for box in [track, filled]:
		box.set_content_margin_all(0)
		box.set_corner_radius_all(2)
	theme.set_stylebox("background", "ProgressBar", track)
	theme.set_stylebox("fill", "ProgressBar", filled)
	var card := block(Palette.NAVY, 3.0)
	var flat := _box(Palette.NAVY)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		card.set_content_margin(side, flat.get_margin(side))
	theme.set_stylebox("panel", "PanelContainer", card)
	theme.set_type_variation("ResourcePanel", "PanelContainer")
	var resource := _box(Color.TRANSPARENT)
	resource.content_margin_left = 4
	resource.content_margin_right = 4
	theme.set_stylebox("panel", "ResourcePanel", resource)
	theme.set_stylebox("panel", "TabContainer", StyleBoxEmpty.new())
	theme.set_stylebox("panel", "PopupPanel", _box(Palette.NAVY, Palette.EDGE, 1))
	return theme
