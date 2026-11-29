extends Control
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Palette = preload("res://art/palette.gd")
const Shapes = preload("res://art/shapes.gd")
const ArtTheme = preload("res://art/theme.gd")
const Icon = preload("res://art/icon.gd")
const MineFloor = preload("res://art/mine_floor.gd")
const BastionView = preload("res://art/bastion_view.gd")
const ChestMeter = preload("res://art/chest_meter.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
var tabs: TabContainer
var cache_meter: ChestMeter
var coffer_meter: ChestMeter
var sigil_label: Label
var core_label: Label
var core_bar: ProgressBar
var wave_label: Label
var wave_bar: ProgressBar
var power_value: Label
const SPEEDS: Array[int] = [1, 2, 4]
var speed: int = 1
var category: String = "Attack"
var tier_label: Label
var tier_down: Button
var tier_up: Button
var speed_button: Button
var category_buttons: Dictionary = {}
var cards: Dictionary = {}
var bastion_view: BastionView
var motion_toggle: CheckButton
var values: Dictionary = {}
var auto: Button
var research_button: Button
var repeat_button: Button
var previous_button: Button
var defense_status: Label
var defense_start: Button
var defense_upgrade: Button
const SLOT = "user://excavation_v3.json"
# Read once when there is no newer save, and never written, so older builds keep it.
const LEGACY_SLOT = "user://excavation.json"
var codec = Save.new()
var save_elapsed: float = 0.0
var session = Session.new()
var mine_floor: MineFloor
var status: Label
var refine_button: Button
var cancel_button: Button
var feed_toggle: CheckButton
var forge_status: Label
var forge_menu: String = "Upgrades"
var menu_buttons: Dictionary = {}
var buy_mode: Button
var shop: Dictionary = {}
var floor_button: Button
var accumulator: float = 0.0

func _ready() -> void:
	var loaded: Dictionary = codec.load_slot(SLOT)
	if loaded.is_empty():
		loaded = codec.load_slot(LEGACY_SLOT)
	if not loaded.is_empty():
		session = loaded.session
		codec.catch_up(session,loaded.saved_at,int(Time.get_unix_time_from_system()))
	_build_ui()
	_refresh()

func _build_ui() -> void:
	theme = ArtTheme.build()
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	var root := _column(margin)
	var header := _row(root)
	status = _heading(header)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	motion_toggle = CheckButton.new()
	motion_toggle.text = "Reduced motion"
	motion_toggle.toggled.connect(func(enabled: bool):
		mine_floor.reduced_motion = enabled
		bastion_view.reduced_motion = enabled)
	header.add_child(motion_toggle)
	var resources := _row(root)
	for entry in [["ore", "Ore"], ["bar", "Bars"], ["mark", "Marks"], ["damage", "Damage"]]:
		_chip(resources, entry[0], entry[1])
	tabs = TabContainer.new()
	tabs.tabs_visible = false
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(tabs)
	_build_excavation(_tab(tabs, "Excavation"))
	_build_bastion(_tab(tabs, "Bastion"))
	_build_navigation(root)

func _build_navigation(parent: Control) -> void:
	var bar := _row(parent)
	var group := ButtonGroup.new()
	for i in range(tabs.get_tab_count()):
		var button := _button(bar, tabs.get_tab_title(i), func(): tabs.current_tab = i)
		button.custom_minimum_size.y = 56
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = i == tabs.current_tab
	# Keeps the bar in step when the page changes by other means.
	tabs.tab_changed.connect(func(index: int): (bar.get_child(index) as Button).button_pressed = true)

func _build_excavation(page: VBoxContainer) -> void:
	mine_floor = MineFloor.new()
	mine_floor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mine_floor.strike_requested.connect(_strike)
	page.add_child(mine_floor)
	_build_meters(mine_floor)
	_build_floor_controls(mine_floor)
	var forge := _column(_panel(page))
	var crafting := _row(forge)
	refine_button = _button(crafting, "", func(): session.refine_all(); _refresh())
	cancel_button = _small_button(crafting, "Cancel", "Take back the ore of waiting bars", func(): session.cancel_queue(); _refresh())
	feed_toggle = CheckButton.new()
	feed_toggle.text = "Auto-feed"
	feed_toggle.toggled.connect(func(enabled: bool): session.auto_refine = enabled; _refresh())
	crafting.add_child(feed_toggle)
	forge_status = Label.new()
	forge_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	forge_status.add_theme_font_size_override("font_size", 14)
	forge.add_child(forge_status)
	_build_shop(forge)
	research_button = _button(forge, "", func(): session.unlock_automation(); _refresh())
	sigil_label = Label.new()
	sigil_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sigil_label.add_theme_font_size_override("font_size", 14)
	forge.add_child(sigil_label)

func _build_shop(parent: Control) -> void:
	var row := _row(parent)
	var group := ButtonGroup.new()
	for title in Upgrades.MENUS:
		var button := _button(row, title, _show_menu.bind(title))
		button.custom_minimum_size.y = 40
		button.toggle_mode = true
		button.button_group = group
		menu_buttons[title] = button
	buy_mode = _small_button(row, "Buy ×1", "Switch between one level and as many as you can afford", func(): pass)
	buy_mode.custom_minimum_size = Vector2(110, 40)
	buy_mode.toggle_mode = true
	buy_mode.toggled.connect(func(_enabled: bool): _refresh())
	var cards_row := _row(parent)
	for id in Upgrades.TRACKS:
		var card := _column(cards_row)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_constant_override("separation", 2)
		var labels: Array[Label] = []
		for i in range(3):
			var label := Label.new()
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.add_theme_font_size_override("font_size", 14 if i == 0 else 13)
			label.clip_text = true
			card.add_child(label)
			labels.append(label)
		var button := _button(card, "", _buy.bind(id))
		button.add_theme_font_size_override("font_size", 14)
		shop[id] = {"card": card, "title": labels[0], "level": labels[1], "effect": labels[2], "button": button}
	_show_menu(forge_menu)

func _show_menu(title: String) -> void:
	forge_menu = title
	for key in menu_buttons:
		menu_buttons[key].set_pressed_no_signal(key == title)
	for id in shop:
		shop[id].card.visible = Upgrades.TRACKS[id].menu == title

func _buy_limit() -> int:
	return 100 if buy_mode.button_pressed else 1

func _buy(id: String) -> void:
	session.buy(id, _buy_limit())
	_refresh()

func _effect_text(id: String) -> String:
	match id:
		"pickaxe": return "%d damage" % session.strike_damage()
		"drill": return "%.1f hits/s" % (20.0 / session.strike_interval())
		"prospect", "seams": return "+%d%% ore" % (10 * session.level(id))
		"edge": return "+%d%% damage" % (10 * session.level(id))
		"bellows": return "%.1f s per bar" % (session.refinery.duration / 20.0)
	return "Refines alone"

func _refresh_shop() -> void:
	buy_mode.text = "Buy max" if buy_mode.button_pressed else "Buy ×1"
	for id in shop:
		var card: Dictionary = shop[id]
		var track: Dictionary = Upgrades.TRACKS[id]
		var level: int = session.level(id)
		var cap: int = session.cap(id)
		card.title.text = track.title
		card.level.text = "Locked" if cap == 0 and level == 0 else "Level %d / %d" % [level, maxi(level, cap)]
		card.effect.text = _effect_text(id)
		var deal: Dictionary = session.plan(id, _buy_limit())
		var button: Button = card.button
		button.disabled = deal.count == 0
		if level >= track.max:
			button.text = "Maxed"
		elif id == "drill" and not session.automation_unlocked:
			button.text = "Needs Auto"
		elif id == "feeder" and cap == 0:
			button.text = "Floor %d" % Upgrades.FEEDER_FLOOR
		elif level >= cap:
			button.text = "Go deeper"
		elif deal.count > 1:
			button.text = "+%d · %d bars" % [deal.count, deal.cost]
		else:
			var price := Upgrades.cost(id, level)
			button.text = "%d %s" % [price, "bar" if price == 1 else "bars"]

func _refresh_forge() -> void:
	var refinery = session.refinery
	var room: int = refinery.room(session.mining.ore)
	refine_button.text = "Refine all (+%d %s)" % [room, "bar" if room == 1 else "bars"] if room > 0 else "Refine (%d ore per bar)" % refinery.COST
	refine_button.disabled = room == 0
	cancel_button.disabled = refinery.queued == 0
	feed_toggle.visible = session.levels.feeder > 0
	feed_toggle.set_pressed_no_signal(session.auto_refine)
	forge_status.text = "Forge idle" if refinery.remaining == 0 else "Refining: %.1f s   ·   %d waiting" % [refinery.remaining / 20.0, refinery.queued]

func _build_meters(parent: Control) -> void:
	var meters := _column(parent)
	meters.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	meters.grow_vertical = Control.GROW_DIRECTION_BOTH
	meters.offset_left = 20
	meters.offset_right = 20
	meters.add_theme_constant_override("separation", 16)
	cache_meter = ChestMeter.new("chest.cache", "Cache", Palette.AMBER)
	cache_meter.tooltip_text = "Salvage Cache: supplies, one per 20 rocks"
	cache_meter.pressed.connect(_open_cache)
	meters.add_child(cache_meter)
	coffer_meter = ChestMeter.new("chest.coffer", "Coffer", Palette.VIOLET)
	coffer_meter.tooltip_text = "Sigil Coffer: a permanent sigil, one per 60 rocks"
	coffer_meter.pressed.connect(_open_coffer)
	meters.add_child(coffer_meter)

# Floating column on the right: floor movement above the automation switch.
func _build_floor_controls(parent: Control) -> void:
	var controls := _column(parent)
	controls.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	controls.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	controls.grow_vertical = Control.GROW_DIRECTION_BOTH
	controls.offset_right = -18
	controls.offset_left = -18
	previous_button = _floor_control(controls, "▲", "Previous floor (stays there)", func(): session.mining.previous_floor(); _refresh())
	floor_button = _floor_control(controls, "▼", "Next floor", func(): session.mining.next_floor(); _refresh())
	repeat_button = _floor_control(controls, "Repeat", "Stay on this floor; off moves deeper when cleared", func(): pass)
	repeat_button.toggle_mode = true
	repeat_button.toggled.connect(func(enabled: bool): session.mining.repeating = enabled; _refresh())
	repeat_button.add_theme_font_size_override("font_size", 13)
	auto = _floor_control(controls, "Auto", "Automatic mining", func(): pass)
	auto.toggle_mode = true
	auto.button_pressed = session.auto_enabled
	auto.toggled.connect(func(enabled: bool): session.auto_enabled = enabled)

func _floor_control(parent: Control, text_value: String, hint: String, action: Callable) -> Button:
	var button := _button(parent, text_value, action)
	button.custom_minimum_size = Vector2(60, 56)
	button.tooltip_text = hint
	return button

func _build_bastion(page: VBoxContainer) -> void:
	bastion_view = BastionView.new()
	bastion_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(bastion_view)
	var stats := _row(page)
	var core := _column(_panel(stats))
	core_label = Label.new()
	core.add_child(core_label)
	core_bar = _bar(core)
	var waves := _column(_panel(stats))
	wave_label = Label.new()
	waves.add_child(wave_label)
	wave_bar = _bar(waves)
	var tiers := _row(page)
	tier_down = _small_button(tiers, "◀", "Lower tier", func(): session.bastion.select_tier(session.bastion.tier - 1); _refresh())
	tier_label = Label.new()
	tier_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tier_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tier_label.add_theme_font_size_override("font_size", 14)
	tiers.add_child(tier_label)
	tier_up = _small_button(tiers, "▶", "Higher tier", func(): session.bastion.select_tier(session.bastion.tier + 1); _refresh())
	speed_button = _small_button(tiers, "×1", "Run speed", _cycle_speed)
	var upgrades := _column(_panel(page))
	defense_status = _heading(upgrades)
	_build_categories(upgrades)
	var grid := GridContainer.new()
	grid.columns = 3
	upgrades.add_child(grid)
	for group in session.bastion.CATEGORIES:
		for stat in session.bastion.CATEGORIES[group]:
			_stat_card(grid, group, stat)
	var forge := _column(_panel(grid))
	power_value = Label.new()
	power_value.add_theme_font_size_override("font_size", 14)
	forge.add_child(power_value)
	defense_upgrade = _button(forge, "", _upgrade_defense)
	cards["power"] = {"group": "Attack", "panel": forge.get_parent()}
	defense_start = _button(page, "", _toggle_run)
	_show_category(category)

func _build_categories(parent: Control) -> void:
	var row := _row(parent)
	var group := ButtonGroup.new()
	for title in session.bastion.CATEGORIES:
		var button := _button(row, title, _show_category.bind(title))
		button.custom_minimum_size.y = 40
		button.toggle_mode = true
		button.button_group = group
		category_buttons[title] = button

func _stat_card(parent: Control, group: String, stat: String) -> void:
	var card := _column(_panel(parent))
	var title := Label.new()
	title.add_theme_font_size_override("font_size", 14)
	card.add_child(title)
	var buy := _button(card, "", func(): session.bastion.upgrade(stat); _refresh())
	cards[stat] = {"group": group, "panel": card.get_parent(), "title": title, "buy": buy}

func _show_category(title: String) -> void:
	category = title
	category_buttons[title].set_pressed_no_signal(true)
	for stat in cards:
		cards[stat].panel.visible = cards[stat].group == title

func _small_button(parent: Control, text_value: String, hint: String, action: Callable) -> Button:
	var button := _button(parent, text_value, action)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size = Vector2(52, 48)
	button.tooltip_text = hint
	return button

func _cycle_speed() -> void:
	speed = SPEEDS[(SPEEDS.find(speed) + 1) % SPEEDS.size()]
	speed_button.text = "×%d" % speed

func _toggle_run() -> void:
	if session.bastion.running:
		session.bastion.retire()
	else:
		session.bastion.start()
	_refresh()

func _panel(parent: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	return panel

func _bar(parent: Control) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	bar.max_value = 100
	parent.add_child(bar)
	return bar

func _column(parent: Control) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	parent.add_child(column)
	return column

func _tab(tabs: TabContainer, title: String) -> VBoxContainer:
	var page := _column(tabs)
	page.name = title
	return page

func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	return row

func _heading(parent: Control) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	parent.add_child(label)
	return label

func _button(parent: Control, text_value: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(0, 48)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _chip(parent: Control, key: String, title: String) -> void:
	var chip := PanelContainer.new()
	chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(chip)
	var row := _row(chip)
	row.add_child(Icon.new("icon." + key))
	var text_column := VBoxContainer.new()
	text_column.add_theme_constant_override("separation", 0)
	row.add_child(text_column)
	var caption := Label.new()
	caption.text = title
	caption.add_theme_font_size_override("font_size", 12)
	caption.add_theme_color_override("font_color", Palette.TEXT_DIM)
	text_column.add_child(caption)
	var value := Label.new()
	text_column.add_child(value)
	values[key] = value

func _open_cache() -> void:
	var supply: Array = session.open_cache()
	if not supply.is_empty():
		var names := {"ore": "ore", "bars": "bar" if supply[1] == 1 else "bars", "marks": "Marks"}
		mine_floor.announce("Salvage Cache: +%d %s" % [supply[1], names[supply[0]]])
	_refresh()

func _open_coffer() -> void:
	var sigil: String = session.open_coffer()
	if sigil != "":
		mine_floor.announce("Sigil Coffer: %s sigil, rank %d" % [sigil.capitalize(), session.chests.rank(sigil)])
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
		session.advance_bastion(ticks * speed)
		_refresh()

func _refresh() -> void:
	auto.disabled = not session.automation_unlocked
	var chests = session.chests
	cache_meter.show_state(chests.cache_progress(), chests.caches_ready())
	coffer_meter.show_state(chests.coffer_progress(), chests.coffers_ready())
	sigil_label.text = "Sigils   Keen %d/3: +%d damage   Ember %d/3: %.1f s faster refining   Ward %d/3: +%d power" % [chests.rank("keen"), chests.rank("keen"), chests.rank("ember"), chests.rank("ember") * session.EMBER_TICKS / 20.0, chests.rank("ward"), session.bastion.ward]
	research_button.visible = not session.automation_unlocked
	research_button.text = "Research automatic mining (10 Marks from the Bastion)"
	research_button.disabled = session.bastion.marks < 10
	repeat_button.set_pressed_no_signal(session.mining.repeating)
	previous_button.disabled = session.mining.floor_number <= 1
	_refresh_bastion()
	status.text = "AETHERFORGE  ·  Hollow %d  ·  %.1f ore per rock" % [session.mining.floor_number, session.mining.ore_yield() * session.mining.ore_percent / 100.0]
	values.ore.text = str(session.mining.ore)
	values.bar.text = str(session.refinery.bars)
	values.mark.text = str(session.bastion.marks)
	values.damage.text = str(session.strike_damage())
	mine_floor.show_state(session.mining.nodes, session.mining.node_health(), session.mining.floor_number)
	_refresh_forge()
	_refresh_shop()
	floor_button.disabled = not session.mining.can_descend()

func _refresh_bastion() -> void:
	var bastion = session.bastion
	var running: bool = bastion.running
	if running:
		core_label.text = "Core %d / %d  ·  Shield %d" % [bastion.health, bastion.max_health(), bastion.shield]
		wave_label.text = "Wave %d  ·  %d destroyed" % [bastion.wave, bastion.kills]
	else:
		core_label.text = "Core %d" % bastion.max_health()
		if bastion.clock == 0:
			wave_label.text = "Bastion idle"
		else:
			wave_label.text = "%s wave %d  ·  +%d Marks" % ["Fell at" if bastion.health <= 0 else "Retired at", bastion.wave, bastion.run_marks]
	core_bar.max_value = bastion.max_health()
	core_bar.value = bastion.health if running else bastion.max_health()
	wave_bar.max_value = bastion.SPAWN_TICKS + bastion.CLEANUP_TICKS
	wave_bar.value = bastion.elapsed if running else 0
	var goal: Array = bastion.next_milestone()
	var reward := "all milestones earned"
	if not goal.is_empty():
		reward = "wave %d: %d %s" % [goal[0], goal[2] * bastion.tier, "bars" if goal[1] == "bars" else "Marks"]
		if goal[0] == bastion.TIER_UNLOCK_WAVE and bastion.tier == bastion.unlocked_tier() and bastion.tier < bastion.MAX_TIER:
			reward += " + tier %d" % (bastion.tier + 1)
	tier_label.text = "Tier %d  ·  best wave %d\nNext %s" % [bastion.tier, bastion.best[bastion.tier - 1], reward]
	tier_down.disabled = running or bastion.tier <= 1
	tier_up.disabled = running or bastion.tier >= bastion.unlocked_tier()
	defense_status.text = "Run upgrades  ·  %d Charge" % (bastion.charge / 100) if running else "Workshop  ·  permanent, costs Marks"
	for stat in bastion.STATS:
		var card: Dictionary = cards[stat]
		card.title.text = "%s %d\n%s" % [stat.capitalize(), bastion.level(stat), bastion.stat_text(stat)]
		var maxed: bool = bastion.run_levels[stat] >= bastion.RUN_MAX if running else bastion.workshop[stat] >= bastion.WORKSHOP_MAX
		if maxed:
			card.buy.text = "Maxed"
		else:
			card.buy.text = "%d %s" % [bastion.run_cost(stat) if running else bastion.workshop_cost(stat), "Charge" if running else "Marks"]
		card.buy.disabled = not bastion.can_upgrade(stat)
	power_value.text = "Power %d / 20\n+%d%% damage" % [bastion.power, 10 * (bastion.power + bastion.ward - 1)]
	if bastion.ward > 0:
		power_value.text += " (%d sigil)" % bastion.ward
	defense_upgrade.text = "Maxed" if bastion.power >= 20 else "2 bars"
	defense_upgrade.disabled = session.refinery.bars < 2 or bastion.power >= 20
	defense_start.text = "Retire (keeps earnings)" if running else "Start tier %d run" % bastion.tier
	bastion_view.show_state(bastion)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.VOID)
	# Static faint star field behind the interface.
	for i in range(60):
		var at := Vector2(Shapes.noise(1, i) * size.x, Shapes.noise(2, i) * size.y)
		draw_circle(at, 1.0 + Shapes.noise(3, i), Color(Palette.VIOLET, 0.25))

func _save() -> void:
	if not codec.save_slot(SLOT,session,int(Time.get_unix_time_from_system())):
		push_warning("Excavation save failed")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_save()
