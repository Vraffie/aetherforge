extends "res://ui/venture_page.gd"
# The Tactics screen: the Bastion loadout, presets, tactic cards, modules and
# research, drawn by the venture page from the description tactics.gd gives.

func _init() -> void:
	super("tactics")

func show_state(s) -> void:
	_show(s.tactics.view(s))
