extends VBoxContainer
# The skill tree on top; the selected skill and its one button at the bottom.
signal buy_requested(id: String)
const SkillTree = preload("res://domains/skills/skill_tree.gd")
const SkillMap = preload("res://ui/skill_map.gd")
var points_label: Label
var source_label: Label
var map: SkillMap
var name_label: Label
var effects_label: Label
var buy_button: Button
var selected: String = ""
var current

func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)
	points_label = _text(self, 18)
	source_label = _text(self, 14)
	map = SkillMap.new()
	map.picked.connect(select)
	add_child(map)
	var panel := PanelContainer.new()
	add_child(panel)
	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation", 6)
	panel.add_child(details)
	name_label = _text(details, 18)
	effects_label = _text(details, 14)
	# Room for two effect lines, so the button stays put between skills.
	effects_label.custom_minimum_size.y = 44
	buy_button = Button.new()
	buy_button.theme_type_variation = "PrimaryButton"
	buy_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	buy_button.custom_minimum_size.y = 56
	buy_button.pressed.connect(func(): buy_requested.emit(selected))
	details.add_child(buy_button)

func _text(parent: Control, size_value: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size_value)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

func select(id: String) -> void:
	selected = id
	if current != null:
		show_state(current)

func _source(chests) -> String:
	var ready: int = chests.coffers_ready()
	if ready > 0:
		return "%d %s waiting on the Excavation tab." % [ready, "Coffer is" if ready == 1 else "Coffers are"]
	var earned: int = chests.coffers_earned()
	if earned >= chests.MAX_COFFERS:
		return "Every Coffer has been earned."
	var rocks: int = chests.coffer_total(earned + 1) - chests.count("rocks")
	return "Each Coffer gives 1 point. Next Coffer in %d %s." % [rocks, "rock" if rocks == 1 else "rocks"]

func show_state(session) -> void:
	current = session
	var states: Dictionary = {}
	var first_ready := ""
	for id in SkillTree.SKILLS:
		states[id] = SkillTree.state(session, id)
		if states[id] == "ready" and first_ready == "":
			first_ready = id
	if selected == "":
		selected = first_ready if first_ready != "" else SkillTree.ROOT
	var points := SkillTree.available(session)
	points_label.text = "Skill points: %d  ·  skills are permanent" % points
	source_label.text = _source(session.chests)
	map.show_state(states, selected)
	var skill: Dictionary = SkillTree.SKILLS[selected]
	name_label.text = skill.title
	effects_label.text = "\n".join(PackedStringArray(skill.effects))
	buy_button.disabled = states[selected] != "ready"
	var price := "%d %s" % [skill.cost, "point" if skill.cost == 1 else "points"]
	match states[selected]:
		"owned": buy_button.text = "Owned"
		"locked": buy_button.text = "%s  ·  needs %s first" % [price, SkillTree.SKILLS[skill.needs].title]
		"short": buy_button.text = "%s  ·  %d more needed" % [price, skill.cost - points]
		_: buy_button.text = "Buy for %s" % price
