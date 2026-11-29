extends VBoxContainer
# Shows what a Reforge pays, loses and keeps, and asks twice before doing it.
signal reforge_requested(revision: String)
const Reforge = preload("res://domains/prestige/reforge.gd")
const Palette = preload("res://art/palette.gd")
var heat_label: Label
var offer_label: Label
var notice_label: Label
var warning_label: Label
var start_button: Button
var cancel_button: Button
var confirm_button: Button
var armed: String = "" # Revision of the offer waiting to be confirmed.
var shown: Dictionary = {}

func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)
	_text("Reforge  ·  restart the dig, keep the heat", 18)
	heat_label = _text("", 14)
	offer_label = _text("", 16)
	var lose := _text("You lose", 16)
	lose.add_theme_color_override("font_color", Palette.AMBER)
	_list(Reforge.RESET_TEXT, "–")
	var keep := _text("You keep", 16)
	keep.add_theme_color_override("font_color", Palette.TEAL)
	_list(Reforge.KEPT_TEXT, "+")
	notice_label = _text("", 14)
	start_button = _make_button(_arm)
	# Cancel takes the first button's place, so a double tap cannot confirm.
	cancel_button = _make_button(disarm)
	cancel_button.text = "Keep digging"
	confirm_button = _make_button(_confirm)
	warning_label = _text("This cannot be undone.", 14)
	disarm()

func _text(text_value: String, size_value: int) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", size_value)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)
	return label

func _list(lines: Array[String], mark: String) -> void:
	for line in lines:
		_text("%s  %s" % [mark, line], 14)

func _make_button(action: Callable) -> Button:
	var button := Button.new()
	button.custom_minimum_size.y = 56
	button.pressed.connect(action)
	add_child(button)
	return button

func _arm() -> void:
	if shown.get("available", false):
		armed = shown.revision
		notice_label.text = ""
		_show_buttons()

func disarm() -> void:
	armed = ""
	_show_buttons()

func _confirm() -> void:
	var seen := armed
	disarm()
	if seen != "":
		reforge_requested.emit(seen)

func _show_buttons() -> void:
	start_button.visible = armed == ""
	for control in [cancel_button, confirm_button, warning_label]:
		control.visible = armed != ""

func show_state(session) -> void:
	shown = Reforge.preview(session)
	# Digging deeper changes the offer, so it has to be read again.
	if armed != "" and armed != shown.revision:
		disarm()
		notice_label.text = "The offer changed. Check it and choose again."
	heat_label.text = "Heat %d: +%d%% pick damage and ore  ·  reforged %d %s" % [session.heat, shown.percent_now - 100, session.reforges, "time" if session.reforges == 1 else "times"]
	if shown.available:
		offer_label.text = "Reforge now: +%d Heat, bonus rises to +%d%%.\nEach floor deeper adds 1 Heat." % [shown.heat_gain, shown.percent_after - 100]
	elif session.mining.deepest < Reforge.GATE_FLOOR:
		offer_label.text = "Reach floor %d to Reforge. Deepest so far: %d." % [Reforge.GATE_FLOOR, session.mining.deepest]
	else:
		offer_label.text = "Heat is full."
	start_button.disabled = not shown.available
	start_button.text = "Reforge for +%d Heat…" % shown.heat_gain if shown.available else "Reforge"
	confirm_button.text = "Confirm: reforge for +%d Heat" % shown.heat_gain
