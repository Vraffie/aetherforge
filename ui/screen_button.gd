extends Button
# A button that names a screen with its icon and a caption under it.
const Icon = preload("res://art/icon.gd")
const Palette = preload("res://art/palette.gd")
const SEAM: float = 6.0 # Kept clear at the foot, where a chosen button shows its lit bar.
const SIDE: float = 4.0 # Kept clear at each side, where the frame is drawn.
const CAPTION_SIZE: int = 13
var icon_art: Control
var caption: Label
var note: Label # A second, quieter line, hidden while empty.
var _height: float # The least height. A long note makes the tile taller.

func _init(art_id: String, title: String, icon_pixels: float, height: float) -> void:
	theme_type_variation = "NavButton"
	custom_minimum_size = Vector2(48, height)
	_height = height
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_bottom = -SEAM
	icon_art = Icon.new(art_id, icon_pixels)
	icon_art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(icon_art)
	caption = _line(column, title, CAPTION_SIZE, Palette.TEXT)
	note = _line(column, "", 12, Palette.TEXT_DIM)
	note.hide()
	column.minimum_size_changed.connect(_fit.bind(column))

# A button takes no size from its children, so the tile sizes itself.
func _fit(column: Control) -> void:
	custom_minimum_size.y = maxf(_height, column.get_combined_minimum_size().y + 8)

func _line(parent: Control, words: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = words
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

# For narrow buttons: the caption steps down in size until it clears the frame.
func fit_caption() -> void:
	resized.connect(_fit_words)

func _fit_words() -> void:
	var font := caption.get_theme_font("font")
	var pixels := CAPTION_SIZE
	while pixels > CAPTION_SIZE - 2 and font.get_string_size(caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > size.x - SIDE * 2:
		pixels -= 1
	caption.add_theme_font_size_override("font_size", pixels)

# For tiles wide enough to hold a long note on two or three lines.
func wrap_note() -> void:
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

# Disabled, with the icon and caption faded to match.
func set_greyed(on: bool) -> void:
	if disabled == on:
		return
	disabled = on
	icon_art.modulate.a = 0.4 if on else 1.0
	caption.add_theme_color_override("font_color", Palette.TEXT_DIM if on else Palette.TEXT)

func set_note(words: String, color: Color = Palette.TEXT_DIM) -> void:
	note.add_theme_color_override("font_color", color)
	note.text = words
	note.visible = words != ""
