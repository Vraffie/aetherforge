extends VBoxContainer
# Totals for the whole game, the current Reforge cycle and World 1 completion.
# Reads the session and changes nothing.
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Completion = preload("res://domains/completion.gd")
const Grid = preload("res://domains/mining/grid.gd")
const Gates = preload("res://content/region_gates.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const Research = preload("res://domains/research/research.gd")
const SkillTree = preload("res://domains/skills/skill_tree.gd")
const Swarm = preload("res://domains/automata/swarm.gd")
const Goals = preload("res://content/goals.gd")
const Palette = preload("res://art/palette.gd")
const Design = preload("res://ui/design.gd")
const ContentCard = preload("res://ui/content_card.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")
const TICKS_PER_SECOND: int = 20 # The clock, also for the time away credited.
const ROWS: Dictionary = {
	"This Reforge cycle": [["cycle_time", "Time played"], ["cycle_floor", "Floor now"], ["cycle_deepest", "Deepest floor"], ["cycle_level", "Player level"], ["cycle_rocks", "Rocks broken"], ["cycle_ore", "Ore mined"], ["cycle_bars", "Bars and alloys made"], ["cycle_temper", "Temper a Reforge pays now"]],
	"Time": [["played", "Time played *"], ["away", "Time away counted *"]],
	"Excavation": [["floor", "Deepest floor ever"], ["level", "Highest player level"], ["guardians", "Guardians beaten"], ["rocks", "Rocks broken"], ["ore", "Ore mined *"], ["bars", "Bars and alloys made *"], ["veins", "Veins found"], ["kegs", "Blast kegs thrown"]],
	"Chests, geodes, skills and research": [["caches", "Salvage Caches opened"], ["coffers", "Sigil Coffers opened"], ["geodes", "Geodes found and opened"], ["skills", "Skills learned"], ["research", "Research finished"]],
	"Automatons": [["automata", "Automatons"], ["cogs", "Cogs earned *"]],
	"Bastion": [["wave", "Best wave"], ["tiers", "Tiers open"], ["waves", "Waves cleared"], ["runs", "Runs started"], ["marks", "Marks earned in runs *"]],
	"Goals": [["feats", "Achievements claimed"], ["trials", "Trials passed"], ["mastery", "Mastery steps"], ["tasks", "Tasks claimed"], ["contracts", "Contracts filled"], ["finds", "Collectibles found"]],
	"Reforge": [["reforges", "Reforges"], ["heirlooms", "Heirlooms unlocked"], ["temper_earned", "Temper earned *"], ["temper_best", "Most Temper from one Reforge *"], ["fastest", "Fastest cycle *"], ["temper", "Temper spent"]],
}
var values: Dictionary = {}
var total_label: Label
var total_bar: ProgressBar
var explanation: Label
var points_label: Label # Unlock points against the long-term target.
var areas_button: Button
var areas_box: VBoxContainer
var area_rows: Dictionary = {} # Area id to its value label.
var cycle_note: Label
var _area_count: int = -1

func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	var whole := ContentCard.add(self, "World 1 completion", Palette.AMBER)
	total_label = Design.line(whole, "", "title")
	total_label.theme_type_variation = &"" # A figure, not a heading: no rule under it.
	total_bar = ProgressBar.new()
	total_bar.show_percentage = false
	total_bar.custom_minimum_size.y = 14
	total_bar.max_value = 1000
	whole.add_child(total_bar)
	explanation = Design.line(whole, "", "detail")
	points_label = Design.line(whole, "", "detail")
	areas_button = Design.button(whole, "", _toggle_areas, "QuietButton")
	areas_box = VBoxContainer.new()
	areas_box.add_theme_constant_override("separation", 0)
	areas_box.visible = false
	whole.add_child(areas_box)
	for section in ROWS:
		var card := ContentCard.add(self, section, Palette.AMBER if section == "This Reforge cycle" else Palette.TEAL)
		if section == "This Reforge cycle":
			cycle_note = Design.line(card, "This cycle is counted from when this save was first loaded with cycle records. The next Reforge starts a full one.", "detail")
			cycle_note.visible = false
		for entry in ROWS[section]:
			values[entry[0]] = _row(card, entry[1])
	Design.line(self, "* Counted from when the game began recording it. Earlier play is not included.", "detail")

# A name on the left and its value on the right, both wrapping when narrow.
func _row(parent: Control, words: String) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var name_label := _line(row, words, Palette.TEXT_DIM)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_stretch_ratio = 1.4
	var value := _line(row, "", Palette.TEXT)
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return value

func _line(parent: Control, words: String, color: Color) -> Label:
	var label := Label.new()
	label.text = words
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", Design.DETAIL)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _toggle_areas() -> void:
	areas_box.visible = not areas_box.visible
	_button_text()

func _button_text() -> void:
	areas_button.text = ("Hide what is counted" if areas_box.visible else "Show what is counted (%d areas)" % _area_count)

# Whole minutes once past an hour, seconds below that.
static func span(seconds: int) -> String:
	if seconds >= 3600:
		return "%d h %d min" % [seconds / 3600, seconds / 60 % 60]
	return "%d min %d s" % [seconds / 60, seconds % 60]

static func of(done: int, total: int) -> String:
	return "%d of %d · %s" % [mini(done, total), total, Completion.text(Completion.tenths_of(done, total))]

func _show_completion(s) -> void:
	var areas := Completion.areas(s)
	var whole := Completion.tenths(areas)
	total_label.text = Completion.text(whole)
	total_bar.value = whole
	explanation.text = Completion.explanation(areas.size())
	if not is_inside_tree() or is_visible_in_tree():
		points_label.text = Completion.points_text(s.unlock_points())
	if areas.size() != _area_count:
		_area_count = areas.size()
		for child in areas_box.get_children():
			child.free()
		area_rows.clear()
		for area in areas:
			area_rows[area.id] = _row(areas_box, area.title)
		_button_text()
	for area in areas:
		area_rows[area.id].text = Completion.area_text(area)

func _cycle(s) -> Dictionary:
	var statistics: Dictionary = s.statistics_view()
	var spent: Dictionary = statistics.this_cycle
	var offer: Dictionary = Reforge.preview(s)
	var temper := str(offer.temper_gain)
	if not offer.available:
		temper = "None before level %d" % PrestigeBalance.gate_level if Reforge.base_gain(s.player_level()) == 0 else "Not available yet"
	cycle_note.visible = not statistics.cycle_known
	return {
		"cycle_time": span(statistics.cycle_played / TICKS_PER_SECOND), "cycle_floor": str(s.mining.floor_number()),
		"cycle_deepest": of(s.mining.deepest(), Gates.LAST_FLOOR), "cycle_level": str(s.player_level()),
		"cycle_rocks": Design.full(spent.rocks), "cycle_ore": Design.full(spent.ore), "cycle_bars": Design.full(spent.bars), "cycle_temper": temper,
	}

func show_state(s) -> void:
	_show_completion(s)
	var tier := 0
	var wave := 0
	for i in range(s.bastion.best().size()):
		if s.bastion.best()[i] > 0:
			tier = i + 1
			wave = s.bastion.best()[i]
	var goals = s.ventures.goals
	var finds := 0
	var items := 0
	for line in goals.checklist(s):
		if line[0] == "Collectibles found":
			finds = line[1]
			items = line[2]
	var mastered := 0
	var steps := 0
	for track in Goals.MASTERY:
		mastered += goals.state_view().steps.get(track.id, 0)
		steps += track.steps.size()
	var statistics: Dictionary = s.statistics_view()
	var shown := _cycle(s)
	shown.merge({
		# The clock runs at twenty ticks a second; time away is credited in the same ticks.
		"played": span((s.clock.total() - s.clock.away()) / TICKS_PER_SECOND), "away": span(s.clock.away() / TICKS_PER_SECOND),
		"floor": of(s.best_floor(), Gates.LAST_FLOOR), "level": str(s.best_level()), "guardians": of(s.guardians.beaten(), Guardians.TOTAL),
		"rocks": Design.full(s.chests.count("rocks")), "ore": Design.full(statistics.ore), "bars": Design.full(statistics.bars), "veins": str(s.veins.count("found")), "kegs": str(s.kegs.count("thrown")),
		"caches": str(s.chests.count("caches")), "coffers": str(s.chests.count("coffers")), "geodes": "%d, %d opened" % [s.geodes.count("found"), s.geodes.count("opened")],
		"skills": of(s.skills.size(), SkillTree.SKILLS.size()), "research": of(s.research.state_view().done.size(), Research.PROJECTS.size()),
		"automata": of(s.automata.count(), Swarm.MAX_COUNT), "cogs": Design.full(statistics.cogs),
		"wave": "None yet" if tier == 0 else "Tier %d, wave %d" % [tier, wave], "tiers": of(s.bastion.unlocked_tier(), s.bastion.MAX_TIER),
		"waves": str(s.bastion.cleared_waves()), "runs": str(s.bastion.run_serial()), "marks": Design.full(statistics.marks),
		"feats": of(goals.state_view().feats.size(), Goals.ACHIEVEMENTS.size()), "trials": of(goals.state_view().passed.size(), Goals.TRIALS.size()), "mastery": of(mastered, steps),
		"tasks": str(goals.measure(s, "tasks")), "contracts": str(goals.state_view().contracts), "finds": of(finds, items),
		"reforges": str(s.prestige.reforges()), "heirlooms": str(s.prestige.heirlooms().size() + s.prestige.great_heirlooms().size() + s.prestige.tier_heirlooms().size()),
		"temper_earned": Design.full(statistics.temper), "temper_best": "None yet" if statistics.best_temper == 0 else str(statistics.best_temper),
		"fastest": "None yet" if statistics.fastest == 0 else span(statistics.fastest / TICKS_PER_SECOND),
		"temper": str(Heirlooms.spent(s.prestige.heirlooms()) + Heirlooms.great_spent(s.prestige.great_heirlooms()) + Heirlooms.tier_spent(s.prestige.tier_heirlooms()) + s.bench.spent()),
	})
	for id in shown:
		values[id].text = shown[id]
