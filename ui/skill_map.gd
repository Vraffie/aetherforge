extends Control
# The tree itself: one root at the bottom and a column per branch growing upward.
# Each node is a transparent button, so touch and keyboard selection both work.
signal picked(id: String)
const SkillTree = preload("res://domains/skills/skill_tree.gd")
const Shapes = preload("res://art/shapes.gd")
const Palette = preload("res://art/palette.gd")
const HEADER: float = 28.0
const ROWS: int = 4
var nodes: Dictionary = {}
var states: Dictionary = {}
var selected: String = ""

func _init() -> void:
	custom_minimum_size = Vector2(0, 360)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	for id in SkillTree.SKILLS:
		var button := Button.new()
		button.tooltip_text = SkillTree.SKILLS[id].title
		for style in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			button.add_theme_stylebox_override(style, StyleBoxEmpty.new())
		button.pressed.connect(func(): picked.emit(id))
		add_child(button)
		nodes[id] = button
	resized.connect(_place)

func _row_height() -> float:
	return (size.y - HEADER) / ROWS

func _column(branch: String) -> float:
	return size.x * (0.5 if branch == "" else (SkillTree.BRANCHES.find(branch) + 0.5) / SkillTree.BRANCHES.size())

# Where a node's shape is drawn.
func centre(id: String) -> Vector2:
	var skill: Dictionary = SkillTree.SKILLS[id]
	return Vector2(_column(skill.branch), HEADER + _row_height() * (ROWS - 1 - skill.tier) + _row_height() * 0.4)

func _radius() -> float:
	return clampf(_row_height() * 0.27, 14.0, 28.0)

func _place() -> void:
	var area := Vector2(minf(size.x * 0.96 / SkillTree.BRANCHES.size(), 180.0), maxf(48.0, _row_height() - 4))
	for id in nodes:
		nodes[id].size = area
		nodes[id].position = centre(id) - Vector2(area.x / 2, _row_height() * 0.4 - 2)
	queue_redraw()

func show_state(new_states: Dictionary, new_selected: String) -> void:
	if new_states != states or new_selected != selected:
		states = new_states.duplicate()
		selected = new_selected
		queue_redraw()

func _draw() -> void:
	if states.is_empty():
		return
	var font := get_theme_default_font()
	for branch in SkillTree.BRANCHES:
		draw_string(font, Vector2(_column(branch) - 90, 18), branch, HORIZONTAL_ALIGNMENT_CENTER, 180, 14, Palette.TEXT_DIM)
	for id in SkillTree.SKILLS:
		var needs: String = SkillTree.SKILLS[id].needs
		if needs != "":
			var owned: bool = states[id] == "owned"
			draw_line(centre(needs), centre(id), Palette.TEAL if owned else Palette.EDGE, 4.0 if owned else 2.0, true)
	var radius := _radius()
	for id in SkillTree.SKILLS:
		var at := centre(id)
		var skill: Dictionary = SkillTree.SKILLS[id]
		draw_circle(at, radius * 0.86, Palette.VOID)
		Shapes.draw(self, "skill." + states[id], at, radius)
		if id == selected:
			var outline := Shapes.ring(6, radius + 6, PI / 6, at)
			outline.append(outline[0])
			draw_polyline(outline, Palette.TEXT, 2.0, true)
		if states[id] in ["ready", "short"]:
			draw_string(font, at + Vector2(-radius, 6), str(skill.cost), HORIZONTAL_ALIGNMENT_CENTER, radius * 2, 16, Palette.TEXT if states[id] == "ready" else Palette.TEXT_DIM)
		var below := at + Vector2(-90, radius + 20)
		draw_string_outline(font, below, skill.title, HORIZONTAL_ALIGNMENT_CENTER, 180, 13, 6, Palette.VOID)
		draw_string(font, below, skill.title, HORIZONTAL_ALIGNMENT_CENTER, 180, 13, Palette.TEXT_DIM if states[id] == "locked" else Palette.TEXT)
