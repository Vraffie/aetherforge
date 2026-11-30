extends GridContainer
# Layout primitive shared by pages. Children retain their identity on resize.
@export var column_width: float = 260.0
@export var maximum_columns: int = 3

func _init(minimum_column: float = 260.0, maximum: int = 3) -> void:
	column_width = minimum_column
	maximum_columns = maximum
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("h_separation", 12)
	add_theme_constant_override("v_separation", 12)
	resized.connect(_arrange)
	sort_children.connect(_arrange)

func _arrange() -> void:
	var visible_count := 0
	for child in get_children():
		if child is Control and child.visible:
			visible_count += 1
	columns = clampi(int((size.x + 12.0) / (column_width + 12.0)), 1, mini(maximum_columns, maxi(1, visible_count)))
