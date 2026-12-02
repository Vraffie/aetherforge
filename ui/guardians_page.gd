extends VBoxContainer
# The guardian ladder: the next guardian with what beating it takes, pays and
# opens, then the ones further down and the ones beaten. Reads the session and
# changes nothing.
const Guardians = preload("res://domains/mining/guardians.gd")
const Ladder = preload("res://domains/mining/ladder.gd")
const Materials = preload("res://content/materials.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const Design = preload("res://ui/design.gd")
const Palette = preload("res://art/palette.gd")
const GuardianBalance = preload("res://content/balance/guardians.gd")
signal open_requested
var open_button: Button
var summary_label: Label
var next_panel: PanelContainer
var next_title: Label
var next_opens: Label
var next_second: Label
var next_needs: Label
var next_pays: Label
var ahead_heading: Label
var beaten_heading: Label
var ahead: Array[Label] = [] # One per guardian, shown while it is beyond the next.
var behind: Array[Label] = [] # One per guardian, shown once it is beaten.

func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", Design.SPACE)
	summary_label = Design.line(self, "", "detail")
	next_panel = PanelContainer.new()
	add_child(next_panel)
	var card := Design.stack(next_panel)
	card.add_theme_constant_override("separation", 4)
	next_title = Design.line(card, "", "section")
	next_title.add_theme_color_override("font_color", Palette.AMBER)
	next_opens = Design.line(card)
	next_second = Design.line(card, Ladder.SECOND_REWARD, "detail")
	next_needs = Design.line(card, "", "detail")
	next_pays = Design.line(card, "", "detail")
	open_button = Design.button(self, "Open guardian screen", func(): open_requested.emit(), "PrimaryButton")
	ahead_heading = Design.line(self, "Further down", "section")
	_rows(ahead)
	beaten_heading = Design.line(self, "Beaten", "section")
	_rows(behind)

func _rows(rows: Array[Label]) -> void:
	for i in range(Guardians.COUNT):
		rows.append(Design.line(self, "", "detail"))

func show_state(s) -> void:
	var guardians = s.guardians
	var beaten: int = guardians.beaten()
	summary_label.text = "A beaten guardian stays beaten through a Reforge."
	next_panel.visible = not guardians.all_beaten()
	if next_panel.visible:
		var floor_number := Guardians.floor_of(beaten)
		var reward: Dictionary = Guardians.reward(beaten)
		next_title.text = "Next: %s · floor %d" % [Ladder.title(beaten), floor_number]
		next_opens.text = "Opens: %s\nRaises the level limit from %d to %d." % [Ladder.RUNGS[beaten].gives, PlayerLevel.limit(beaten), PlayerLevel.limit(beaten + 1)]
		var depth := "Dig to floor %d (deepest now %d)." % [floor_number, s.mining.deepest()]
		if guardians.reached(s):
			depth = "Reached. Open its screen to challenge it."
		var hit := "Your hit does %s damage." % Design.full(s.strike_damage())
		if guardians.armour() > 0:
			hit = "Armour takes %s from every hit, and yours does %s." % [Design.full(guardians.armour()), Design.full(s.strike_damage())]
		hit += " A swing in the fight does %s." % Design.full(guardians.blow(s))
		next_needs.text = "%s\n%s\nHealth %s of %s. A fight lasts %d seconds and damage stays between fights." % [depth, hit, Design.full(guardians.remaining()), Design.full(Guardians.health(beaten)), GuardianBalance.fight_ticks / 20]
		next_pays.text = "First defeat also pays %d %s and %d Cogs." % [reward.bars, Materials.item_name(reward.item, reward.bars), s.guardian_cogs(beaten)]
	ahead_heading.visible = beaten < Guardians.COUNT - 1
	beaten_heading.visible = beaten > 0
	for i in range(Guardians.COUNT):
		var name_line := "%s · floor %d" % [Ladder.title(i), Guardians.floor_of(i)]
		ahead[i].visible = i > beaten
		ahead[i].text = "%s\nOpens: %s\nLevel limit %d\n%s" % [name_line, Ladder.RUNGS[i].gives, PlayerLevel.limit(i + 1), Ladder.SECOND_REWARD]
		behind[i].visible = i < beaten
		behind[i].text = "%s\nOpened: %s" % [name_line, Ladder.RUNGS[i].gives]
