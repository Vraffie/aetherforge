extends VBoxContainer
# One screen of the venture engine: sections of rows with their buttons, drawn
# from the description the engine gives. Widgets are kept and reused, so a button
# stays where it is while the game runs. Changes nothing itself.
signal action_requested(action: String, args: Dictionary)
const Design = preload("res://ui/design.gd")
const Palette = preload("res://art/palette.gd")
var screen: String
var intro: Label
var body: VBoxContainer
var sections: Array = [] # {box, title, note, grid, rows}
var buttons: Array[Button] = [] # Every button made, shown or not.

func _init(screen_id: String = "") -> void:
	screen = screen_id
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", Design.SPACE)
	intro = Design.line(self, "", "detail")
	body = Design.stack(self)

func show_state(s) -> void:
	var data: Dictionary = s.ventures.view(s, screen)
	intro.text = data.intro
	while sections.size() < data.sections.size():
		_add_section()
	for i in range(sections.size()):
		var section: Dictionary = sections[i]
		section.box.visible = i < data.sections.size()
		if section.box.visible:
			_show_section(section, data.sections[i])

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
	var title := Design.line(card)
	title.add_theme_color_override("font_color", Palette.AMBER)
	var text := Design.line(card, "", "detail")
	section.rows.append({"panel": panel, "card": card, "title": title, "text": text, "buttons": []})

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
			_show_row(row, data.rows[i])

func _show_row(row: Dictionary, data: Dictionary) -> void:
	row.title.text = data.title
	row.text.text = data.text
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
		button.text = wanted.text
		button.disabled = not wanted.enabled
		button.set_meta("call", [wanted.action, wanted.args])

func _press(button: Button) -> void:
	if button.has_meta("call"):
		var call: Array = button.get_meta("call")
		action_requested.emit(call[0], call[1].duplicate())
