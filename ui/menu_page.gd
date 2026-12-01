extends VBoxContainer
signal screen_requested(id: String)
signal pins_requested(ids: Array)
const Screens = preload("res://domains/screens.gd")
const Unlocks = preload("res://domains/unlocks.gd")
const MenuTile = preload("res://ui/menu_tile.gd")
const Bevel = preload("res://art/bevel.gd")
const Design = preload("res://ui/design.gd")
const Upcoming = preload("res://domains/upcoming.gd")
const Palette = preload("res://art/palette.gd")
# The three groups of the menu. A screen listed in neither of the last two is Permanent.
const THIS_REFORGE: Array = ["excavation", "forge", "market"]
const OTHER: Array = ["records", "statistics", "settings"]
const SECTIONS: Array = [["permanent", "Permanent", Palette.AMBER], ["reforge", "This Reforge", Palette.VIOLET], ["other", "Other", Palette.TEAL]]
const COLUMNS := 4
var editing: bool = false
var pins: Array[String] = []
var goals: Dictionary = {}
var fresh: Array[String] = [] # Screens with something not yet seen.
var hint: Label
var tiles: Dictionary = {}
var headers: Dictionary = {}
var edit_button: Button
var upcoming: VBoxContainer
var planned: Array[Button] = [] # One greyed entry for each feature not built yet.

static func section_of(id: String) -> String:
	return "reforge" if THIS_REFORGE.has(id) else ("other" if OTHER.has(id) else "permanent")

func _init() -> void:
	add_theme_constant_override("separation", Design.SPACE)
	for section in SECTIONS:
		headers[section[0]] = _header(section[1], section[2])
		var grid := GridContainer.new()
		grid.columns = COLUMNS
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		add_child(grid)
		for id in Screens.IDS:
			if section_of(id) != section[0]:
				continue
			var tile := MenuTile.new("nav." + id, Screens.TITLES[id], section[2])
			tile.pressed.connect(_pick.bind(id))
			grid.add_child(tile)
			tiles[id] = tile
	hint = Design.line(self, "", "detail")
	edit_button = Design.button(self, "Setup pins", func(): set_editing(not editing), "QuietButton")
	edit_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	edit_button.custom_minimum_size.x = 160
	_build_upcoming()

# A raised strip about half the page wide, naming a group of tiles.
func _header(words: String, accent: Color) -> PanelContainer:
	var strip := PanelContainer.new()
	var box := Bevel.new(Palette.SLATE.lerp(accent, 0.22), 4.0)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 5
	box.content_margin_bottom = 9
	strip.add_theme_stylebox_override("panel", box)
	strip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	strip.custom_minimum_size.x = 200
	add_child(strip)
	Design.line(strip, words, "section")
	return strip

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
	hint.text = ""
	_redraw()

func show_state(session) -> void:
	pins = session.pins.duplicate()
	fresh = session.fresh.duplicate()
	goals = {}
	for id in Screens.IDS:
		if not Unlocks.open(session, id):
			goals[id] = Unlocks.goal(session, id)
	_redraw()

# What a locked tile's tag says: a floor number, a count, or nothing but the padlock.
static func short_goal(words: String) -> Dictionary:
	var found := RegEx.create_from_string("(\\d+)/(\\d+)").search(words)
	if found != null:
		return {"text": found.get_string(), "floor": false}
	found = RegEx.create_from_string("floor (\\d+)").search(words)
	if found != null:
		return {"text": found.get_string(1), "floor": true}
	return {"text": "", "floor": false}

func _pick(id: String) -> void:
	if not editing:
		if goals.has(id):
			hint.text = "%s · %s" % [Screens.TITLES[id], goals[id]]
			hint.show()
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
		var tile: MenuTile = tiles[id]
		var pinned := pins.has(id)
		var locked := goals.has(id)
		tile.toggle_mode = editing
		tile.set_pressed_no_signal(editing and pinned)
		tile.set_locked(locked and not (editing and pinned))
		tile.set_greyed(editing and full and not pinned)
		# While choosing pins, a full bar takes no more and a locked screen cannot join it.
		tile.disabled = editing and not pinned and (full or locked)
		tile.tooltip_text = "%s · Locked: %s" % [Screens.TITLES[id], goals[id]] if locked else Screens.TITLES[id]
		if tile.locked:
			var tag := short_goal(goals[id])
			tile.set_note(tag.text, Palette.TEXT_DIM, tag.floor)
		elif editing:
			tile.set_note("Pinned" if pinned else "", Palette.AMBER)
		else:
			tile.set_note("New" if fresh.has(id) else "", Palette.AMBER)
	edit_button.text = "Done" if editing else "Setup pins"
	upcoming.visible = not editing and not planned.is_empty()
	if editing:
		hint.text = "%d of %d pinned · tap a screen to change it" % [pins.size(), Screens.MAX_PINS]
	elif not goals.has(_hinted()):
		hint.text = ""
	hint.visible = not hint.text.is_empty()

# The screen whose goal the line under the tiles is showing.
func _hinted() -> String:
	for id in goals:
		if hint.text.begins_with(Screens.TITLES[id] + " · "):
			return id
	return ""
