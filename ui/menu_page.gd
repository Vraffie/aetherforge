extends VBoxContainer
# The main menu: every screen that is not on the bottom bar, and the place where
# the bar is chosen.
signal screen_requested(id: String)
signal pins_requested(ids: Array)
const Screens = preload("res://domains/screens.gd")
const Unlocks = preload("res://domains/unlocks.gd")
const ScreenButton = preload("res://ui/screen_button.gd")
var editing: bool = false
var pins: Array[String] = []
var goals: Dictionary = {} # Locked screen id to what opens it.
var hint: Label
var tiles: Dictionary = {} # Screen id to tile.
var edit_button: Button

func _init() -> void:
	add_theme_constant_override("separation", 10)
	var heading := Label.new()
	heading.text = "Main menu"
	heading.add_theme_font_size_override("font_size", 20)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(heading)
	hint = Label.new()
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	add_child(grid)
	for id in Screens.IDS:
		var tile := ScreenButton.new("nav." + id, Screens.TITLES[id], 56.0, 132.0)
		tile.wrap_note()
		tile.pressed.connect(_pick.bind(id))
		grid.add_child(tile)
		tiles[id] = tile
	edit_button = Button.new()
	edit_button.custom_minimum_size.y = 48
	edit_button.pressed.connect(func(): set_editing(not editing))
	add_child(edit_button)

func set_editing(on: bool) -> void:
	editing = on
	_redraw()

func show_state(session) -> void:
	pins = session.pins.duplicate()
	goals = {}
	for id in Screens.IDS:
		if not Unlocks.open(session, id):
			goals[id] = Unlocks.goal(session, id)
	_redraw()

func _pick(id: String) -> void:
	if not editing:
		screen_requested.emit(id)
		return
	var wanted := pins.duplicate()
	if wanted.has(id):
		wanted.erase(id)
	else:
		wanted.append(id)
	pins_requested.emit(wanted)

func _redraw() -> void:
	var full := pins.size() >= Screens.MAX_PINS
	for id in Screens.IDS:
		var tile: ScreenButton = tiles[id]
		var pinned := pins.has(id)
		var locked := goals.has(id)
		# A locked screen is always listed, so that its goal can be read. It can be
		# taken off the bar, but not put on it.
		tile.visible = editing or not pinned or locked
		tile.toggle_mode = editing
		tile.set_pressed_no_signal(editing and pinned)
		tile.set_greyed((locked and not (editing and pinned)) or (editing and full and not pinned))
		var words := ""
		if locked:
			words = "Locked: " + goals[id]
		elif editing:
			words = "On the bar" if pinned else ("Bar is full" if full else "Tap to pin")
		tile.set_note(words)
	edit_button.text = "Done" if editing else "Choose bottom bar screens"
	if editing:
		hint.text = "%d of %d on the bar. Tap a screen to pin it or take it off. New pins go to the right." % [pins.size(), Screens.MAX_PINS]
	else:
		hint.text = "Open screens on the bottom bar are not listed here."
