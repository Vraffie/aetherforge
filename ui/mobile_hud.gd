extends VBoxContainer
# The phone's top bar: Temper and the player level on the left, what the dig is
# holding in the middle, and statistics and settings at the right.
signal screen_requested(id: String)
const Palette = preload("res://art/palette.gd")
const Bevel = preload("res://art/bevel.gd")
const Icon = preload("res://art/icon.gd")
const IconArt = preload("res://art/workshop_icon.gd")
const Materials = preload("res://content/materials.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Design = preload("res://ui/design.gd")
const Fx = preload("res://art/fx.gd")
const GAIN_SECONDS: float = 1.2 # How long a "+N" stays before it fades.
var popups: Dictionary = {} # A chip's id to its "+N" label while it shows.
var _held: Dictionary = {} # The amounts at the last update.
var _holder: int = 0 # The game those amounts belong to.
var _metal: int = -1
var values: Dictionary = {} # "temper", "gold", "ore" and "bar" to their number labels.
var pills: Dictionary = {}
var temper_icon
var level_badge: Label
var xp_text: Label
var xp_bar: ProgressBar
var buttons: Dictionary = {}

func _init() -> void:
	# Two rows: the level and the two buttons on top, then every held amount, each
	# icon with its number at a readable size.
	add_theme_constant_override("separation", 2)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	add_child(top)
	var badge := _panel(top, Palette.TEAL.darkened(0.45), 3.0)
	badge.custom_minimum_size = Vector2(34, 34)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	level_badge = _text(badge, 15)
	level_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var xp := _column(top)
	xp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp.add_theme_constant_override("separation", 2)
	xp_text = _text(xp, 14)
	xp_text.add_theme_color_override("font_color", Palette.TEXT_DIM)
	xp_bar = ProgressBar.new()
	xp_bar.show_percentage = false
	xp_bar.custom_minimum_size.y = 7
	xp.add_child(xp_bar)
	for id in ["statistics", "settings"]:
		var button := Design.button(top, "", func(): screen_requested.emit(id))
		button.custom_minimum_size = Vector2(48, 48)
		button.size_flags_horizontal = Control.SIZE_SHRINK_END
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.tooltip_text = id.capitalize()
		var art := Icon.new("nav." + id, 24.0)
		button.add_child(art)
		art.set_anchors_preset(Control.PRESET_CENTER)
		art.offset_left = -12
		art.offset_right = 12
		art.offset_top = -14
		art.offset_bottom = 10
		buttons[id] = button
	var stock := HBoxContainer.new()
	stock.add_theme_constant_override("separation", 4)
	add_child(stock)
	_pill(stock, "temper", Palette.VIOLET)
	_pill(stock, "ore", Palette.TEXT_DIM)
	_pill(stock, "bar", Palette.TEXT_DIM)
	_pill(stock, "gold", Palette.AMBER)
	_pill(stock, "marks", Palette.TEAL)

func _column(parent: Node) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(box)
	return box

func _panel(parent: Node, colour: Color, lip: float) -> PanelContainer:
	var panel := PanelContainer.new()
	var box := Bevel.new(colour, lip)
	box.content_margin_left = 6
	box.content_margin_right = 6
	box.content_margin_top = 2
	box.content_margin_bottom = 2 + lip
	panel.add_theme_stylebox_override("panel", box)
	parent.add_child(panel)
	return panel

func _text(parent: Node, pixels: int) -> Label:
	var label := Label.new()
	label.theme_type_variation = "Numbers"
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", Palette.TEXT)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label

func _pill(parent: Node, id: String, ink: Color) -> void:
	var panel := _panel(parent, Palette.SLATE, 3.0)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Tighter at the sides than other panels, so large amounts fit a 360 px phone.
	var box: StyleBox = panel.get_theme_stylebox("panel")
	box.content_margin_left = 4
	box.content_margin_right = 4
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	panel.add_child(row)
	var icon := IconArt.new(id, 16)
	icon.ink = ink
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	values[id] = _text(row, 14)
	values[id].clip_text = true
	values[id].custom_minimum_size.x = 20
	values[id].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	values[id].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pills[id] = panel
	if id == "temper":
		temper_icon = icon

# Five chips share a 360 px phone, so a long amount steps its size down until it fits.
# 38 px is the room a number has there, and stands in until the first layout.
func _fit(label: Label, text: String) -> void:
	label.text = text
	var font: Font = label.get_theme_font("font")
	var room := maxf(38.0, label.size.x)
	for pixels in [14, 12, 11, 10, 9]:
		label.add_theme_font_size_override("font_size", pixels)
		if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x <= room + 1.0:
			return

# Scientific and engineering print one decimal more than a chip has room for. The
# tooltip keeps the whole amount.
func _short(value: int) -> String:
	var text := Design.amount(value)
	var e := text.find("e")
	if e > 0 and text.left(e).contains("."):
		return text.left(e - 1).trim_suffix(".") + text.substr(e)
	return text

func show_state(model) -> void:
	var tier: int = model.mining.tier()
	var amounts := {"ore": model.mining.ores()[tier], "bar": model.refinery.stock()[tier], "gold": model.market.balance(), "marks": model.bastion.marks()}
	for id in amounts:
		_fit(values[id], _short(amounts[id]))
		pills[id].tooltip_text = str(amounts[id])
	for id in ["ore", "bar"]:
		pills[id].tooltip_text = "%s %s · %d" % [Materials.ORES[tier], "ore" if id == "ore" else "bars", amounts[id]]
	pills.gold.tooltip_text = "Gold · %d" % amounts["gold"]
	pills.marks.tooltip_text = "Marks · %d" % amounts["marks"]
	var watched := amounts.duplicate()
	watched.temper = model.prestige.temper()
	# Held Temper, and in brackets what a Reforge would pay now.
	var gain: int = 0
	if Reforge.defense_ready(model):
		gain = Reforge.temper_for(model.player_level(), model.prestige.heirlooms(), model.prestige.great_heirlooms(), model.prestige.reforges() == 0)
	pills.temper.visible = model.prestige.temper() > 0 or model.prestige.reforges() > 0 or gain > 0
	_fit(values.temper, _short(model.prestige.temper()) + ("▲" if gain > 0 else ""))
	temper_icon.dot = Palette.EMBER if gain > 0 else Color(0, 0, 0, 0)
	temper_icon.queue_redraw()
	pills.temper.tooltip_text = "Temper held · %d more from a Reforge now" % gain if gain > 0 else "Temper held"
	_show_gains(model.get_instance_id(), tier, watched)
	var level: int = model.player_level()
	level_badge.text = str(level)
	if level >= model.level_limit():
		xp_text.text = "Level capped"
		xp_bar.value = xp_bar.max_value
		return
	var into: int = model.xp.total() - PlayerLevel.total_for(level)
	var need: int = PlayerLevel.cost(level)
	xp_text.text = "%d/%d XP" % [into / PlayerLevel.POINT, need]
	xp_bar.value = 100.0 * into / (need * PlayerLevel.POINT)

# A "+N" under each chip whose amount rose since the last update of the same
# game. Ore and bars are compared within one metal only.
func _show_gains(holder: int, metal: int, amounts: Dictionary) -> void:
	if holder != _holder:
		_held.clear()
		for popup in popups.values():
			popup.queue_free()
		popups.clear()
	elif metal != _metal:
		_held.erase("ore")
		_held.erase("bar")
	_holder = holder
	_metal = metal
	for id in amounts:
		var before: int = _held.get(id, amounts[id])
		_held[id] = amounts[id]
		if amounts[id] > before:
			_pop(id, amounts[id] - before)

# One label per chip: gains that arrive while it shows are added to it. It is
# top level so that neither the row nor the chip makes room for it.
func _pop(id: String, gain: int) -> void:
	if not is_visible_in_tree() or not pills[id].visible:
		return
	var popup: Label = popups.get(id)
	var fresh := popup == null
	if fresh:
		popup = _text(self, 13)
		popup.top_level = true
		popup.z_index = 5
		popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
		popup.add_theme_color_override("font_color", Palette.AMBER)
		popup.add_theme_color_override("font_outline_color", Palette.NAVY)
		popup.add_theme_constant_override("outline_size", 5)
		popups[id] = popup
	var total: int = int(popup.get_meta("gain", 0)) + gain
	popup.set_meta("gain", total)
	popup.text = "+" + _short(total)
	popup.reset_size()
	var chip: Rect2 = pills[id].get_global_rect()
	popup.global_position.x = chip.end.x - popup.size.x - 2.0
	if not fresh:
		return
	var rest := chip.end.y - 4.0
	popup.global_position.y = rest if Fx.reduced else rest - 8.0
	var tween := popup.create_tween()
	if not Fx.reduced:
		tween.tween_property(popup, "global_position:y", rest, 0.2)
	tween.tween_interval(GAIN_SECONDS)
	tween.tween_property(popup, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func():
		popups.erase(id)
		popup.queue_free())
