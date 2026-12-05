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
const Portrait = preload("res://art/guardian_portrait.gd")
const Gates = preload("res://content/region_gates.gd")
signal open_requested
var open_button: Button
var summary_label: Label
var next_panel: PanelContainer
var next_title: Label
var next_opens: Label
var next_needs: Label
var next_pays: Label
var ahead_heading: Label
var beaten_heading: Label
var ahead: Array[Label] = [] # One per guardian, shown while it is beyond the next.
var behind: Array[Label] = [] # One per guardian, shown once it is beaten.
var ahead_cards: Array[PanelContainer] = [] # The cards that hold the rows above.
var behind_cards: Array[PanelContainer] = []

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
	next_needs = Design.line(card, "", "detail")
	next_pays = Design.line(card, "", "detail")
	open_button = Design.button(self, "Open guardian screen", func(): open_requested.emit(), "PrimaryButton")
	ahead_heading = Design.line(self, "Further down", "section")
	_rows(ahead, ahead_cards)
	beaten_heading = Design.line(self, "Beaten", "section")
	_rows(behind, behind_cards)

# A card per guardian: its figure beside what it opens.
func _rows(rows: Array[Label], cards: Array[PanelContainer]) -> void:
	var list := Design.grid(self)
	for i in range(Guardians.TOTAL):
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_PASS # A drag on a card still scrolls the page.
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(card)
		var held := HBoxContainer.new()
		held.add_theme_constant_override("separation", Design.SPACE)
		card.add_child(held)
		var figure := Portrait.new(true)
		figure.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		figure.show_guardian(i)
		held.add_child(figure)
		var text := Design.line(held, "", "detail")
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rows.append(text)
		cards.append(card)

func show_state(s) -> void:
	var guardians = s.guardians
	var beaten: int = guardians.beaten()
	summary_label.text = "A beaten guardian stays beaten through a Reforge."
	next_panel.visible = not guardians.done()
	if next_panel.visible:
		var index: int = guardians.target()
		var rank: int = guardians.target_rank()
		var floor_number := Guardians.floor_of(index)
		var reward: Dictionary = Guardians.reward(index)
		next_title.text = "Next: %s · floor %d" % [Ladder.ranked_title(index, rank), floor_number]
		if rank <= 1:
			next_opens.text = "Opens: %s" % Ladder.gives(index)
			if PlayerLevel.limit(index + 1) > PlayerLevel.limit(index):
				next_opens.text += "\nRaises the level limit from %d to %d." % [PlayerLevel.limit(index), PlayerLevel.limit(index + 1)]
		else:
			next_opens.text = "Rank %d: %d of %d beaten.\nClearing it raises the level limit from %d to %d." % [rank, index, Guardians.COUNT, PlayerLevel.limit(Guardians.COUNT, rank - 1), PlayerLevel.limit(Guardians.COUNT, rank)]
		var depth := "Dig to floor %d (deepest now %d)." % [floor_number, s.mining.deepest()]
		if guardians.reached(s):
			depth = "Reached. Open its screen to challenge it."
		var hit := "Your hit does %s damage." % Design.full(s.strike_damage())
		if guardians.armour() > 0:
			hit = "Armour takes %s from every hit, and yours does %s." % [Design.full(guardians.armour()), Design.full(s.strike_damage())]
		hit += " A swing in the fight does %s." % Design.full(guardians.blow(s))
		next_needs.text = "%s\n%s\nHealth %s of %s. A fight lasts %d seconds and damage stays between fights." % [depth, hit, Design.full(guardians.remaining()), Design.full(guardians.target_health()), GuardianBalance.fight_ticks / 20]
		next_pays.text = ("First defeat also pays %d %s and %d Cogs." if rank <= 1 else "This win also pays %d %s and %d Cogs.") % [reward.bars, Materials.item_name(reward.item, reward.bars), s.guardian_cogs(index)]
	# Further down lists the guardians of the open regions only.
	var open_region: int = s.regions.open_count()
	var any_ahead := false
	beaten_heading.visible = beaten > 0
	for i in range(Guardians.TOTAL):
		var name_line := "%s · floor %d" % [Ladder.title(i), Guardians.floor_of(i)]
		ahead[i].visible = i > beaten and Gates.region_of_guardian(i) <= open_region
		any_ahead = any_ahead or ahead[i].visible
		ahead_cards[i].visible = ahead[i].visible
		ahead[i].text = "%s\nOpens: %s\nLevel limit %d" % [name_line, Ladder.gives(i), PlayerLevel.limit(i + 1)]
		behind[i].visible = i < beaten
		behind_cards[i].visible = behind[i].visible
		behind[i].text = "%s\nOpened: %s" % [name_line, Ladder.gives(i)]
		if guardians.rank_of(i) > 1:
			behind[i].text += "\nBeaten up to rank %d" % guardians.rank_of(i)
	ahead_heading.visible = any_ahead
