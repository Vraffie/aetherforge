extends HBoxContainer
# The bottom bar: the pinned screens, then the main menu.
signal screen_requested(id: String)
signal menu_requested
const Screens = preload("res://domains/screens.gd")
const Unlocks = preload("res://domains/unlocks.gd")
const ScreenButton = preload("res://ui/screen_button.gd")
const Palette = preload("res://art/palette.gd")
const HEIGHT: float = 64.0
var buttons: Dictionary = {} # Screen id to button. Unpinned ones are hidden.
var menu_button: ScreenButton

func _init() -> void:
	add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	for id in Screens.IDS:
		buttons[id] = _add(group, "nav." + id, Screens.TITLES[id])
		buttons[id].pressed.connect(func(): screen_requested.emit(id))
	menu_button = _add(group, "nav.menu", "More")
	menu_button.pressed.connect(func(): menu_requested.emit())

func _add(group: ButtonGroup, art_id: String, title: String) -> ScreenButton:
	var button := ScreenButton.new(art_id, title, 24.0, HEIGHT)
	button.toggle_mode = true
	button.button_group = group
	add_child(button)
	return button

# `current` is the screen being shown, or "" for the main menu. A screen that is
# not on the bar lights up the main menu, where it was opened from. A pinned screen
# that is still locked is greyed out; the main menu shows its goal.
func show_state(session, current: String) -> void:
	var pins: Array[String] = session.navigation.pins()
	for id in Screens.IDS:
		buttons[id].visible = pins.has(id)
		var open := Unlocks.open(session, id)
		buttons[id].set_greyed(not open)
		_mark(buttons[id], open and session.navigation.fresh().has(id))
	# What is not on the bar is found through the menu, so the menu carries its mark.
	_mark(menu_button, session.navigation.fresh().any(func(id): return not pins.has(id) and Unlocks.open(session, id)))
	for i in range(pins.size()):
		move_child(buttons[pins[i]], i)
	move_child(menu_button, -1)
	var lit: ScreenButton = buttons[current] if pins.has(current) else menu_button
	lit.button_pressed = true

func _mark(button: ScreenButton, on: bool) -> void:
	button.set_note("New" if on else "", Palette.AMBER)
