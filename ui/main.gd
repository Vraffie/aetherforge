extends Control
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
var auto: CheckButton
var research_button: Button
var repeat_button: Button
var defense_status: Label
var defense_start: Button
var defense_upgrade: Button
const SLOT = "user://excavation.json"
var codec = Save.new()
var save_elapsed: float = 0.0
var session = Session.new()
var tiles: Array[Button] = []
var status: Label
var refine_button: Button
var upgrade_button: Button
var floor_button: Button
var accumulator: float = 0.0

func _ready() -> void:
	var loaded: Dictionary = codec.load_slot(SLOT)
	if not loaded.is_empty():
		session = loaded.session
		codec.catch_up(session,loaded.saved_at,int(Time.get_unix_time_from_system()))
	var panel := VBoxContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_theme_constant_override("separation",12)
	status = Label.new()
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(status)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(grid)
	for i in range(20):
		var tile := Button.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size = Vector2(44,44)
		tile.pressed.connect(_strike.bind(i))
		grid.add_child(tile)
		tiles.append(tile)
	refine_button = Button.new()
	refine_button.pressed.connect(func(): session.refine(); _refresh())
	panel.add_child(refine_button)
	upgrade_button = Button.new()
	upgrade_button.pressed.connect(func(): session.upgrade(); _refresh())
	panel.add_child(upgrade_button)
	floor_button = Button.new()
	floor_button.text = "Next floor"
	floor_button.pressed.connect(func(): session.mining.next_floor(); _refresh())
	panel.add_child(floor_button)
	auto = CheckButton.new()
	auto.text = "Automatic mining"
	auto.button_pressed = session.auto_enabled
	auto.toggled.connect(func(enabled: bool): session.auto_enabled = enabled)
	panel.add_child(auto)
	research_button = Button.new()
	research_button.pressed.connect(func(): session.unlock_automation(); _refresh())
	panel.add_child(research_button)
	repeat_button = Button.new()
	repeat_button.text = "Repeat current floor"
	repeat_button.pressed.connect(func(): session.mining.repeat_floor(); _refresh())
	panel.add_child(repeat_button)
	defense_status = Label.new()
	panel.add_child(defense_status)
	defense_start = Button.new()
	defense_start.text = "Start Bastion run"
	defense_start.pressed.connect(func(): session.bastion.start(); _refresh())
	panel.add_child(defense_start)
	defense_upgrade = Button.new()
	defense_upgrade.text = "Upgrade Bastion (2 bars)"
	defense_upgrade.pressed.connect(_upgrade_defense)
	panel.add_child(defense_upgrade)
	_refresh()

func _upgrade_defense() -> void:
	if session.refinery.bars >= 2 and session.bastion.power < 20:
		session.refinery.bars -= 2
		session.bastion.power += 1
	_refresh()

func _strike(index: int) -> void:
	session.strike(index)
	_refresh()

func _process(delta: float) -> void:
	save_elapsed += delta
	if save_elapsed >= 30.0:
		save_elapsed = 0.0
		_save()
	accumulator += delta
	var ticks := mini(1200,int(accumulator * 20.0))
	if ticks > 0:
		accumulator -= ticks / 20.0
		session.advance(ticks)
		session.bastion.advance(ticks)
		_refresh()

func _refresh() -> void:
	auto.disabled = not session.automation_unlocked
	research_button.text = "Automation researched" if session.automation_unlocked else "Research automation (10 marks)"
	research_button.disabled = session.automation_unlocked or session.bastion.marks < 10
	repeat_button.disabled = not session.mining.cleared()
	defense_status.text = "BASTION | Wave %d | Core %d | Marks %d | Power %d" % [session.bastion.wave,session.bastion.health,session.bastion.marks,session.bastion.power]
	defense_start.disabled = session.bastion.running
	defense_upgrade.disabled = session.refinery.bars < 2 or session.bastion.power >= 20
	status.text = "AETHERFORGE | Hollow %d\nOre: %d   Bars: %d   Damage: %d" % [session.mining.floor_number,session.mining.ore,session.refinery.bars,session.damage]
	for i in range(tiles.size()):
		var hp: int = session.mining.nodes[i]
		tiles[i].text = "HP %d" % hp if hp > 0 else "Cleared"
		tiles[i].disabled = hp == 0
	refine_button.text = "Refining: %d ticks" % session.refinery.remaining if session.refinery.remaining > 0 else "Refine 5 ore"
	refine_button.disabled = session.refinery.remaining > 0 or session.mining.ore < 5
	upgrade_button.text = "Upgrade damage (%d bars)" % session.damage
	upgrade_button.disabled = session.damage >= 20 or session.refinery.bars < session.damage
	floor_button.disabled = not session.mining.cleared() or session.mining.floor_number >= 10

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#101827"))

func _save() -> void:
	if not codec.save_slot(SLOT,session,int(Time.get_unix_time_from_system())):
		push_warning("Excavation save failed")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_save()
