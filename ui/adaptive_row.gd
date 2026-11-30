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
