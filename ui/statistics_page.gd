extends VBoxContainer
# Totals for the whole game. Reads the session and changes nothing.
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
const Palette = preload("res://art/palette.gd")
const ROWS: Dictionary = {
	"Time": [["played", "Time played *"], ["away", "Time away counted *"]],
	"Excavation": [["floor", "Deepest floor ever"], ["level", "Highest player level"], ["rocks", "Rocks broken"], ["ore", "Ore mined *"], ["bars", "Bars and alloys made *"]],
	"Chests, geodes and skills": [["caches", "Salvage Caches opened"], ["coffers", "Sigil Coffers opened"], ["geodes", "Geodes found and opened"], ["skills", "Skills learned"]],
	"Automatons": [["automata", "Automatons"], ["cogs", "Cogs earned *"]],
	"Bastion": [["wave", "Best wave"], ["marks", "Marks earned in runs *"]],
	"Reforge": [["reforges", "Reforges"], ["heirlooms", "Heirlooms unlocked"], ["temper", "Temper spent"]],
}
var values: Dictionary = {}

func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 0)
	for section in ROWS:
		_line(self, section, 16, Palette.TEAL)
		for entry in ROWS[section]:
			var row := HBoxContainer.new()
			add_child(row)
			_line(row, entry[1], 14, Palette.TEXT_DIM).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			values[entry[0]] = _line(row, "", 14, Palette.TEXT)
	var footnote := _line(self, "* Counted from when the game began recording it. Earlier play is not included.", 12, Palette.TEXT_DIM)
	footnote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _line(parent: Control, words: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = words
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

# Whole minutes once past an hour, seconds below that.
static func span(seconds: int) -> String:
	if seconds >= 3600:
		return "%d h %d min" % [seconds / 3600, seconds / 60 % 60]
	return "%d min %d s" % [seconds / 60, seconds % 60]

func show_state(s) -> void:
	var tier := 0
	var wave := 0
	for i in range(s.bastion.best.size()):
		if s.bastion.best[i] > 0:
			tier = i + 1
			wave = s.bastion.best[i]
	var shown := {
		# The clock runs at twenty ticks a second. Time away is credited at ten.
		"played": span((s.sim_ticks - s.offline_ticks) / 20), "away": span(s.offline_ticks / 10),
		"floor": str(s.best_floor()), "level": str(s.best_level()), "rocks": str(s.chests.rocks_broken), "ore": str(s.stats.ore), "bars": str(s.stats.bars),
		"caches": str(s.chests.caches_opened), "coffers": str(s.chests.coffers_opened), "geodes": "%d, %d opened" % [s.geodes.found, s.geodes.opened], "skills": str(s.skills.size()),
		"automata": str(s.automata.count), "cogs": str(s.stats.cogs),
		"wave": "None yet" if tier == 0 else "Tier %d, wave %d" % [tier, wave], "marks": str(s.stats.marks),
		"reforges": str(s.reforges), "heirlooms": str(s.heirlooms.size() + s.great_heirlooms.size()), "temper": str(Heirlooms.spent(s.heirlooms) + Heirlooms.great_spent(s.great_heirlooms)),
	}
	for id in shown:
		values[id].text = shown[id]
