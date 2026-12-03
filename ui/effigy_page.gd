extends VBoxContainer
# The Effigies and Colossi screen: two menus, one for each. Read-only for now (nothing is bought
# here yet); it shows each figure in its three tiers, what it gives and what it costs.
const Gates = preload("res://content/region_gates.gd")
const EffigyArt = preload("res://art/effigy_art.gd")
const Design = preload("res://ui/design.gd")
const Palette = preload("res://art/palette.gd")

## A square that draws one figure: an Effigy of a tier, or a region's Colossus (tier < 0).
class Figure extends Control:
	var key: String
	var region: int
	var tier: int
	var dim: bool

	func _init(k: String, r: int, t: int, size_px: float, greyed: bool = false) -> void:
		key = k
		region = r
		tier = t
		dim = greyed
		# Narrow enough to shrink with the column, so a grid never locks itself wider than the screen.
		custom_minimum_size = Vector2(24.0, size_px)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		var radius := minf(size.x, size.y) / 2.0 * 0.92
		if tier < 0:
			EffigyArt.draw_colossus(self, region, c, radius)
		else:
			EffigyArt.draw(self, key, region, tier, c, radius)
		if dim:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.07, 0.09, 0.62))

var deepest_region: int = 0
var menu: String = "effigies"
var tabs: Dictionary = {}
var body: VBoxContainer
var dirty: bool = true
var built: bool = false

func _init() -> void:
	add_theme_constant_override("separation", Design.SPACE)
	Design.line(self, "Effigies and Colossi", "title")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", Design.SPACE)
	add_child(row)
	for entry in [["effigies", "Effigies"], ["colossi", "Colossi"]]:
		var id: String = entry[0]
		tabs[id] = Design.button(row, entry[1], func(): _select(id))
		tabs[id].toggle_mode = true
	body = Design.stack(self)
	visibility_changed.connect(_refresh)
	_select("effigies")

func show_state(s) -> void:
	var region := clampi(Gates.region_index_of_floor(s.mining.deepest()), 0, Gates.MARKS.size() - 1)
	if region != deepest_region or not built:
		deepest_region = region
		dirty = true
	_refresh()

func _select(id: String) -> void:
	menu = id
	for k in tabs:
		tabs[k].set_pressed_no_signal(k == id)
	dirty = true
	_refresh()

## The page is large, so it is only built while it is shown, and again only when something changed.
func _refresh() -> void:
	if dirty and is_visible_in_tree():
		_rebuild()

func _rebuild() -> void:
	dirty = false
	built = true
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	if menu == "effigies":
		_effigies()
	else:
		_colossi()

## The name of an Effigy: a later world's own, or the Hollow's kind.
static func name_of(key: String) -> String:
	for w in Gates.WORLD_EFFIGIES:
		if w.key == key:
			return w.name
	return "XP" if key == "xp" else key.capitalize()

static func text_of(key: String) -> String:
	for w in Gates.WORLD_EFFIGIES:
		if w.key == key:
			return w.text
	for k in Gates.EFFIGY_KINDS:
		if k.key == key:
			return k.text
	return ""

## The Effigy keys of a region, in the order they are bought.
static func keys_of(region: int) -> Array[String]:
	var out: Array[String] = []
	if region == 0:
		for k in Gates.EFFIGY_KINDS:
			out.append(k.key)
	for w in Gates.WORLD_EFFIGIES:
		if w.region == region:
			out.append(w.key)
	return out

func _region_header(region: int, note: String) -> void:
	var head := Design.line(body, "%s  (floors %d-%d)" % [_region_name(region), Gates.REGIONS[region].first, Gates.REGIONS[region].last], "section")
	if note != "":
		Design.line(body, note, "detail")
	head.add_theme_color_override("font_color", Palette.AMBER if note == "" else Palette.TEXT_DIM)

static func _region_name(region: int) -> String:
	return Gates.REGIONS[region].name

func _effigies() -> void:
	Design.line(body, "Each world holds its own Effigies. Cast, tempered, then hallowed: every tier needs the whole world's set in the one before. Hallowed ones glow.", "detail")
	for region in range(Gates.MARKS.size()):
		var open := Gates.effigies_open(region, deepest_region)
		_region_header(region, "" if open else "Reach %s to open its Effigies." % _region_name(region))
		var grid := Design.grid(body, 300.0, 3)
		var keys := keys_of(region)
		for nth in range(keys.size()):
			grid.add_child(_effigy_card(keys[nth], region, nth, open))

func _effigy_card(key: String, region: int, nth: int, open: bool) -> Control:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := Design.stack(card)
	var art := HBoxContainer.new()
	art.alignment = BoxContainer.ALIGNMENT_CENTER
	for tier in range(Gates.EFFIGY_TIERS.size()):
		art.add_child(Figure.new(key, region, tier, 88.0, not open))
	column.add_child(art)
	Design.line(column, name_of(key), "section")
	Design.line(column, "Hallowed: " + text_of(key) % Gates.effigy_percent(region, 2), "detail")
	var steps: Array[String] = []
	for tier in range(Gates.EFFIGY_TIERS.size()):
		steps.append("%s +%d%%  (%s ore)" % [Gates.EFFIGY_TIERS[tier].key.capitalize(), Gates.effigy_percent(region, tier), Gates.short_number(Gates.effigy_cost(region, tier, nth))])
	Design.line(column, "\n".join(steps), "detail")
	return card

func _colossi() -> void:
	Design.line(body, "One Colossus for each world, built once. It opens when the world is entered and gates nothing; it costs as much as the world's whole Effigy set.", "detail")
	var grid := Design.grid(body, 320.0, 3)
	for region in range(Gates.MARKS.size()):
		grid.add_child(_colossus_card(region, Gates.effigies_open(region, deepest_region)))

func _colossus_card(region: int, open: bool) -> Control:
	var mark: Dictionary = Gates.MARKS[region]
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := Design.stack(card)
	var art := HBoxContainer.new()
	art.alignment = BoxContainer.ALIGNMENT_CENTER
	art.add_child(Figure.new("", region, -1, 150.0, not open))
	column.add_child(art)
	Design.line(column, mark.colossus, "section")
	Design.line(column, _region_name(region), "detail")
	Design.line(column, mark.colossus_text % mark.colossus_percent, "body")
	Design.line(column, "Cost: %s ore" % Gates.short_number(Gates.colossus_cost(region)) if open else "Reach %s to open it." % _region_name(region), "detail")
	return card
