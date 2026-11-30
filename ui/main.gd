extends Control
const Session = preload("res://domains/excavation_session.gd")
const Game = preload("res://simulation/game.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Palette = preload("res://art/palette.gd")
const Shapes = preload("res://art/shapes.gd")
const ArtTheme = preload("res://art/theme.gd")
const Icon = preload("res://art/icon.gd")
const MineFloor = preload("res://art/mine_floor.gd")
const BastionView = preload("res://art/bastion_view.gd")
const ChestMeter = preload("res://art/chest_meter.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const Materials = preload("res://content/materials.gd")
const ForgePage = preload("res://ui/forge_page.gd")
const GeodePage = preload("res://ui/geode_page.gd")
const ReforgePage = preload("res://ui/reforge_page.gd")
const ResearchPage = preload("res://ui/research_page.gd")
const MarketPage = preload("res://ui/market_page.gd")
const LodePage = preload("res://ui/lode_page.gd")
const Lodes = preload("res://domains/mining/lodes.gd")
const GuardianPanel = preload("res://ui/guardian_panel.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
const SkillPage = preload("res://ui/skill_page.gd")
const AutomataPage = preload("res://ui/automata_page.gd")
const Screens = preload("res://domains/screens.gd")
const Unlocks = preload("res://domains/unlocks.gd")
const StatisticsPage = preload("res://ui/statistics_page.gd")
const NavBar = preload("res://ui/nav_bar.gd")
const MenuPage = preload("res://ui/menu_page.gd")
var nav_bar: NavBar
var menu_page: MenuPage
var forge_page: ForgePage
var geode_page: GeodePage
var reforge_page: ReforgePage
var research_page: ResearchPage
var market_page: MarketPage
var statistics_page: StatisticsPage
var skill_page: SkillPage
var automata_page: AutomataPage
var chip_titles: Dictionary = {}
var chip_icons: Dictionary = {}
var tabs: TabContainer
var cache_meter: ChestMeter
var coffer_meter: ChestMeter
var geode_meter: ChestMeter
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
const SLOT = "user://excavation_save.json"
# Newest first. Read once when there is no newer save, and never written, so older
# builds keep their own.
const LEGACY_SLOTS: Array[String] = ["user://excavation_v6.json", "user://excavation_v5.json", "user://excavation_v4.json", "user://excavation_v3.json", "user://excavation.json"]
var codec = Save.new()
var suspended: bool = false
var skip_resume_delta: bool = false
var save_elapsed: float = 0.0
# Screens read this and change it through _do().
var session = Session.new():
	set(value):
		session = value
		if game != null:
			game.session = value
var game
var mine_floor: MineFloor
var lode_page: LodePage
var keg_button: Button
var lodes_seen: int = 0 # Lode held at the last redraw.
var guardian_panel: GuardianPanel
var guardians_seen: int = 0 # Beaten ones already announced.
var status: Label
var can_save: bool = true # False when a file in the slot must not be written over.
var save_notice: String = ""
var guide_panel: VBoxContainer
var guide_title: Label
var guide_hint: Label
var guide_go: Button
var guide_toggle: Button
var notice_button: Button
var refine_button: Button
var feed_toggle: CheckButton
var forge_status: Label
var forge_menu: String = "Upgrades"
var menu_buttons: Dictionary = {}
var buy_mode: Button
var shop: Dictionary = {}
var level_bar: ProgressBar
var level_label: Label
var floor_button: Button
var accumulator: float = 0.0
# Testing aid: speeds up the game clock. Never saved and no effect on offline time.
const DEV_SPEED: int = 10
var dev_speed: int = 1
var dev_button: Button

func _ready() -> void:
	var opened: Dictionary = codec.open_slots(SLOT, LEGACY_SLOTS, int(Time.get_unix_time_from_system()))
	can_save = opened.can_save
	save_notice = opened.notice
	var loaded: Dictionary = opened.loaded
	if not loaded.is_empty():
		session = loaded.session
		guardians_seen = session.guardians.beaten
		codec.catch_up(session,loaded.saved_at,int(Time.get_unix_time_from_system()))
		lodes_seen = session.lodes.held # Lode mined while away is no single find.
	game = Game.new(session)
	# Picked once and saved, so each player gets their own Heirloom unlock order.
	if session.heirloom_seed == 0:
		game.act("seed_heirlooms", {"seed": randi_range(1, Heirlooms.SEED_MAX)})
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
	if OS.is_debug_build():
		dev_button = _button(header, "Developer ×%d speed" % DEV_SPEED, func(): pass)
		dev_button.size_flags_horizontal = Control.SIZE_SHRINK_END
		dev_button.add_theme_font_size_override("font_size", 13)
		dev_button.toggle_mode = true
		dev_button.toggled.connect(func(on: bool):
			dev_speed = DEV_SPEED if on else 1
			mine_floor.time_scale = dev_speed)
	if save_notice != "":
		notice_button = _button(root, save_notice + "  Tap to hide.", func(): notice_button.hide())
		notice_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_build_guide(root)
	var resources := _row(root)
	for entry in [["ore", "Ore"], ["bar", "Bars"], ["mark", "Marks"], ["damage", "Damage"]]:
		_chip(resources, entry[0], entry[1])
	tabs = TabContainer.new()
	tabs.tabs_visible = false
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(tabs)
	_build_excavation(_tab(tabs, "Excavation"))
	_build_bastion(_tab(tabs, "Bastion"))
	forge_page = ForgePage.new()
	_tab(tabs, "Forge").add_child(forge_page)
	forge_page.make_requested.connect(func(alloy: int, limit: int): _do("make_alloy", {"alloy": alloy, "limit": limit}))
	market_page = MarketPage.new()
	_tab(tabs, "Market").add_child(market_page)
	market_page.sell_requested.connect(func(tier: int, percent: int): _do("sell_ore", {"tier": tier, "percent": percent}))
	market_page.gear_requested.connect(func(id: String): _do("buy_gear", {"id": id}))
	market_page.contract_requested.connect(func(): _do("fill_contract"))
	research_page = ResearchPage.new()
	_tab(tabs, "Research").add_child(research_page)
	research_page.start_requested.connect(func(id: String): _do("start_research", {"id": id}))
	research_page.cancel_requested.connect(func(id: String): _do("cancel_research", {"id": id}))
	automata_page = AutomataPage.new()
	_tab(tabs, "Automatons").add_child(automata_page)
	automata_page.automaton_requested.connect(func(): _do("buy_automaton"))
	automata_page.upgrade_requested.connect(func(id: String): _do("upgrade_automata", {"id": id}))
	automata_page.shell_requested.connect(func(id: String): _do("buy_shell", {"id": id}))
	automata_page.wear_requested.connect(func(unit: int, id: String): _do("wear_shell", {"unit": unit, "id": id}))
	skill_page = SkillPage.new()
	_tab(tabs, "Skills").add_child(skill_page)
	skill_page.buy_requested.connect(func(id: String): _do("buy_skill", {"id": id}))
	geode_page = GeodePage.new()
	_tab(tabs, "Geodes").add_child(geode_page)
	geode_page.open_requested.connect(_open_geode)
	lode_page = LodePage.new()
	_tab(tabs, "Lode").add_child(lode_page)
	lode_page.upgrade_requested.connect(func(id: String): _do("buy_lode_upgrade", {"id": id}))
	reforge_page = ReforgePage.new()
	_tab(tabs, "Reforge").add_child(reforge_page)
	reforge_page.reforge_requested.connect(func(revision: String): _do("reforge", {"revision": revision}))
	reforge_page.unlock_requested.connect(_unlock_heirloom)
	reforge_page.upgrade_requested.connect(func(id: String): _do("upgrade_heirloom", {"id": id}))
	reforge_page.bench_requested.connect(func(id: String): _do("buy_bench", {"id": id}))
	reforge_page.auto_requested.connect(func(on: bool, floor_number: int, minutes: int): _do("set_auto_reforge", {"on": on, "floor": floor_number, "minutes": minutes}))
	statistics_page = StatisticsPage.new()
	_tab(tabs, "Statistics").add_child(statistics_page)
	menu_page = MenuPage.new()
	_tab(tabs, "Main menu").add_child(menu_page)
	_build_navigation(root)

func _build_guide(parent: Control) -> void:
	guide_panel = _column(parent)
	var row := _row(guide_panel)
	guide_title = Label.new()
	guide_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guide_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(guide_title)
	guide_go = _button(row, "", _guide_action)
	guide_toggle = _button(row, "", _toggle_guide)
	for button in [guide_go, guide_toggle]:
		button.size_flags_horizontal = Control.SIZE_SHRINK_END
	guide_hint = Label.new()
	guide_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide_panel.add_child(guide_hint)

func _toggle_guide() -> void:
	_do("set_guide_paused", {"on": not session.guide.paused})

func _guide_action() -> void:
	var guide = session.guide
	var target: String = guide.destination(session)
	if guide.step == guide.PREVIEW and tabs.get_tab_title(tabs.current_tab) == target:
		_do("finish_guide")
	else:
		for i in range(tabs.get_tab_count()):
			if tabs.get_tab_title(i) == target:
				tabs.current_tab = i
				break
	_refresh_guide()

func _refresh_guide() -> void:
	var guide = session.guide
	if guide.update(session):
		_save()
	guide_panel.visible = guide.step < guide.DONE
	if not guide_panel.visible:
		return
	guide_hint.visible = not guide.paused
	guide_go.visible = false
	guide_toggle.text = "Resume guide" if guide.paused else "Skip guide"
	if guide.paused:
		guide_title.text = "First 15 minutes"
		return
	var target: String = guide.destination(session)
	var on_target: bool = tabs.get_tab_title(tabs.current_tab) == target
	guide_go.visible = not on_target or guide.step == guide.PREVIEW
	guide_go.text = "Finish guide" if on_target else "Open " + target
	guide_title.text = "First 15 min · %s min · %s" % [guide.MINUTES[guide.step], guide.TITLES[guide.step]]
	guide_hint.text = guide.instruction(session)

# Screen pages come first, in the order of Screens.IDS, and the main menu last.
func _build_navigation(parent: Control) -> void:
	nav_bar = NavBar.new()
	parent.add_child(nav_bar)
	nav_bar.screen_requested.connect(_open_screen)
	nav_bar.menu_requested.connect(func(): tabs.current_tab = Screens.IDS.size())
	menu_page.screen_requested.connect(_open_screen)
	menu_page.pins_requested.connect(func(ids: Array): _do("set_pins", {"ids": ids}))
	tabs.tab_changed.connect(func(_index: int):
		reforge_page.disarm()
		menu_page.set_editing(false)
		_refresh_navigation())

func _open_screen(id: String) -> void:
	if not Unlocks.open(session, id):
		return
	tabs.current_tab = Screens.IDS.find(id)

# The id of the screen being shown, or "" on the main menu.
func _current_screen() -> String:
	return Screens.IDS[tabs.current_tab] if tabs.current_tab < Screens.IDS.size() else ""

func _refresh_navigation() -> void:
	nav_bar.show_state(session, _current_screen())
	menu_page.show_state(session)

func _build_excavation(page: VBoxContainer) -> void:
	mine_floor = MineFloor.new()
	mine_floor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mine_floor.strike_requested.connect(_strike)
	page.add_child(mine_floor)
	_build_meters(mine_floor)
	_build_floor_controls(mine_floor)
	_build_guardian(mine_floor)
	var forge := _column(_panel(page))
	_build_level(forge)
	var crafting := _row(forge)
	refine_button = _button(crafting, "", func(): _do("refine_all"))
	keg_button = _button(crafting, "", func(): _do("throw_keg"))
	keg_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	keg_button.custom_minimum_size.x = 150
	keg_button.tooltip_text = "Blast keg: hits every rock on the floor"
	feed_toggle = CheckButton.new()
	feed_toggle.text = "Auto-feed"
	feed_toggle.toggled.connect(func(enabled: bool): _do("set_auto_refine", {"on": enabled}))
	crafting.add_child(feed_toggle)
	forge_status = Label.new()
	forge_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	forge_status.add_theme_font_size_override("font_size", 14)
	forge.add_child(forge_status)
	_build_shop(forge)
	research_button = _button(forge, "", func(): _do("research_auto_mine"))
	sigil_label = Label.new()
	sigil_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sigil_label.add_theme_font_size_override("font_size", 14)
	forge.add_child(sigil_label)

# The player level, with the XP towards the next one written over the bar.
func _build_level(parent: Control) -> void:
	level_bar = _bar(parent)
	level_bar.custom_minimum_size.y = 18
	level_label = Label.new()
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	level_label.add_theme_font_size_override("font_size", 13)
	level_label.add_theme_constant_override("outline_size", 4)
	level_label.add_theme_color_override("font_outline_color", Palette.NAVY)
	level_label.clip_text = true
	level_bar.add_child(level_label)
	level_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _refresh_level() -> void:
	var level: int = session.player_level()
	if level >= PlayerLevel.MAX_LEVEL:
		level_bar.value = level_bar.max_value
		level_label.text = "Level %d  ·  Top level" % level
		return
	var into: int = session.xp - PlayerLevel.total_for(level)
	var need: int = PlayerLevel.cost(level)
	level_bar.value = 100.0 * into / (need * PlayerLevel.POINT)
	var words := "Level %d  ·  %d / %d XP" % [level, into / PlayerLevel.POINT, need]
	var next: String = Upgrades.next_unlock(level)
	if next != "":
		words += "  ·  %s at level %d" % [Upgrades.TRACKS[next].title, Upgrades.unlock_level(next)]
	level_label.text = words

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
	var cards := _row(parent)
	for id in Upgrades.TRACKS:
		var card := _column(cards)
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
	_do("buy_upgrade", {"id": id, "limit": _buy_limit()})

func _effect_text(id: String) -> String:
	match id:
		"pickaxe": return "%d damage" % session.strike_damage()
		"drill": return "%.1f hits/s" % (20.0 / session.strike_interval())
		"prospect", "seams": return "+%d%% ore" % (10 * session.level(id))
		"edge": return "+%d%% damage" % (10 * session.level(id))
		"study": return "+%d%% XP" % (10 * session.level(id))
		"grease": return "+%d%% automaton damage" % (10 * session.level(id))
		"salvage": return "+%d%% Cogs" % (10 * session.level(id))
		"bellows": return "%.1f s per batch" % (session.refinery.duration / 20.0)
	return "Refines alone"

func _refresh_shop() -> void:
	buy_mode.text = "Buy max" if buy_mode.button_pressed else "Buy ×1"
	for id in shop:
		var card: Dictionary = shop[id]
		var track: Dictionary = Upgrades.TRACKS[id]
		var level: int = session.level(id)
		var cap: int = session.cap(id)
		var waiting: bool = session.player_level() < Upgrades.unlock_level(id)
		card.title.text = track.title
		card.level.text = "Locked" if cap == 0 and level == 0 else "Level %d / %d" % [level, maxi(level, cap)]
		card.card.modulate.a = 0.55 if waiting and level == 0 else 1.0
		card.effect.text = _effect_text(id)
		var deal: Dictionary = session.plan(id, _buy_limit())
		var button: Button = card.button
		button.disabled = deal.count == 0
		if level >= track.max:
			button.text = "Maxed"
		elif id == "drill" and not session.automation_unlocked:
			button.text = "Needs Auto"
		elif waiting:
			button.text = "Player level %d" % Upgrades.unlock_level(id)
		elif id == "feeder" and cap == 0:
			button.text = "Floor %d" % Upgrades.FEEDER_FLOOR
		elif level >= cap:
			button.text = "Go deeper"
		elif deal.count > 1:
			button.text = "+%d levels" % deal.count
		else:
			var price := Upgrades.cost(id, level)
			button.text = "%d/%d %s" % [mini(session.refinery.stock[price.item], price.amount), price.amount, Materials.short_name(price.item)]
		button.tooltip_text = _cost_hint(id, level, deal)

func _cost_hint(id: String, level: int, deal: Dictionary) -> String:
	if level >= Upgrades.TRACKS[id].max:
		return ""
	var costs: Dictionary = deal.cost
	if deal.count == 0:
		var price := Upgrades.cost(id, level)
		costs = {price.item: price.amount}
	var lines: Array[String] = []
	for item in costs:
		var line := "%d %s (you have %d)" % [costs[item], Materials.item_name(item, costs[item]), session.refinery.stock[item]]
		if item >= Materials.BARS:
			var parts: Array = Materials.ALLOYS[item - Materials.BARS].parts
			line += ": made on the Forge tab from %s and %s bars" % [Materials.ORES[parts[0]], Materials.ORES[parts[1]]]
		else:
			line += ": mined from floor %d" % Materials.first_floor(item)
		lines.append(line)
	return "\n".join(lines)

func _refresh_forge() -> void:
	var refinery = session.refinery
	var room: int = refinery.room(session.mining.ores)
	refine_button.text = "Refine all (+%d %s)" % [room, "bar" if room == 1 else "bars"] if room > 0 else "Refine (%d ore per bar)" % refinery.cost
	refine_button.disabled = room == 0
	feed_toggle.visible = session.levels.feeder > 0
	feed_toggle.set_pressed_no_signal(session.auto_refine)
	var batch: int = refinery.batch_size()
	forge_status.text = "Forge idle" if refinery.remaining == 0 else "Refining %d %s: %.1f s" % [batch, "bar" if batch == 1 else "bars", refinery.remaining / 20.0]

func _build_meters(parent: Control) -> void:
	var meters := _column(parent)
	meters.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	meters.grow_vertical = Control.GROW_DIRECTION_BOTH
	meters.offset_left = 20
	meters.offset_right = 20
	meters.add_theme_constant_override("separation", 6)
	cache_meter = ChestMeter.new("chest.cache", "Cache", Palette.AMBER)
	cache_meter.tooltip_text = "Salvage Cache: supplies, one per 20 rocks"
	cache_meter.pressed.connect(_open_cache)
	meters.add_child(cache_meter)
	coffer_meter = ChestMeter.new("chest.coffer", "Coffer", Palette.VIOLET)
	coffer_meter.tooltip_text = "Sigil Coffer: 1 skill point. The first 9 also raise a sigil."
	coffer_meter.pressed.connect(_open_coffer)
	meters.add_child(coffer_meter)
	geode_meter = ChestMeter.new("chest.geode", "Geode", Palette.TEAL)
	geode_meter.tooltip_text = "Geodes: found by chance in broken rocks. Tap to see the odds."
	geode_meter.always_open = true
	geode_meter.disabled = false
	geode_meter.pressed.connect(_open_screen.bind("geodes"))
	meters.add_child(geode_meter)

# Floating column on the right: floor movement above the automation switch.
func _build_floor_controls(parent: Control) -> void:
	var controls := _column(parent)
	controls.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	controls.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	controls.grow_vertical = Control.GROW_DIRECTION_BOTH
	controls.offset_right = -18
	controls.offset_left = -18
	previous_button = _floor_control(controls, "▲", "Previous floor (stays there)", func(): _do("previous_floor"))
	floor_button = _floor_control(controls, "▼", "Next floor", func(): _do("next_floor"))
	repeat_button = _floor_control(controls, "Repeat", "Stay on this floor; off moves deeper when cleared", func(): pass)
	repeat_button.toggle_mode = true
	repeat_button.toggled.connect(func(enabled: bool): _do("set_repeat", {"on": enabled}))
	repeat_button.add_theme_font_size_override("font_size", 13)
	auto = _floor_control(controls, "Auto", "Automatic mining", func(): pass)
	auto.toggle_mode = true
	auto.button_pressed = session.auto_enabled
	auto.toggled.connect(func(enabled: bool): _do("set_auto_mine", {"on": enabled}))

# The marked rocks, the keg button and the Lode screen. Richer finds are called out.
func _refresh_lodes() -> void:
	mine_floor.show_lodes(session.lode_grades())
	if not session.kegs_open():
		keg_button.text = "Kegs: floor %d" % session.kegs.UNLOCK_FLOOR
	else:
		keg_button.text = "Blast keg %d/%d" % [session.kegs.stored, session.kegs.capacity(session.lodes)]
	keg_button.disabled = not session.can_throw_keg()
	var gained: int = session.lodes.held - lodes_seen
	if gained >= Lodes.GRADES[1].yield:
		mine_floor.announce("Rich find: +%d Lode" % gained)
	lodes_seen = session.lodes.held
	lode_page.show_state(session)

# Floating along the bottom of the mine floor, between the two columns.
const GUARDIAN_GAP: float = 4.0
func _build_guardian(parent: Control) -> void:
	guardian_panel = GuardianPanel.new()
	guardian_panel.visible = false
	guardian_panel.challenge_requested.connect(func(): _do("challenge_guardian"))
	parent.add_child(guardian_panel)
	guardian_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	guardian_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	guardian_panel.offset_left = MineFloor.WALL + MineFloor.LEFT_LANE
	guardian_panel.offset_right = -(MineFloor.WALL + MineFloor.RIGHT_LANE)
	guardian_panel.offset_top = -GUARDIAN_GAP
	guardian_panel.offset_bottom = -GUARDIAN_GAP

func _refresh_guardian() -> void:
	guardian_panel.show_state(session)
	# The rocks already stop a wall's width above the bottom edge.
	var covered: float = guardian_panel.get_combined_minimum_size().y + GUARDIAN_GAP - MineFloor.WALL
	mine_floor.bottom_lane = maxf(0.0, covered) if guardian_panel.visible else 0.0
	if session.guardians.beaten > guardians_seen:
		var index: int = session.guardians.beaten - 1
		var reward: Dictionary = Guardians.reward(index)
		mine_floor.announce("Floor %d guardian beaten: +%d %s, +%d Cogs" % [Guardians.floor_of(index), reward.bars, Materials.item_name(reward.item, reward.bars), session.guardian_cogs(index)])
	guardians_seen = session.guardians.beaten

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
	tier_down = _small_button(tiers, "◀", "Lower tier", func(): _do("select_tier", {"tier": session.bastion.tier - 1}))
	tier_label = Label.new()
	tier_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tier_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tier_label.add_theme_font_size_override("font_size", 14)
	tiers.add_child(tier_label)
	tier_up = _small_button(tiers, "▶", "Higher tier", func(): _do("select_tier", {"tier": session.bastion.tier + 1}))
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
	defense_upgrade = _button(forge, "", func(): _do("raise_power"))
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
	var buy := _button(card, "", func(): _do("upgrade_defense", {"stat": stat}))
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
	_do("retire_run" if session.bastion.running else "start_run")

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

# A page scrolls when it is short of room, for example while the guide is open, so
# that it can never push the bottom bar off the screen.
func _tab(tabs: TabContainer, title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var page := _column(scroll)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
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
	var icon := Icon.new("icon." + key)
	row.add_child(icon)
	chip_icons[key] = icon
	var text_column := VBoxContainer.new()
	text_column.add_theme_constant_override("separation", 0)
	row.add_child(text_column)
	var caption := Label.new()
	caption.text = title
	caption.add_theme_font_size_override("font_size", 12)
	caption.add_theme_color_override("font_color", Palette.TEXT_DIM)
	text_column.add_child(caption)
	chip_titles[key] = caption
	var value := Label.new()
	text_column.add_child(value)
	values[key] = value

func _open_cache() -> void:
	var result := _do("open_cache")
	if result.ok:
		var supply: Array = result.value
		var tier := Materials.tier_of(session.mining.deepest)
		var names := {"ore": Materials.ORES[tier] + " ore", "bars": Materials.item_name(tier, supply[1]), "marks": "Marks"}
		mine_floor.announce("Salvage Cache: +%d %s" % [supply[1], names[supply[0]]])

func _open_coffer() -> void:
	var result := _do("open_coffer")
	if not result.ok:
		return
	var sigil: String = result.value
	if sigil == "point":
		mine_floor.announce("Sigil Coffer: +1 skill point")
	else:
		mine_floor.announce("Sigil Coffer: %s sigil, rank %d  ·  +1 skill point" % [sigil.capitalize(), session.chests.rank(sigil)])

func _open_geode() -> void:
	var result := _do("open_geode")
	if result.ok:
		var inside: Array = result.value
		geode_page.announce("%s geode: +%s" % [session.geodes.GRADES[inside[0]].title, GeodePage.reward_text(session, inside[1], inside[2])])

# Runs a player action, saves if the action asks for it, and redraws.
func _do(action: String, args: Dictionary = {}) -> Dictionary:
	var result: Dictionary = game.act(action, args)
	if result.save:
		_save()
	_refresh()
	return result

func _strike(index: int) -> void:
	_do("strike", {"index": index})

func _process(delta: float) -> void:
	if suspended:
		return
	if skip_resume_delta:
		skip_resume_delta = false
		return
	save_elapsed += delta
	if save_elapsed >= 30.0:
		save_elapsed = 0.0
		_save()
	accumulator += delta * dev_speed
	var ticks := mini(1200,int(accumulator * 20.0))
	if ticks > 0:
		accumulator -= ticks / 20.0
		_advance(ticks)

# Runs the clock. An automatic Reforge is saved at once and called out.
func _advance(ticks: int) -> void:
	var temper: int = session.temper
	if game.step(ticks, speed).get("save", false):
		_save()
		mine_floor.announce("Automatic Reforge: +%d Temper" % (session.temper - temper))
	_refresh()

func _refresh() -> void:
	_refresh_guide()
	_refresh_navigation()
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
	var title := "" if dev_button != null else "AETHERFORGE  ·  " # The developer button needs the room.
	status.text = title + "Hollow %d  ·  %.1f ore per rock" % [session.mining.floor_number, session.mining.ore_percent / 100.0]
	# The first two chips follow the material of the floor being mined.
	var tier: int = session.mining.tier()
	chip_titles.ore.text = Materials.ORES[tier] + " ore"
	chip_titles.bar.text = Materials.ORES[tier] + " bars"
	for key in ["ore", "bar"]:
		chip_icons[key].set_accent(Palette.ORES[tier])
	values.ore.text = str(session.mining.ores[tier])
	values.bar.text = str(session.refinery.stock[tier])
	forge_page.show_state(session)
	geode_meter.show_state(session.geodes.dry / float(session.geodes.FIND_LIMIT), session.geodes.waiting())
	geode_page.show_state(session)
	reforge_page.show_state(session)
	skill_page.show_state(session)
	automata_page.show_state(session)
	statistics_page.show_state(session)
	research_page.show_state(session)
	market_page.show_state(session)
	values.mark.text = str(session.bastion.marks)
	values.damage.text = str(session.strike_damage())
	mine_floor.show_state(session.mining.nodes, session.mining.node_health(), session.mining.floor_number)
	mine_floor.show_automata(session.automata.worn, session.automata.targets, session.automata.swings)
	_refresh_lodes()
	_refresh_guardian()
	_refresh_level()
	_refresh_forge()
	_refresh_shop()
	floor_button.disabled = not session.mining.can_descend()

func _unlock_heirloom() -> void:
	var result := _do("unlock_heirloom")
	if result.ok:
		reforge_page.announce(result.value)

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
		reward = "wave %d: %d %s" % [goal[0], goal[2] * bastion.tier, Materials.item_name(0, goal[2] * bastion.tier) if goal[1] == "bars" else "Marks"]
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
	power_value.text = "Power %d / %d\n+%d%% damage" % [bastion.power, session.POWER_MAX, 10 * (bastion.power + bastion.ward - 1)]
	if bastion.ward > 0:
		power_value.text += " (%d sigil)" % bastion.ward
	defense_upgrade.text = "Maxed" if bastion.power >= session.POWER_MAX else "%d %s" % [session.POWER_BARS, Materials.item_name(0, session.POWER_BARS)]
	defense_upgrade.disabled = not session.can_raise_power()
	defense_start.text = "Retire (keeps earnings)" if running else "Start tier %d run" % bastion.tier
	bastion_view.show_state(bastion)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.VOID)
	# Static faint star field behind the interface.
	for i in range(60):
		var at := Vector2(Shapes.noise(1, i) * size.x, Shapes.noise(2, i) * size.y)
		draw_circle(at, 1.0 + Shapes.noise(3, i), Color(Palette.VIOLET, 0.25))

func _save() -> void:
	if not can_save:
		return
	if not codec.save_slot(SLOT,session,int(Time.get_unix_time_from_system())):
		push_warning("Excavation save failed")

func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_APPLICATION_PAUSED and not suspended:
		suspended = true
		codec.accounted_until = maxi(codec.accounted_until, int(Time.get_unix_time_from_system()))
		_save()
	elif what == NOTIFICATION_APPLICATION_RESUMED and suspended:
		suspended = false
		skip_resume_delta = true
		codec.catch_up(session, codec.accounted_until, int(Time.get_unix_time_from_system()))
		lodes_seen = session.lodes.held
		_save()
		_refresh()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and not suspended:
		_save()
