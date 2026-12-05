extends Control
# One guardian on its own screen, popped out over the game: its art, what the fight
# takes, what it opens and pays, and the Challenge button. All of the roster can be
# looked at; those past the last playable one are marked unavailable and show no
# combat numbers. A fight goes on when the screen is closed. Reads the session and
# changes nothing.
signal challenge_requested
signal rank_choice_requested(on: bool) # Rank fights first, or the deep guardian.
const Guardians = preload("res://domains/mining/guardians.gd")
const Ladder = preload("res://domains/mining/ladder.gd")
const Roster = preload("res://content/guardian_roster.gd")
const Gates = preload("res://content/region_gates.gd")
const Portrait = preload("res://art/guardian_portrait.gd")
const Materials = preload("res://content/materials.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const Panel_ = preload("res://ui/guardian_panel.gd")
const Design = preload("res://ui/design.gd")
const Palette = preload("res://art/palette.gd")
const GuardianBalance = preload("res://content/balance/guardians.gd")

const MAX_WIDTH := 1100.0
const MAX_HEIGHT := 780.0
const SIDE_BY_SIDE := 760.0 # Narrower than this, the art goes above the facts.
const POPUP_SPACING := 28 # Makes each list entry at least 48 px tall.

var shown: int = 0 # The guardian on the screen, from 0.
var session
var frame: PanelContainer
var number_label: Label
var title_label: Label
var close_button: Button
var chooser: OptionButton
var body: BoxContainer
var scroll: ScrollContainer
var facts: VBoxContainer
var art: Portrait
var kind_label: Label
var health_bar: ProgressBar
var health_label: Label
var state_label: Label
var fight_label: Label
var boost_label: Label
var reward_label: Label
var challenge_button: Button
var choice_button: Button
var actions: HBoxContainer
var previous_button: Button
var next_button: Button
var _return_focus: WeakRef

# Whether this roster entry can be fought in the current mine.
static func playable(index: int) -> bool:
	return index < Guardians.TOTAL and Roster.entry(index).floor <= Gates.LAST_FLOOR

func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var back := ColorRect.new()
	back.color = Palette.BACKDROP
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
	_build_browse(column)
	body = BoxContainer.new()
	body.add_theme_constant_override("separation", Design.SPACE)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	art = Portrait.new()
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(art)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	body.add_child(scroll)
	facts = Design.stack(scroll)
	kind_label = Design.line(facts, "", "detail")
	health_label = Design.line(facts, "", "section")
	health_bar = ProgressBar.new()
	health_bar.show_percentage = false
	health_bar.custom_minimum_size = Vector2(0, 8)
	facts.add_child(health_bar)
	state_label = Design.line(facts)
	fight_label = Design.line(facts, "", "detail")
	boost_label = Design.line(facts, "", "detail")
	reward_label = Design.line(facts)
	# One row, so the choice takes no height from the facts above it.
	actions = HBoxContainer.new()
	actions.add_theme_constant_override("separation", Design.SPACE)
	column.add_child(actions)
	choice_button = Design.button(actions, "", func(): rank_choice_requested.emit(not session.guardians.rank_first()), "QuietButton")
	challenge_button = Design.button(actions, "Challenge", func(): challenge_requested.emit(), "EmberButton")

# Previous, the whole roster as a list, and Next.
func _build_browse(column: Node) -> void:
	var browse := HBoxContainer.new()
	browse.add_theme_constant_override("separation", Design.SPACE)
	column.add_child(browse)
	previous_button = _step_button(browse, "‹", "Previous guardian", -1)
	chooser = OptionButton.new()
	chooser.custom_minimum_size.y = Design.TOUCH
	chooser.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chooser.fit_to_longest_item = false
	chooser.clip_text = true
	chooser.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	chooser.tooltip_text = "All guardians"
	for index in range(Roster.COUNT):
		if index == Guardians.TOTAL:
			chooser.add_separator("Not available yet")
		var entry: Dictionary = Roster.entry(index)
		chooser.add_item("Floor %d · %s" % [entry.floor, entry.name], index)
	chooser.get_popup().add_theme_constant_override("v_separation", POPUP_SPACING)
	chooser.item_selected.connect(func(row: int): _look(chooser.get_item_id(row)))
	browse.add_child(chooser)
	next_button = _step_button(browse, "›", "Next guardian", 1)

func _step_button(row: Node, words: String, hint: String, step: int) -> Button:
	var button := Design.button(row, words, func(): _look(shown + step), "StepButton")
	button.autowrap_mode = TextServer.AUTOWRAP_OFF
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size = Vector2(Design.TOUCH, Design.TOUCH)
	button.tooltip_text = hint
	return button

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
	var inset := {"left": 16, "right": 16, "top": 16, "bottom": 16}
	if OS.has_feature("mobile"):
		inset = Design.safe_margins(size, DisplayServer.screen_get_size(), DisplayServer.get_display_safe_area())
	var corner := Vector2(inset.left, inset.top)
	var room := (size - corner - Vector2(inset.right, inset.bottom)).max(Vector2.ZERO)
	var wanted := room.min(Vector2(MAX_WIDTH, MAX_HEIGHT))
	var stacked := size.x < SIDE_BY_SIDE
	body.vertical = stacked
	art.size_flags_vertical = Control.SIZE_FILL if stacked else Control.SIZE_EXPAND_FILL
	art.custom_minimum_size.y = clampf(size.y * 0.29, 150.0, 300.0) if stacked else 160.0
	facts.custom_minimum_size.x = 0.0 if stacked else minf(340.0, wanted.x * 0.42)
	actions.size_flags_horizontal = Control.SIZE_FILL if stacked else Control.SIZE_SHRINK_END
	for button in [choice_button, challenge_button]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.x = 0.0 if stacked else 220.0
	frame.position = (corner + (room - wanted) / 2).floor()
	frame.size = wanted

# Opens on the guardian to fight next, or on the last one when none is left.
func open(s) -> void:
	if not visible:
		var focused := get_viewport().gui_get_focus_owner()
		_return_focus = weakref(focused) if focused != null else null
	visible = true
	move_to_front()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	session = s
	_look(s.guardians.target())
	_arrange()
	(close_button if challenge_button.disabled or not challenge_button.visible else challenge_button).grab_focus()

# Hides the screen and gives focus back to what opened it.
func close() -> void:
	visible = false
	chooser.get_popup().hide()
	var target = _return_focus.get_ref() if _return_focus != null else null
	if target != null and target.is_visible_in_tree():
		target.grab_focus()

# Turns to the guardian to fight next, after the player changed which one that is.
func look_at_target() -> void:
	_look(session.guardians.target())

func _look(index: int) -> void:
	shown = clampi(index, 0, Roster.COUNT - 1)
	scroll.scroll_vertical = 0
	show_state(session)

func show_state(s) -> void:
	session = s
	if not visible:
		return
	var guardians = s.guardians
	var entry: Dictionary = Roster.entry(shown)
	var built := playable(shown)
	var next: bool = built and shown == guardians.target() and not guardians.done()
	var won: bool = built and not next and guardians.rank_of(shown) > 0
	var row := chooser.get_item_index(shown)
	if chooser.selected != row:
		chooser.select(row)
	previous_button.disabled = shown == 0
	next_button.disabled = shown == Roster.COUNT - 1
	number_label.text = "Guardian %d · floor %d" % [shown + 1, entry.floor]
	var rank: int = guardians.target_rank() if next else (guardians.rank_of(shown) if built else 0)
	title_label.text = entry.name if rank <= 1 else "%s, rank %d" % [entry.name, rank]
	kind_label.text = entry.kind
	art.show_guardian(shown, won, float(guardians.dealt()) / guardians.target_health() if next else 0.0)
	for control in [health_label, health_bar, reward_label]:
		control.visible = built
	var had_focus := challenge_button.has_focus()
	challenge_button.visible = next
	choice_button.visible = built and guardians.choosing()
	if choice_button.visible:
		choice_button.disabled = guardians.fight() > 0
		choice_button.text = "Switch to guardian %d" % (guardians.beaten() + 1) if guardians.rank_first() else "Switch to rank %d fights" % guardians.next_rank()
	if not built:
		fight_label.visible = false
		boost_label.visible = false
		state_label.text = "Not available yet. The mine ends at floor %d, so this guardian cannot be fought." % Gates.LAST_FLOOR
	else:
		_show_combat(s, won, next)
	if had_focus and (challenge_button.disabled or not challenge_button.visible):
		close_button.grab_focus()

# The numbers of a guardian that exists in the mine, all taken from the fight rules.
func _show_combat(s, won: bool, next: bool) -> void:
	var guardians = s.guardians
	var floor_number := Guardians.floor_of(shown)
	var rank: int = guardians.target_rank() if next else maxi(1, guardians.rank_of(shown))
	var full: float = Guardians.health_at(shown, rank)
	var left: float = 0.0 if won else (guardians.remaining() if next else full)
	health_label.text = "%s / %s health" % [Design.full(left), Design.full(full)]
	health_bar.max_value = full
	health_bar.value = left
	var armour: float = guardians.armour() if next else maxf(0.0, Guardians.armour_of(shown) - guardians.cut())
	fight_label.visible = not won
	fight_label.text = "A fight lasts %s. Your pickaxe swings by itself and mining goes on.\nDamage stays between fights; a fight that ends with it standing means a %s wait.\nArmour %s is taken off every hit. Yours does %s." % [Panel_.clock(GuardianBalance.fight_ticks), Panel_.clock(GuardianBalance.cooldown_ticks), Design.full(armour), Design.full(s.strike_damage())]
	if next:
		fight_label.text += " A swing in the fight does %s." % Design.full(guardians.blow(s))
	boost_label.text = s.ventures.farm.banner("guardians")
	boost_label.visible = not won and not boost_label.text.is_empty()
	var limits := "level limit from %d to %d" % [PlayerLevel.limit(shown), PlayerLevel.limit(shown + 1)]
	var raises := PlayerLevel.limit(shown + 1) > PlayerLevel.limit(shown)
	if won:
		reward_label.text = "Opened: %s" % Ladder.gives(shown) + ("\nRaised the %s." % limits if raises else "")
		if rank > 1:
			reward_label.text += "\nBeaten up to rank %d." % rank
	elif next and rank > 1:
		var again: Dictionary = Guardians.reward(shown)
		reward_label.text = "Clear all ten at rank %d to raise the level limit from %d to %d.\nThis win pays %d %s and %d Cogs." % [rank, PlayerLevel.limit(Guardians.COUNT, rank - 1), PlayerLevel.limit(Guardians.COUNT, rank), again.bars, Materials.item_name(again.item, again.bars), s.guardian_cogs(shown)]
	else:
		var reward: Dictionary = Guardians.reward(shown)
		reward_label.text = "Opens: %s\n%sFirst defeat pays %d %s and %d Cogs." % [Ladder.gives(shown), "Raises the %s.\n" % limits if raises else "", reward.bars, Materials.item_name(reward.item, reward.bars), s.guardian_cogs(shown)]
	var refusal: String = guardians.refusal(s) if next else ""
	challenge_button.visible = next
	challenge_button.disabled = refusal != ""
	challenge_button.text = "Fighting" if refusal == "fighting" else "Challenge"
	if won:
		state_label.text = "Beaten. It stays beaten through a Reforge."
		if guardians.all_beaten() and not guardians.done():
			state_label.text += " Rank fights go in order: next is the %s." % Ladder.title(guardians.target())
	elif not next and shown == guardians.beaten() and shown >= Guardians.COUNT:
		state_label.text = "Its region is not open yet. The Seal of the region before opens it."
	elif not next:
		state_label.text = "Beat the %s first." % Ladder.ranked_title(guardians.target(), guardians.target_rank())
	else:
		match refusal:
			"depth": state_label.text = "Dig to floor %d to reach it. Deepest so far: %d." % [floor_number, s.mining.deepest()]
			"fighting": state_label.text = "Fighting: %s left. You can close this screen." % Panel_.clock(guardians.fight())
			"cooldown": state_label.text = "Ready again in %s. Damage stays." % Panel_.clock(guardians.cooldown())
			"armour": state_label.text = "Armour %s is too strong for %s damage." % [Design.full(armour), Design.full(s.strike_damage())]
			_: state_label.text = "Ready."
