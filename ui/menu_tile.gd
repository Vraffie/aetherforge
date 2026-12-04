extends Button
# A main-menu entry: a raised square holding the screen's icon, its name below.
# A locked one shows a padlock, with a short form of its goal on a tag.
const Icon = preload("res://art/icon.gd")
const LockIcon = preload("res://art/workshop_icon.gd")
const Bevel = preload("res://art/bevel.gd")
const Palette = preload("res://art/palette.gd")
const FACE := 72.0
const LABEL := 34.0 # Room for the name on up to two lines.

var art: Icon
var padlock: LockIcon
var floor_icon: LockIcon
var tag: PanelContainer
var caption: Label
var note: Label
var face: Panel
var greyed: bool = false
var locked: bool = false
var _title: String
var _accent: Color
var _normal: Bevel
var _pushed: Bevel

func _init(art_id: String, title: String, accent: Color) -> void:
	_title = title
	_accent = accent
	custom_minimum_size = Vector2(FACE, FACE + LABEL)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	face = _ignore(Panel.new(), self)
	face.anchor_left = 0.5
	face.anchor_right = 0.5
	face.offset_left = -FACE / 2
	face.offset_right = FACE / 2
	face.offset_bottom = FACE
	art = _ignore(Icon.new(art_id, 36.0), face)
	_centre(art, 36.0, -3.0)
	padlock = _ignore(LockIcon.new("lock", 26), face)
	_centre(padlock, 26.0, -10.0)
	tag = _ignore(PanelContainer.new(), face)
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.VOID
	box.set_corner_radius_all(4)
	box.set_content_margin_all(2)
	box.content_margin_left = 5
	box.content_margin_right = 5
	tag.add_theme_stylebox_override("panel", box)
	tag.anchor_left = 0.5
	tag.anchor_right = 0.5
	tag.anchor_top = 1
	tag.anchor_bottom = 1
	tag.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tag.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tag.offset_bottom = -8
	var row: HBoxContainer = _ignore(HBoxContainer.new(), tag)
	row.add_theme_constant_override("separation", 3)
	floor_icon = _ignore(LockIcon.new("floor", 11), row)
	floor_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	note = _text(row, "", 11)
	caption = _text(self, title, 12)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.set_anchors_preset(Control.PRESET_TOP_WIDE)
	caption.offset_top = FACE + 2
	caption.offset_bottom = FACE + LABEL
	tooltip_text = title
	button_down.connect(_paint)
	button_up.connect(_paint)
	toggled.connect(func(_on: bool): _paint())
	set_locked(false)
	set_note("", Palette.TEXT_DIM)

func _ignore(node: Control, parent: Node):
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

func _centre(node: Control, side: float, lift: float) -> void:
	node.set_anchors_preset(Control.PRESET_CENTER)
	node.offset_left = -side / 2
	node.offset_right = side / 2
	node.offset_top = -side / 2 + lift
	node.offset_bottom = side / 2 + lift

func _text(parent: Node, words: String, pixels: int) -> Label:
	var label: Label = _ignore(Label.new(), parent)
	label.text = words
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", Palette.TEXT)
	return label

# A locked tile is dim and flat: the padlock replaces the icon, the name stays
# (dimmed) and the tag states the goal.
func set_locked(on: bool) -> void:
	locked = on
	padlock.visible = on
	art.visible = not on
	caption.text = _title
	caption.add_theme_color_override("font_color", Palette.TEXT_DIM if on or greyed else Palette.TEXT)
	_paint()

func set_greyed(on: bool) -> void:
	greyed = on
	art.modulate.a = 0.4 if on else 1.0
	caption.add_theme_color_override("font_color", Palette.TEXT_DIM if on or locked else Palette.TEXT)
	_paint()

func set_note(words: String, color: Color, floor_number: bool = false) -> void:
	note.text = words
	note.add_theme_color_override("font_color", color)
	floor_icon.visible = floor_number
	tag.visible = not words.is_empty()
	# Back to no width, so it grows evenly from the middle around the new words.
	tag.offset_left = 0
	tag.offset_right = 0

func _paint() -> void:
	var colour := Palette.SLATE.darkened(0.25) if locked or greyed else Palette.SLATE.lerp(_accent, 0.38)
	_normal = Bevel.new(colour, 2.0 if locked else 6.0)
	_pushed = Bevel.new(colour, 1.0)
	var chosen := toggle_mode and button_pressed
	var style := _pushed if is_pressed() and not toggle_mode else _normal
	if chosen:
		style.outline = Palette.AMBER
	face.add_theme_stylebox_override("panel", style)
