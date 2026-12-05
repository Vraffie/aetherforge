extends VBoxContainer
# The Effigies and Colossi screen: two menus, one for each. Read-only for now (nothing is bought
# here yet). Each region has one grid of its Effigies, three across, or one to a line on a narrow
# page; an Effigy that is cast, tempered or hallowed changes its own figure and lines. Pressing a
# card shows its costs.
const Gates = preload("res://content/region_gates.gd")
const EffigyArt = preload("res://art/effigy_art.gd")
const Effigies = preload("res://content/region_effigies.gd")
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

## Below this width three cards across leave no room for words, so each card lies down: figure on
## the left, words on the right.
const NARROW: float = 480.0

var narrow: bool = false
var across: int = 3
var deepest_region: int = 0
var menu: String = "effigies"
var tabs: Dictionary = {}
var body: VBoxContainer
var dirty: bool = true
var built: bool = false
## Effigy key to its tier (0 cast, 1 tempered, 2 hallowed). Nothing is bought yet, so every one
## shows as cast; buying only has to set a key here for that figure to change.
var tiers: Dictionary = {}
var chosen: String = ""
var costs: Dictionary = {}

func _init() -> void:
	add_theme_constant_override("separation", Design.SPACE)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", Design.SPACE)
	add_child(row)
	for entry in [["effigies", "Effigies"], ["colossi", "Colossi"]]:
		var id: String = entry[0]
		tabs[id] = Design.button(row, entry[1], func(): _select(id))
		tabs[id].toggle_mode = true
	body = Design.stack(self)
	visibility_changed.connect(_refresh)
	resized.connect(_arrange)
	_select("effigies")

func _arrange() -> void:
	var now := size.x > 0.0 and size.x < NARROW
	if now != narrow:
		narrow = now
		dirty = true
		_refresh()

func show_state(s) -> void:
	# A region's Effigies open with it: the Hollow's with the page, a later one's with its Seal.
	var region := clampi(maxi(Gates.region_index_of_floor(s.mining.deepest()), s.regions.open_count()), 0, Gates.MARKS.size() - 1)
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

func tier_of(key: String) -> int:
	return tiers.get(key, 0)

func set_tier(key: String, tier: int) -> void:
	tiers[key] = clampi(tier, 0, Gates.EFFIGY_TIERS.size() - 1)
	dirty = true
	_refresh()

func _region_header(region: int, note: String) -> void:
	var head := Design.line(body, "%s  (floors %d-%d)" % [_region_name(region), Gates.REGIONS[region].first, Gates.REGIONS[region].last], "section")
	if note != "":
		Design.line(body, note, "detail")
	head.add_theme_color_override("font_color", Palette.AMBER if note == "" else Palette.TEXT_DIM)

static func _region_name(region: int) -> String:
	return Gates.REGIONS[region].name

func _effigies() -> void:
	costs = {}
	across = 1 if narrow else 3
	Design.line(body, "Each world holds its own Effigies. Cast, tempered, then hallowed: every tier needs the whole world's set in the one before. Press one to see its costs.", "detail")
	for region in range(Gates.MARKS.size()):
		var open := Gates.effigies_open(region, deepest_region)
		_region_header(region, "" if open else "Reach %s to open its Effigies." % _region_name(region))
		# One grid to a row, so the costs of a pressed card open right under it.
		var list := Effigies.effigies(region)
		var grid: GridContainer
		for nth in range(list.size()):
			if nth % across == 0:
				grid = GridContainer.new()
				grid.columns = across
				grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				grid.add_theme_constant_override("h_separation", 6)
				body.add_child(grid)
				var detail := Design.line(body, "", "detail")
				detail.visible = false
				costs[Vector2i(region, nth / across)] = detail
			grid.add_child(_effigy_card(list[nth], region, nth, open))
		for nth in range(list.size()):
			if list[nth].key == chosen:
				_show_costs(list[nth], region, nth)

func _effigy_card(effigy: Dictionary, region: int, nth: int, open: bool) -> Control:
	var tier := tier_of(effigy.key)
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var split := BoxContainer.new()
	split.vertical = not narrow
	split.add_theme_constant_override("separation", Design.SPACE if narrow else 2)
	split.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(split)
	var figure := Figure.new(effigy.key, region, tier, 96.0, not open)
	if narrow:
		figure.custom_minimum_size = Vector2(96.0, 96.0)
		figure.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	split.add_child(figure)
	var column := Design.stack(split)
	column.add_theme_constant_override("separation", 2)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words: Array[String] = ["%s, %s" % [effigy.name, Gates.EFFIGY_TIERS[tier].key]]
	words.append_array(Effigies.effects(region, nth, tier))
	for i in range(words.size()):
		var label := Design.line(column, words[i], "detail")
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if narrow else HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 14 if i == 0 else 13)
		if i == 0:
			label.add_theme_color_override("font_color", Palette.TEXT)
	# A press is a release close to where it started, so dragging to scroll opens nothing.
	var start := [Vector2.INF]
	card.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				start[0] = event.global_position
			elif start[0].distance_to(event.global_position) < 12.0:
				press(effigy, region, nth))
	return card

## Opens the costs of an Effigy, or closes them if they are already open.
func press(effigy: Dictionary, region: int, nth: int) -> void:
	for label in costs.values():
		label.visible = false
	chosen = "" if chosen == effigy.key else effigy.key
	if chosen != "":
		_show_costs(effigy, region, nth)

func _show_costs(effigy: Dictionary, region: int, nth: int) -> void:
	var steps: Array[String] = []
	for tier in range(Gates.EFFIGY_TIERS.size()):
		steps.append("%s %s ore" % [Gates.EFFIGY_TIERS[tier].key.capitalize(), Gates.short_number(Gates.effigy_cost(region, tier, nth))])
	var detail: Label = costs[Vector2i(region, nth / across)]
	detail.text = "%s: %s" % [effigy.name, ", ".join(steps)]
	detail.visible = true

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
