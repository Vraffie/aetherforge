extends RefCounted
const Palette = preload("res://art/palette.gd")

static func _box(fill: Color, edge: Color, width: int = 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(width)
	box.set_corner_radius_all(8)
	box.set_content_margin_all(10)
	return box

static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 16
	for type in ["Button", "CheckButton"]:
		theme.set_stylebox("normal", type, _box(Palette.SLATE, Palette.EDGE))
		theme.set_stylebox("hover", type, _box(Palette.SLATE.lightened(0.08), Palette.TEAL_DIM))
		theme.set_stylebox("pressed", type, _box(Palette.TEAL_DIM.darkened(0.4), Palette.TEAL))
		theme.set_stylebox("hover_pressed", type, _box(Palette.TEAL_DIM.darkened(0.3), Palette.TEAL))
		theme.set_stylebox("disabled", type, _box(Palette.NAVY, Palette.SLATE))
		var focus := _box(Color.TRANSPARENT, Palette.VIOLET, 2)
		focus.draw_center = false
		theme.set_stylebox("focus", type, focus)
		theme.set_color("font_color", type, Palette.TEXT)
		theme.set_color("font_hover_color", type, Palette.TEXT)
		theme.set_color("font_pressed_color", type, Palette.TEXT)
		theme.set_color("font_disabled_color", type, Palette.TEXT_DIM)
	theme.set_color("font_color", "Label", Palette.TEXT)
	var track := _box(Palette.VOID, Palette.SLATE)
	var filled := _box(Palette.TEAL_DIM, Palette.TEAL)
	for box in [track, filled]:
		box.set_content_margin_all(0)
		box.set_corner_radius_all(4)
	theme.set_stylebox("background", "ProgressBar", track)
	theme.set_stylebox("fill", "ProgressBar", filled)
	theme.set_stylebox("panel", "PanelContainer", _box(Palette.NAVY, Palette.EDGE))
	theme.set_stylebox("panel", "TabContainer", StyleBoxEmpty.new())
	return theme
