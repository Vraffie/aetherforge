extends RefCounted
const Palette = preload("res://art/palette.gd")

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

static func _buttons(theme: Theme, kind: String, fill: Color, ink: Color, active: Color) -> void:
	if kind != "Button":
		theme.set_type_variation(kind, "Button")
	theme.set_stylebox("normal", kind, _box(fill))
	var hover_fill := fill.lightened(0.04) if kind in ["PrimaryButton", "EmberButton"] else Palette.SLATE
	theme.set_stylebox("hover", kind, _box(hover_fill))
	var pressed := _box(active)
	pressed.content_margin_left += 1
	pressed.content_margin_top += 1
	pressed.content_margin_right -= 1
	pressed.content_margin_bottom -= 1
	theme.set_stylebox("pressed", kind, pressed)
	var hover_pressed := pressed.duplicate() as StyleBoxFlat
	hover_pressed.bg_color = active.lightened(0.04)
	theme.set_stylebox("hover_pressed", kind, hover_pressed)
	theme.set_stylebox("disabled", kind, _box(Palette.NAVY))
	var focus := _box(Color.TRANSPARENT, Palette.AMBER, 2)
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
	_buttons(theme, "Button", Palette.SLATE, Palette.TEXT, Palette.FUNDING)
	_buttons(theme, "PrimaryButton", Palette.AMBER, Palette.VOID, Palette.AMBER_DIM.lightened(0.08))
	_buttons(theme, "EmberButton", Palette.EMBER, Palette.VOID, Palette.EMBER.darkened(0.1))
	_buttons(theme, "QuietButton", Color.TRANSPARENT, Palette.TEXT_DIM, Palette.SLATE)
	# A one-sign button such as ‹ or ›: no wider than its touch target.
	_buttons(theme, "StepButton", Color.TRANSPARENT, Palette.TEXT_DIM, Palette.SLATE)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var narrow := theme.get_stylebox(state, "StepButton") as StyleBoxFlat
		narrow.content_margin_left = 4
		narrow.content_margin_right = 4
	_buttons(theme, "TabButton", Color.TRANSPARENT, Palette.TEXT, Palette.SLATE)
	_buttons(theme, "NavButton", Color.TRANSPARENT, Palette.TEXT, Palette.SLATE)
	# The choice in force among several. It stays bright while it cannot be pressed.
	_buttons(theme, "SelectedButton", Palette.SLATE, Palette.TEXT, Palette.SLATE)
	var chosen := _box(Palette.SLATE, Palette.AMBER, 2)
	theme.set_stylebox("normal", "SelectedButton", chosen)
	theme.set_stylebox("disabled", "SelectedButton", chosen)
	theme.set_color("font_disabled_color", "SelectedButton", Palette.TEXT)
	var selected := _box(Palette.SLATE)
	selected.border_color = Palette.AMBER
	selected.border_width_left = 2
	theme.set_stylebox("pressed", "NavButton", selected)
	theme.set_stylebox("hover_pressed", "NavButton", selected)
	var tab_selected := _box(Palette.SLATE)
	tab_selected.border_color = Palette.AMBER
	tab_selected.border_width_bottom = 2
	theme.set_stylebox("pressed", "TabButton", tab_selected)
	theme.set_stylebox("hover_pressed", "TabButton", tab_selected)
	theme.set_color("font_color", "CheckButton", Palette.TEXT)
	theme.set_color("font_color", "Label", Palette.TEXT)
	theme.set_type_variation("Numbers", "Label")
	theme.set_font("font", "Numbers", load("res://art/fonts/Numbers.ttf"))
	theme.set_constant("separation", "VBoxContainer", 12)
	theme.set_constant("separation", "HBoxContainer", 8)
	var track := _box(Palette.VOID)
	var filled := _box(Palette.TEAL_DIM)
	for box in [track, filled]:
		box.set_content_margin_all(0)
		box.set_corner_radius_all(0)
	theme.set_stylebox("background", "ProgressBar", track)
	theme.set_stylebox("fill", "ProgressBar", filled)
	theme.set_stylebox("panel", "PanelContainer", _box(Palette.NAVY))
	theme.set_type_variation("ResourcePanel", "PanelContainer")
	var resource := _box(Color.TRANSPARENT)
	resource.content_margin_left = 4
	resource.content_margin_right = 4
	theme.set_stylebox("panel", "ResourcePanel", resource)
	theme.set_stylebox("panel", "TabContainer", StyleBoxEmpty.new())
	theme.set_stylebox("panel", "PopupPanel", _box(Palette.NAVY, Palette.EDGE, 1))
	return theme
