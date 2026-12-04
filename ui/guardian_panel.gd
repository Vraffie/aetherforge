extends PanelContainer
# The next guardian and what it opens, below the mine once the dig has reached it.
# Reads the session and changes nothing.
signal open_requested
const Design = preload("res://ui/design.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const Ladder = preload("res://domains/mining/ladder.gd")
const Palette = preload("res://art/palette.gd")
const GuardianBalance = preload("res://content/balance/guardians.gd")
var title_label: Label
var health_bar: ProgressBar
var state_label: Label
var opens_label: Label
var open_button: Button

func _init() -> void:
	# Thinner than other panels above and below: every pixel here comes off the rocks.
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.NAVY
	box.border_color = Palette.EDGE
	box.set_border_width_all(0)
	box.set_corner_radius_all(0)
	box.set_content_margin_all(4)
	box.content_margin_left = 10
	add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	title_label = _line(words, 15, Palette.AMBER)
	health_bar = ProgressBar.new()
	health_bar.show_percentage = false
	health_bar.custom_minimum_size = Vector2(0, 6)
	words.add_child(health_bar)
	state_label = _line(words, 13, Palette.TEXT)
	opens_label = _line(words, 13, Palette.TEXT_DIM)
	open_button = Button.new()
	open_button.text = "Open"
	open_button.tooltip_text = "Open the guardian's screen to challenge it"
	open_button.custom_minimum_size = Vector2(100, 48)
	open_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	open_button.pressed.connect(func(): open_requested.emit())
	row.add_child(open_button)

func _line(parent: Control, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

# "0:30" for a number of ticks, rounded up to whole seconds.
static func clock(ticks: int) -> String:
	var seconds := ceili(ticks / 20.0)
	return "%d:%02d" % [seconds / 60, seconds % 60]

func show_state(s) -> void:
	var guardians = s.guardians
	visible = guardians.reached(s)
	if not visible:
		return
	var index: int = guardians.target()
	var rank: int = guardians.target_rank()
	var full: float = guardians.target_health()
	title_label.text = "%s · floor %d  ·  %s / %s health" % [Ladder.ranked_title(index, rank), Guardians.floor_of(index), Design.full(guardians.remaining()), Design.full(full)]
	opens_label.text = "Opens: %s" % Ladder.RUNGS[index].gives if rank <= 1 else "Clear all ten at rank %d to raise the level limit" % rank
	health_bar.max_value = full
	health_bar.value = guardians.remaining()
	match guardians.refusal(s):
		"fighting": state_label.text = "Fighting: %s left" % clock(guardians.fight())
		"cooldown": state_label.text = "Ready again in %s  ·  damage stays" % clock(guardians.cooldown())
		"armour": state_label.text = "Armour %s is too strong for %s damage" % [Design.full(guardians.armour()), Design.full(s.strike_damage())]
		_:
			var armoured := "" if guardians.armour() == 0 else "  ·  armour %s" % Design.full(guardians.armour())
			state_label.text = "A fight lasts %s%s" % [clock(GuardianBalance.fight_ticks), armoured]
