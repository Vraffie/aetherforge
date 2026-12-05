extends VBoxContainer
# One screen of the venture engine: sections of rows with their buttons, drawn
# from the description the engine gives. Widgets are kept and reused, so a button
# stays where it is while the game runs. A button described with a "confirm" text
# needs two presses: the first shows that text, the second asks for the action.
# Changes nothing itself.
signal action_requested(action: String, args: Dictionary)
const Design = preload("res://ui/design.gd")
const Palette = preload("res://art/palette.gd")
const Icon = preload("res://art/icon.gd")
const Farm = preload("res://content/farm.gd")
const FARM_SCREENS: Array = ["cultivation", "provisions"]
const JobList = preload("res://content/jobs.gd")
var screen: String
var intro: Label
var body: VBoxContainer
var sections: Array = [] # {box, title, note, grid, rows}
var buttons: Array[Button] = [] # Every button made, shown or not.
var armed: Array = [] # What the button waiting for its second press stands for.
var _armed_shown: bool = false # Whether the last refresh still offered it.

func _init(screen_id: String = "") -> void:
	screen = screen_id
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", Design.SPACE)
	intro = Design.line(self, "", "detail")
	body = Design.stack(self)

func show_state(s) -> void:
	_show(s.ventures.view(s, screen))

func _show(data: Dictionary) -> void:
	intro.text = data.intro
	_armed_shown = false
	while sections.size() < data.sections.size():
		_add_section()
	for i in range(sections.size()):
		var section: Dictionary = sections[i]
		section.box.visible = i < data.sections.size()
		if section.box.visible:
			_show_section(section, data.sections[i])
	if not _armed_shown:
		disarm()

func _add_section() -> void:
	var box := Design.stack(body)
	var title := Design.line(box, "", "section")
	var note := Design.line(box, "", "detail")
	sections.append({"box": box, "title": title, "note": note, "grid": Design.grid(box, 260, 3), "rows": []})

func _add_row(section: Dictionary) -> void:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	section.grid.add_child(panel)
	var card := Design.stack(panel)
	card.add_theme_constant_override("separation", 4)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", Design.SPACE)
	card.add_child(head)
	var icon := Icon.new("", 44.0) # Shown only for a row that names its art.
	icon.visible = false
	head.add_child(icon)
	var title := Design.line(head)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Palette.AMBER)
	var text := Design.line(card, "", "detail")
	section.rows.append({"panel": panel, "card": card, "icon": icon, "title": title, "text": text, "buttons": []})

func _show_section(section: Dictionary, data: Dictionary) -> void:
	section.title.text = data.title
	section.note.text = data.note
	section.note.visible = data.note != ""
	while section.rows.size() < data.rows.size():
		_add_row(section)
	for i in range(section.rows.size()):
		var row: Dictionary = section.rows[i]
		row.panel.visible = i < data.rows.size()
		if row.panel.visible:
			_show_row(row, data.rows[i], data.title)

# `place` is the section's title. It is part of what a button stands for, so a
# list that changes under a waiting confirmation drops it.
func _show_row(row: Dictionary, data: Dictionary, place: String) -> void:
	row.title.text = data.title
	row.text.text = data.text
	_show_icon(row.icon, art_for(screen, data.title), data.buttons.is_empty())
	while row.buttons.size() < data.buttons.size():
		var made := Design.button(row.card, "", func(): pass)
		made.pressed.connect(_press.bind(made))
		row.buttons.append(made)
		buttons.append(made)
	for i in range(row.buttons.size()):
		var button: Button = row.buttons[i]
		button.visible = i < data.buttons.size()
		if not button.visible:
			button.remove_meta("call")
			continue
		var wanted: Dictionary = data.buttons[i]
		var confirm: String = wanted.get("confirm", "")
		button.disabled = not wanted.enabled
		button.set_meta("call", [wanted.action, wanted.args])
		button.set_meta("words", [wanted.text, confirm])
		button.set_meta("key", [place, wanted.action, wanted.args, confirm])
		button.set_meta("selected", wanted.get("selected", false))
		if wanted.enabled and _waiting(button):
			_armed_shown = true
		_face(button)

# The art a row's title names: a crop, a meal, tonic or flask, or a kind of job.
# Chosen here so the engine's description stays words and actions only.
static func art_for(screen_id: String, title: String) -> String:
	var parts := title.split(" · ")
	for entry: Dictionary in JobList.all_jobs():
		if entry.title == parts[0] and _job_screen(entry.section) == screen_id:
			return "job." + entry.section
	if not FARM_SCREENS.has(screen_id):
		return ""
	for part: String in parts:
		var words := part.trim_suffix(", ripe")
		for slot: Dictionary in Farm.SLOTS:
			words = words.trim_prefix(slot.one + ": ") # "Working now" names the slot first.
		for entry: Dictionary in Farm.CROPS:
			if entry.title == words:
				return "crop." + entry.id
		for entry: Dictionary in Farm.ITEMS:
			if entry.title == words:
				return "item." + entry.slot
	return ""

static func _job_screen(section_id: String) -> String:
	for section: Dictionary in JobList.SECTIONS:
		if section.id == section_id:
			return section.screen
	return ""

# A row with nothing to press shows its art faded; its words say why.
func _show_icon(icon: Control, art: String, faded: bool) -> void:
	icon.visible = art != ""
	icon.modulate.a = 0.45 if faded else 1.0
	if icon.id != art:
		icon.id = art
		icon.queue_redraw()

func _waiting(button: Button) -> bool:
	return not armed.is_empty() and button.has_meta("call") and button.get_meta("key") == armed

# The button's words: its own, or what it asks before the second press.
func _face(button: Button) -> void:
	var words: Array = button.get_meta("words")
	var waiting := _waiting(button) and not button.disabled
	button.text = words[1] if waiting else words[0]
	var plain := "SelectedButton" if button.get_meta("selected", false) else "Button"
	button.theme_type_variation = "PrimaryButton" if waiting else plain

# Drops a half-made confirmation.
func disarm() -> void:
	if armed.is_empty():
		return
	armed = []
	for button in buttons:
		if button.has_meta("call"):
			_face(button)

func _press(button: Button) -> void:
	if not button.has_meta("call"):
		return
	if button.get_meta("words")[1] != "" and not _waiting(button):
		disarm()
		armed = button.get_meta("key")
		_face(button)
		return
	disarm()
	var call: Array = button.get_meta("call")
	action_requested.emit(call[0], call[1].duplicate())

# A press anywhere but on the waiting button drops the confirmation.
func _input(event: InputEvent) -> void:
	if armed.is_empty():
		return
	var touched: bool = event is InputEventScreenTouch and event.pressed
	var clicked: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if not touched and not clicked:
		return
	for button in buttons:
		if _waiting(button) and Rect2(Vector2.ZERO, button.size).has_point(button.make_input_local(event).position):
			return
	disarm()

# So does leaving the page.
func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		disarm()
