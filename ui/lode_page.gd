extends VBoxContainer
# Lode: the amount held, what it buys, the blast kegs it improves and every chance
# behind it. The odds are always on show. Reads the session and changes nothing.
signal upgrade_requested(id: String)
const Design = preload("res://ui/design.gd")
const Chance = preload("res://core/chance.gd")
const GuardianPanel = preload("res://ui/guardian_panel.gd")
const AdaptiveRow = preload("res://ui/adaptive_row.gd")
const Palette = preload("res://art/palette.gd")
const ContentCard = preload("res://ui/content_card.gd")
const DropBalance = preload("res://content/balance/drops.gd")
var held_label: Label
var kegs_label: Label
var certain_label: Label
var chance_label: Label
var rows: Dictionary = {} # Upgrade id to {"words": Label, "button": Button}.

func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	held_label = _line(self, 20, Palette.AMBER)
	var upgrades := ContentCard.add(self, "Upgrades", Palette.AMBER)
	for id in DropBalance.lode_upgrades:
		var row := AdaptiveRow.new()
		row.add_theme_constant_override("separation", 8)
		upgrades.add_child(row)
		var words := _line(row, 14, Palette.TEXT)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var button := Button.new()
		button.custom_minimum_size = Vector2(120, 48)
		button.pressed.connect(func(): upgrade_requested.emit(id))
		row.add_child(button)
		rows[id] = {"words": words, "button": button}
	var kegs := ContentCard.add(self, "Blast kegs", Palette.EMBER)
	kegs_label = _line(kegs, 14, Palette.TEXT)
	var finding := ContentCard.add(self, "Finding Lode", Palette.TEAL)
	chance_label = _line(finding, 14, Palette.TEXT)
	var grades: Array[String] = []
	for grade in DropBalance.lode_grades:
		grades.append("%s %d%%, pays %d" % [grade.title, grade.percent, grade.yield])
	_line(finding, 14, Palette.TEXT, "  ·  ".join(grades))
	_line(finding, 14, Palette.TEXT, "The %dth rock without Lode always pays some. The %dth Lode rock without a pure one is pure." % [DropBalance.lode_find_limit, DropBalance.lode_best_limit])
	certain_label = _line(finding, 14, Palette.TEXT_DIM)
	_line(self, 12, Palette.TEXT_DIM, "Marked rocks show their grade with one, two or three crystals. Ore bonuses do not change what Lode pays. Lode only comes from mining and is kept through a Reforge.")

func _line(parent: Control, font_size: int, color: Color, words: String = "") -> Label:
	var label := Label.new()
	label.text = words
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func show_state(s) -> void:
	held_label.text = "%s Lode" % Design.full(s.lodes.count("held"))
	for id in rows:
		var info: Dictionary = DropBalance.lode_upgrades[id]
		var level: int = s.lodes.level(id)
		var full: bool = level >= info.max
		# The effect of the level that would be bought, or of the last one.
		var shown: int = (level if full else level + 1) * info.per
		rows[id].words.text = "%s  %d/%d\n%s%s" % [info.title, level, info.max, "" if full else "Next: ", info.effect % shown]
		rows[id].button.text = "Complete" if full else "%d Lode" % s.lodes.cost(id)
		rows[id].button.disabled = not s.lodes.can_buy(id)
	if s.kegs_open():
		var full_kegs: int = s.kegs.capacity(s.keg_effects())
		var refill := "full" if s.kegs.count("stored") >= full_kegs else "next in %s" % GuardianPanel.clock(s.kegs.refill_ticks(s.keg_effects()) - s.kegs.count("progress"))
		kegs_label.text = "%d of %d stored, %s. Each does %s damage to every rock. Guardians are unharmed." % [s.kegs.count("stored"), full_kegs, refill, Design.full(s.keg_damage())]
	else:
		kegs_label.text = "Reach floor %d to throw blast kegs." % DropBalance.keg_unlock_floor
	chance_label.text = "%d%% of rocks show Lode, about %.1f%% counting the limit." % [s.lode_percent(), 100.0 / Chance.average_wait(s.lode_percent(), DropBalance.lode_find_limit)] if s.lode_percent() > 0 else "Research Lode reading to find Lode."
	var left: int = DropBalance.lode_find_limit - s.lodes.count("dry")
	certain_label.text = "Lode is certain within %d more rock%s." % [left, "" if left == 1 else "s"]
