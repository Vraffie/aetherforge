extends VBoxContainer
signal screen_requested(id: String)
signal pins_requested(ids: Array)
const Screens = preload("res://domains/screens.gd")
const Unlocks = preload("res://domains/unlocks.gd")
const ScreenButton = preload("res://ui/screen_button.gd")
const Design = preload("res://ui/design.gd")
const Upcoming = preload("res://domains/upcoming.gd")
const Palette = preload("res://art/palette.gd")
var editing: bool = false
var pins: Array[String] = []
var goals: Dictionary = {}
var fresh: Array[String] = [] # Screens with something not yet seen.
var hint: Label
var tiles: Dictionary = {}
var edit_button: Button
var archive_button: Button
var next_label: Label
var show_locked: bool = false
var upcoming: VBoxContainer
var planned: Array[Button] = [] # One greyed entry for each feature not built yet.

func _init() -> void:
	add_theme_constant_override("separation", Design.SPACE)
	hint = Design.line(self, "Discoveries", "section")
	var grid := Design.grid(self, 150, 3)
	for id in Screens.IDS:
		var tile := ScreenButton.new("nav." + id, Screens.TITLES[id], 32.0, 104.0)
		tile.wrap_note()
		tile.pressed.connect(_pick.bind(id))
		grid.add_child(tile)
		tiles[id] = tile
	next_label = Design.line(self, "", "detail")
	archive_button = Design.button(self, "View future discoveries", func():
		show_locked = not show_locked
		_redraw(), "QuietButton")
	edit_button = Design.button(self, "Customize bottom bar", func(): set_editing(not editing), "QuietButton")
	_build_upcoming()

func _build_upcoming() -> void:
	upcoming = Design.stack(self)
	for group in [["Coming next", Upcoming.NEXT], ["Further down", Upcoming.LATER]]:
		if group[1].is_empty():
			continue
		Design.line(upcoming, group[0], "section")
		var entries := Design.grid(upcoming, 240, 2)
		for entry in group[1]:
			var tile := Design.button(entries, "%s · Not built yet\n%s" % entry, func(): pass, "QuietButton")
			tile.disabled = true
			tile.focus_mode = Control.FOCUS_NONE
			planned.append(tile)

func set_editing(on: bool) -> void:
	editing = on
	_redraw()

func show_state(session) -> void:
	pins = session.pins.duplicate()
	fresh = session.fresh.duplicate()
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
		var new_here := fresh.has(id) and not locked
		tile.visible = editing or (locked and show_locked) or (not locked and (not pinned or new_here))
		tile.toggle_mode = editing
		tile.set_pressed_no_signal(editing and pinned)
		tile.set_greyed((locked and not (editing and pinned)) or (editing and full and not pinned))
		var words := ""
		if locked:
			words = "Locked: " + goals[id]
		elif editing:
			words = "On the bar" if pinned else ("Bar is full" if full else "Tap to pin")
		elif new_here:
			words = "New"
		tile.set_note(words, Palette.AMBER if new_here and not editing else Palette.TEXT_DIM)
	next_label.text = ""
	for id in ["automatons", "skills", "research", "veins", "market", "lodes", "reforge"]:
		if goals.has(id):
			next_label.text = "Next discovery · %s\n%s" % [Screens.TITLES[id], goals[id]]
			break
	next_label.visible = not editing and not show_locked and not goals.is_empty()
	archive_button.visible = not editing and not goals.is_empty()
	archive_button.text = "Hide future discoveries" if show_locked else "View future discoveries"
	edit_button.text = "Done" if editing else "Customize bottom bar"
	upcoming.visible = not editing and not planned.is_empty()
	hint.text = "%d of %d pinned · tap a screen to change it" % [pins.size(), Screens.MAX_PINS] if editing else "Discoveries"
