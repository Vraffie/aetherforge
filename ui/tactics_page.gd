extends "res://ui/venture_page.gd"
# The Tactics screen: the Bastion loadout, presets, tactic cards, modules and
# research, drawn by the venture page from the description tactics.gd gives.

func _init() -> void:
	super("tactics")

func show_state(s) -> void:
	var data: Dictionary = s.tactics.view(s)
	intro.text = data.intro
	while sections.size() < data.sections.size():
		_add_section()
	for i in range(sections.size()):
		var section: Dictionary = sections[i]
		section.box.visible = i < data.sections.size()
		if section.box.visible:
			_show_section(section, data.sections[i])
