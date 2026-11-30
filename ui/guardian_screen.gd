extends Control
# One guardian on its own screen, popped out over the game: its art, what the fight
# takes, what it opens and pays, and the Challenge button. Any of the ten can be
# looked at. A fight goes on when the screen is closed. Reads the session and
# changes nothing.
signal challenge_requested
const Guardians = preload("res://domains/mining/guardians.gd")
const Ladder = preload("res://domains/mining/ladder.gd")
const Materials = preload("res://content/materials.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const Panel_ = preload("res://ui/guardian_panel.gd")
const Design = preload("res://ui/design.gd")
const Palette = preload("res://art/palette.gd")
const Shapes = preload("res://art/shapes.gd")
const Icon = preload("res://art/icon.gd")

const MAX_WIDTH := 880.0
const MAX_HEIGHT := 760.0
const MARGIN := 16.0

var shown: int = 0 # The guardian on the screen, from 0.
var session
var frame: PanelContainer
var number_label: Label
var title_label: Label
var close_button: Button
var scroll: ScrollContainer
var art: Icon
var health_bar: ProgressBar
var health_label: Label
var state_label: Label
var fight_label: Label
var boost_label: Label
var reward_label: Label
var challenge_button: Button
var previous_button: Button
var next_button: Button

# The art for a guardian: "guardian.1" to "guardian.10" in art/shapes.gd. Until
# one is drawn there, the Guardians icon stands in.
static func art_id(index: int) -> String:
	var id := "guardian.%d" % (index + 1)
	return id if Shapes.IDS.has(id) else "nav.guardians"

func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var back := ColorRect.new()
	back.color = Palette.VOID
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame = PanelContainer.new()
	add_child(frame)
	# Wrapped text reports a tall minimum before it has a width: fit again once it settles.
	frame.minimum_size_changed.connect(_arrange, CONNECT_DEFERRED)
	var column := Design.stack(frame)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", Design.SPACE)
	column.add_child(header)
	var names := Design.stack(header)
	names.add_theme_constant_override("separation", 0)
	number_label = Design.line(names, "", "detail")
	title_label = Design.line(names, "", "title")
	title_label.add_theme_color_override("font_color", Palette.AMBER)
	close_button = Design.button(header, "Close", close, "QuietButton")
	close_button.autowrap_mode = TextServer.AUTOWRAP_OFF
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close_button.custom_minimum_size = Vector2(80, Design.TOUCH)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var body := Design.grid(scroll, 300.0, 2)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var stage := PanelContainer.new()
	stage.theme_type_variation = "ResourcePanel"
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(stage)
	art = Icon.new("nav.guardians", 180.0)
	art.custom_minimum_size = Vector2(0, 180)
	stage.add_child(art)
	var facts := Design.stack(body)
	health_label = Design.line(facts, "", "section")
	health_bar = ProgressBar.new()
	health_bar.show_percentage = false
	health_bar.custom_minimum_size = Vector2(0, 8)
	facts.add_child(health_bar)
	state_label = Design.line(facts)
	fight_label = Design.line(facts, "", "detail")
	boost_label = Design.line(facts, "", "detail")
	reward_label = Design.line(facts)
	challenge_button = Design.button(column, "Challenge", func(): challenge_requested.emit(), "EmberButton")
	var browse := HBoxContainer.new()
	browse.add_theme_constant_override("separation", Design.SPACE)
	column.add_child(browse)
	previous_button = Design.button(browse, "‹ Previous", func(): _look(shown - 1), "QuietButton")
	next_button = Design.button(browse, "Next ›", func(): _look(shown + 1), "QuietButton")

func _ready() -> void:
	resized.connect(_arrange)
	get_viewport().gui_focus_changed.connect(_keep_focus)

# Keyboard focus stays on this screen while it is open and nothing is over it.
func _keep_focus(control: Control) -> void:
	if visible and get_index() == get_parent().get_child_count() - 1 and not is_ancestor_of(control):
		close_button.grab_focus.call_deferred()

func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

func _arrange() -> void:
	var room := Vector2(maxf(0.0, size.x - MARGIN * 2), maxf(0.0, size.y - MARGIN * 2))
	var wanted := Vector2(minf(room.x, MAX_WIDTH), minf(room.y, MAX_HEIGHT))
	frame.position = ((size - wanted) / 2).floor()
	frame.size = wanted

# Opens on the next guardian, or on the last once all are beaten.
func open(s) -> void:
	visible = true
	move_to_front()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	session = s
	_look(mini(s.guardians.beaten, Guardians.COUNT - 1))
	_arrange()
	(close_button if challenge_button.disabled or not challenge_button.visible else challenge_button).grab_focus()

func close() -> void:
	visible = false

func _look(index: int) -> void:
	shown = clampi(index, 0, Guardians.COUNT - 1)
	scroll.scroll_vertical = 0
	show_state(session)

func show_state(s) -> void:
	session = s
	if not visible:
		return
	var guardians = s.guardians
	var floor_number := Guardians.floor_of(shown)
	var full := Guardians.health(shown)
	var won: bool = shown < guardians.beaten
	var next: bool = shown == guardians.beaten
	var left: int = 0 if won else (guardians.remaining() if next else full)
	number_label.text = "Guardian %d of %d · floor %d" % [shown + 1, Guardians.COUNT, floor_number]
	title_label.text = Ladder.title(shown)
	var id := art_id(shown)
	if art.id != id:
		art.id = id
		art.queue_redraw()
	art.modulate.a = 0.35 if won else 1.0
	health_label.text = "%d / %d health" % [left, full]
	health_bar.max_value = full
	health_bar.value = left
	var armour: int = guardians.armour() if next else maxi(0, Guardians.armour_of(shown) - guardians.cut)
	fight_label.visible = not won
	fight_label.text = "A fight lasts %s and damage stays between fights.\nArmour %d is taken off every hit. Yours does %d." % [Panel_.clock(Guardians.FIGHT_TICKS), armour, s.strike_damage()]
	if next:
		fight_label.text += " A swing in the fight does %d." % guardians.blow(s)
	boost_label.text = s.ventures.farm.banner("guardians")
	boost_label.visible = not won and not boost_label.text.is_empty()
	var limits := "level limit from %d to %d" % [PlayerLevel.limit(shown), PlayerLevel.limit(shown + 1)]
	if won:
		reward_label.text = "Opened: %s\nRaised the %s." % [Ladder.RUNGS[shown].gives, limits]
	else:
		var reward: Dictionary = Guardians.reward(shown)
		reward_label.text = "Opens: %s\nRaises the %s.\nFirst defeat pays %d %s and %d Cogs." % [Ladder.RUNGS[shown].gives, limits, reward.bars, Materials.item_name(reward.item, reward.bars), s.guardian_cogs(shown)]
	var refusal: String = guardians.refusal(s) if next else ""
	challenge_button.visible = next
	challenge_button.disabled = refusal != ""
	challenge_button.text = "Fighting" if refusal == "fighting" else "Challenge"
	if won:
		state_label.text = "Beaten. It stays beaten through a Reforge."
	elif not next:
		state_label.text = "Beat the %s first." % Ladder.title(guardians.beaten)
	else:
		match refusal:
			"depth": state_label.text = "Dig to floor %d to reach it. Deepest so far: %d." % [floor_number, s.mining.deepest]
			"fighting": state_label.text = "Fighting: %s left. Your pickaxe swings by itself." % Panel_.clock(guardians.fight)
			"cooldown": state_label.text = "Ready again in %s. Damage stays." % Panel_.clock(guardians.cooldown)
			"armour": state_label.text = "Armour %d is too strong for %d damage." % [armour, s.strike_damage()]
			_: state_label.text = "Ready."
	previous_button.disabled = shown == 0
	next_button.disabled = shown == Guardians.COUNT - 1
