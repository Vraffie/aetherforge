extends VBoxContainer
signal make_requested(alloy: int, limit: int)
signal refine_requested
const Materials = preload("res://content/materials.gd")
const Palette = preload("res://art/palette.gd")
const Icon = preload("res://art/icon.gd")
const Design = preload("res://ui/design.gd")
const ALL: int = 9223372036854775807
var ore_labels: Array[Label] = []
var bar_labels: Array[Label] = []
var material_rows: Array[Control] = []
var alloy_rows: Array[Dictionary] = []
var next_material: Label
var alloy_hint: Label
var archive_button: Button
var refine_button: Button
var furnace_status: Label
var archive: bool = false
var current

func _init() -> void:
	add_theme_constant_override("separation", Design.SPACE)
	Design.line(self, "Furnace", "section")
	furnace_status = Design.line(self, "", "detail")
	refine_button = Design.button(self, "", func(): refine_requested.emit(), "PrimaryButton")
	Design.line(self, "Stockpile", "section")
	var table := Design.grid(self, 260, 2)
	for tier in range(Materials.BARS):
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		table.add_child(panel)
		material_rows.append(panel)
		var body := Design.stack(panel)
		var named := HBoxContainer.new()
		body.add_child(named)
		var icon := Icon.new(Icon.Shapes.OreShapes.id_for(tier), 32)
		icon.tooltip_text = Materials.ORES[tier] + " ore"
		named.add_child(icon)
		Design.line(named, Materials.ORES[tier])
		var counts := HBoxContainer.new()
		body.add_child(counts)
		ore_labels.append(Design.line(counts, "", "detail"))
		bar_labels.append(Design.line(counts, "", "detail"))
	next_material = Design.line(self, "", "detail")
	archive_button = Design.button(self, "View material archive", func():
		archive = not archive
		if current != null:
			show_state(current), "QuietButton")
	Design.line(self, "Alloy bench", "section")
	alloy_hint = Design.line(self, "Discover the next material to begin making alloys.", "detail")
	for alloy in range(Materials.ALLOYS.size()):
		var row := Design.stack(self)
		var title := Design.line(row, "", "section")
		var text := Design.line(row, "", "detail")
		var actions := HBoxContainer.new()
		row.add_child(actions)
		var one := Design.button(actions, "Make 1", func(): make_requested.emit(alloy, 1))
		var all := Design.button(actions, "Make all", func(): make_requested.emit(alloy, ALL))
		alloy_rows.append({"row": row, "title": title, "text": text, "one": one, "all": all})

# What the furnace button says. The Excavation screen shows the same.
static func refine_text(refinery, ores: Array[int]) -> String:
	var room: int = refinery.room(ores)
	return "Refine all (+%s %s)" % [Design.full(room), "bar" if room == 1 else "bars"] if room > 0 else "Refine (%d ore per bar)" % refinery.cost()

static func status_text(refinery) -> String:
	var batch: int = refinery.batch_size()
	return "Forge idle" if refinery.remaining() == 0 else "Refining %d %s: %.1f s" % [batch, "bar" if batch == 1 else "bars", refinery.remaining() / 20.0]

func show_state(session) -> void:
	current = session
	refine_button.text = refine_text(session.refinery, session.mining.ores())
	refine_button.disabled = session.refinery.room(session.mining.ores()) == 0
	furnace_status.text = status_text(session.refinery)
	var deepest: int = session.best_floor()
	var next_tier: int = -1
	for tier in range(Materials.BARS):
		var discovered: bool = Materials.first_floor(tier) <= deepest or session.mining.ores()[tier] > 0 or session.refinery.stock()[tier] > 0
		material_rows[tier].visible = archive or discovered
		ore_labels[tier].text = "%s ore" % Design.full(session.mining.ores()[tier])
		bar_labels[tier].text = "%s %s" % [Design.full(session.refinery.stock()[tier]), "bar" if session.refinery.stock()[tier] == 1 else "bars"]
		if not discovered and next_tier < 0:
			next_tier = tier
	next_material.visible = next_tier >= 0 and not archive
	if next_tier >= 0:
		next_material.text = "Next material · %s at floor %d" % [Materials.ORES[next_tier], Materials.first_floor(next_tier)]
	archive_button.text = "Show discovered materials" if archive else "View material archive"
	var any := false
	for alloy in range(alloy_rows.size()):
		var info: Dictionary = Materials.ALLOYS[alloy]
		var needs: Array[String] = []
		var discovered := true
		for part in info.parts:
			needs.append("1 %s bar · %s held" % [Materials.ORES[part], Design.full(session.refinery.stock()[part])])
			discovered = discovered and (Materials.first_floor(part) <= deepest or session.refinery.stock()[part] > 0)
		var row: Dictionary = alloy_rows[alloy]
		row.row.visible = archive or discovered or session.refinery.stock()[Materials.BARS + alloy] > 0
		any = any or row.row.visible
		row.title.text = "%s · %s held" % [info.name, Design.full(session.refinery.stock()[Materials.BARS + alloy])]
		row.text.text = "\n".join(needs)
		var room: int = session.alloy_room(alloy)
		row.all.text = "Make all (%d)" % room
		row.one.disabled = room == 0
		row.all.disabled = room == 0
	alloy_hint.visible = not any
