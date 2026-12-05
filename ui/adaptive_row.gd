extends BoxContainer
# Pair a description and action horizontally when space permits; stack on phones.
func _init() -> void:
	vertical = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)
	resized.connect(_arrange)
	sort_children.connect(_arrange)

func _arrange() -> void:
	vertical = size.x < 500
	for child in get_children():
		if child is Button:
			child.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			if child.has_meta("offered"):
				_place(child, vertical)

# Shows or blanks a row's button.
static func offer(button: Button, open: bool) -> void:
	button.set_meta("offered", open)
	_place(button, (button.get_parent() as BoxContainer).vertical)

# Beside the words a spare button keeps its place, so they do not rewrap.
# Stacked, it would only leave a hole, so it goes.
static func _place(button: Button, stacked: bool) -> void:
	var open: bool = button.get_meta("offered")
	button.modulate.a = 1.0 if open else 0.0
	button.visible = open or not stacked
