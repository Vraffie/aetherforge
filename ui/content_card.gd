extends PanelContainer
# A forged card for one topic of a page: a header plate with the topic's name, a sunk
# slot for the facts and an accent edge down the left. Pages put their rows in `body`.
const Bevel = preload("res://art/bevel.gd")
const Palette = preload("res://art/palette.gd")
const Design = preload("res://ui/design.gd")
const EDGE_WIDTH: float = 4.0

var accent: Color
var body: VBoxContainer
var heading: Label

func _init(title: String = "", color: Color = Palette.TEAL) -> void:
	# A finger dragging on a card still scrolls the page behind it.
	mouse_filter = Control.MOUSE_FILTER_PASS
	accent = color
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var slot := Bevel.new(Palette.SLATE.lerp(color, 0.1), 2.0)
	slot.sunk = true
	slot.radius = 4
	slot.set_content_margin_all(10)
	slot.content_margin_left = 10 + EDGE_WIDTH
	add_theme_stylebox_override("panel", slot)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	if title != "":
		heading = Design.line(column, title, "section")
		heading.add_theme_color_override("font_color", color.lerp(Palette.TEXT, 0.25))
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 4)
	column.add_child(body)

func _draw() -> void:
	draw_rect(Rect2(3, 4, EDGE_WIDTH, size.y - 8), accent)

# A card appended to a page.
static func add(parent: Node, title: String, color: Color = Palette.TEAL) -> VBoxContainer:
	var card := new(title, color)
	parent.add_child(card)
	return card.body
