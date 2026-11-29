extends Control
# Preview every registered piece of art. Run: godot --path . res://art/gallery.tscn
const Shapes = preload("res://art/shapes.gd")
const Icon = preload("res://art/icon.gd")
const Palette = preload("res://art/palette.gd")

func _ready() -> void:
	var grid := GridContainer.new()
	grid.columns = 4
	add_child(grid)
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for id in Shapes.IDS:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_child(Icon.new(id, 130))
		var label := Label.new()
		label.text = id
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(label)
		grid.add_child(cell)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.VOID)
