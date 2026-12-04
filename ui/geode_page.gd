extends VBoxContainer
# Geodes: how many wait, the button that opens one, and every chance behind them.
# The odds are always on show. Reads the session and changes nothing.
signal open_requested
signal open_all_requested
const GeodeContent = preload("res://content/geodes.gd")
const Chance = preload("res://core/chance.gd")
const Materials = preload("res://content/materials.gd")
const Palette = preload("res://art/palette.gd")
const Icon = preload("res://art/icon.gd")
const ContentCard = preload("res://ui/content_card.gd")
const DropBalance = preload("res://content/balance/drops.gd")
const COLORS: Array[Color] = [Palette.TEXT, Palette.TEAL, Palette.AMBER]
var waiting_label: Label
var open_button: Button
var open_all_button: Button
var result_label: Label
var find_left: Label
var best_left: Label
var grade_rows: Array[Label] = []

func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 12)
	var art := Icon.new("chest.geode", 56.0)
	art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(art)
	waiting_label = _line(20, Palette.TEXT)
	open_button = Button.new()
	open_button.theme_type_variation = "PrimaryButton"
	open_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	open_button.custom_minimum_size.y = 48
	open_button.pressed.connect(func(): open_requested.emit())
	add_child(open_button)
	open_all_button = Button.new()
	open_all_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	open_all_button.custom_minimum_size.y = 48
	open_all_button.pressed.connect(func(): open_all_requested.emit())
	add_child(open_all_button)
	result_label = _line(14, Palette.AMBER)
	var finding := ContentCard.add(self, "Finding one", Palette.TEAL)
	_line_in(finding, 14, Palette.TEXT, "Each broken rock has a %d%% chance. The %dth rock without a geode always holds one. On average that is one geode in %d rocks." % [DropBalance.geode_find_percent, DropBalance.geode_find_limit, roundi(Chance.average_wait(DropBalance.geode_find_percent, DropBalance.geode_find_limit))])
	find_left = _line_in(finding, 14, Palette.TEXT_DIM)
	var inside := ContentCard.add(self, "What is inside", Palette.AMBER)
	for grade in range(DropBalance.geode_grades.size()):
		grade_rows.append(_line_in(inside, 14, COLORS[grade]))
	var best: Dictionary = DropBalance.geode_grades[-1]
	_line_in(inside, 14, Palette.TEXT, "A geode holds one of the three rewards, each equally likely. The %dth geode without a %s one is always %s." % [DropBalance.geode_best_limit, best.title, best.title])
	best_left = _line_in(inside, 14, Palette.TEXT_DIM)
	_line(12, Palette.TEXT_DIM, "Rewards grow with your deepest floor, and are set when you open the geode. Geodes only come from mining and cannot be bought.")

func _line(font_size: int, color: Color, words: String = "") -> Label:
	return _line_in(self, font_size, color, words)

func _line_in(parent: Control, font_size: int, color: Color, words: String = "") -> Label:
	var label := Label.new()
	label.text = words
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

static func many(count: int, word: String) -> String:
	return "%d %s%s" % [count, word, "" if count == 1 else "s"]

# "3 Ferrite bars", "40 Cogs" or "120 XP".
static func reward_text(s, kind: String, amount: int) -> String:
	match kind:
		"bars": return "%d %s" % [amount, Materials.item_name(Materials.tier_of(s.mining.deepest()), amount)]
		"cogs": return many(amount, "Cog")
	return "%d XP" % amount

func announce(message: String) -> void:
	result_label.text = message

func show_state(s) -> void:
	var waiting: int = s.geodes.waiting()
	waiting_label.text = "%s waiting" % many(waiting, "geode")
	open_button.disabled = waiting == 0
	open_button.text = "Open a geode" if waiting > 0 else "Break rocks to find geodes"
	var openable: int = s.openable()
	open_all_button.visible = openable > 1
	open_all_button.text = "Open all chests and geodes (%d waiting)" % openable
	var left: int = s.geodes.rocks_to_certain()
	find_left.text = "A geode is certain within %s." % many(left, "more rock")
	var long_run: Array[float] = GeodeContent.long_run_percents()
	for grade in range(DropBalance.geode_grades.size()):
		var info: Dictionary = DropBalance.geode_grades[grade]
		var inside: Array[String] = []
		for kind in GeodeContent.KINDS:
			inside.append(reward_text(s, kind, s.geode_amount(grade, kind)))
		grade_rows[grade].text = "%s  ·  %d%% chance, about %.1f%% over time\n%s" % [info.title, info.percent, long_run[grade], "  or  ".join(inside)]
	best_left.text = "%s is certain within %s." % [DropBalance.geode_grades[-1].title, many(s.geodes.opens_to_best(), "more geode")]
