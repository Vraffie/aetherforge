extends Control
const Design = preload("res://ui/design.gd")
const Session = preload("res://domains/excavation_session.gd")
const Game = preload("res://simulation/game.gd")
const Save = preload("res://persistence/excavation_save.gd")
const ForgeBackdrop = preload("res://art/forge_backdrop.gd")
const Palette = preload("res://art/palette.gd")
const ArtTheme = preload("res://art/theme.gd")
const Icon = preload("res://art/icon.gd")
const MineFloor = preload("res://art/mine_floor.gd")
const BastionView = preload("res://art/bastion_view.gd")
const ChestMeter = preload("res://art/chest_meter.gd")
const Swing = preload("res://domains/mining/swing.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const Materials = preload("res://content/materials.gd")
const ForgePage = preload("res://ui/forge_page.gd")
const GeodePage = preload("res://ui/geode_page.gd")
const VenturePage = preload("res://ui/venture_page.gd")
const TacticsPage = preload("res://ui/tactics_page.gd")
const Ventures = preload("res://content/ventures.gd")
const Openings = preload("res://ui/openings.gd")
const ReforgePage = preload("res://ui/reforge_page.gd")
const ResearchPage = preload("res://ui/research_page.gd")
const MarketPage = preload("res://ui/market_page.gd")
const LodePage = preload("res://ui/lode_page.gd")
const VeinsPage = preload("res://ui/veins_page.gd")
const Veins = preload("res://content/veins.gd")
const GuardianPanel = preload("res://ui/guardian_panel.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const Ladder = preload("res://domains/mining/ladder.gd")
const GuardiansPage = preload("res://ui/guardians_page.gd")
const GuardianScreen = preload("res://ui/guardian_screen.gd")
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
const SkillPage = preload("res://ui/skill_page.gd")
const AutomataPage = preload("res://ui/automata_page.gd")
const Screens = preload("res://domains/screens.gd")
const Unlocks = preload("res://domains/unlocks.gd")
const StatisticsPage = preload("res://ui/statistics_page.gd")
const EffigyPage = preload("res://ui/effigy_page.gd")
const RegionsPage = preload("res://ui/regions_page.gd")
const RegionGates = preload("res://content/region_gates.gd")
const NavBar = preload("res://ui/nav_bar.gd")
const MenuPage = preload("res://ui/menu_page.gd")
const SettingsPage = preload("res://ui/settings_page.gd")
const Preferences = preload("res://persistence/preferences.gd")
const Fx = preload("res://art/fx.gd")
var page_context: Label
var working_note: Label # Meals and tonics that matter on the screen being shown.
var resource_strip: GridContainer
var resource_panels: Dictionary = {}
var shell_margin: MarginContainer
var mining_footer: VBoxContainer
var upgrades_archive: Button
var show_future_upgrades: bool = false
var shop_hint: Label
var equipment_toggle: Button
var shop_panel: VBoxContainer
var mine_toolbar: VBoxContainer
var meter_controls: BoxContainer
var floor_controls: BoxContainer
var bastion_grid: GridContainer
var buy_amount: int = 1 # Levels a Bastion upgrade button buys: 1, 10, or 0 for as many as can be paid.
var amount_buttons: Dictionary = {}
var compact: bool = false
var nav_bar: NavBar
var menu_page: MenuPage
var forge_page: ForgePage
var geode_page: GeodePage
var venture_pages: Dictionary = {} # Screen id to the page the engine fills.
var reforge_page: ReforgePage
var research_page: ResearchPage
var market_page: MarketPage
var statistics_page: StatisticsPage
var effigy_page: EffigyPage
var regions_page: RegionsPage
var skill_page: SkillPage
var automata_page: AutomataPage
var chip_titles: Dictionary = {}
var chip_icons: Dictionary = {}
var tabs: TabContainer
var cache_meter: ChestMeter
var coffer_meter: ChestMeter
var geode_meter: ChestMeter
var open_all_button: Button
var open_all_result: Label
var sigil_label: Label
var core_label: Label
var core_bar: ProgressBar
var wave_label: Label
var wave_bar: ProgressBar
var power_value: Label
var category: String = "Attack"
var tier_label: Label
var tier_down: Button
var tier_up: Button
const CINDER_NAMES := {"tempo": "Tempo ×8", "skips": "Wave skips", "headstart": "Head start"}
var speed_button: Button
var skip_button: Button
var cinder_label: Label
var cinder_buttons: Dictionary = {}
var category_buttons: Dictionary = {}
var cards: Dictionary = {}
var bastion_view: BastionView
var settings_page: SettingsPage
var values: Dictionary = {}
var auto: Button
var research_button: Button
var repeat_button: Button
var previous_button: Button
var defense_status: Label
var defense_start: Button
var retire_button: Button
var run_note: Label
var report_note: Label
var recovery_panel: Control # Shown instead of the game until the player has chosen.
var defense_upgrade: Button
const SLOT = "user://excavation_save.json"
# Newest first. Read once when there is no newer save, and never written, so older
# builds keep their own.
const LEGACY_SLOTS: Array[String] = ["user://excavation_v6.json", "user://excavation_v5.json", "user://excavation_v4.json", "user://excavation_v3.json", "user://excavation.json"]
var codec = Save.new()
var suspended: bool = false
var skip_resume_delta: bool = false
var save_elapsed: float = 0.0
var _playing: bool = false # True while the running clock redraws the screen.
var _since_refresh: float = 1.0 # Seconds since the whole screen was last brought up to date.
var _hidden_age: float = 1.0 # Seconds since pages out of sight were last brought up to date.
var save_failed: bool = false
var saved_ms: int = -1 # When the last save of this session was made.
var save_retry: Button
# Screens read this and change it through _do().
var session = Session.new():
	set(value):
		session = value
		if game != null:
			game.session = value
var game
var mine_floor: MineFloor
var lode_page: LodePage
var veins_page: VeinsPage
var keg_button: Button
var lodes_seen: int = 0 # Lode held at the last redraw.
var guardians_page: GuardiansPage
var guardian_panel: GuardianPanel
var guardian_screen: GuardianScreen
var guardians_seen: int = 0 # Guardian fights won and already announced.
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
const RunCodec = preload("res://domains/bastion/run_codec.gd")
const DEV_SPEED: int = 10
var dev_speed: int = 1
var dev_button: Button
const CatchUpView = preload("res://ui/catch_up_view.gd")
const AwayView = preload("res://ui/away_view.gd")
const MineBalance = preload("res://content/balance/mine.gd")
const DropBalance = preload("res://content/balance/drops.gd")
const UpgradeBalance = preload("res://content/balance/upgrades.gd")
# Longer times away are worked through over several frames, with progress shown.
const STEPPED_SECONDS: int = 900
const STEP_TICKS: int = 100
const FRAME_MS: int = 30
var catching: Dictionary = {} # While stepping: {job, view, then, again}.
var away_before: Dictionary = {} # What the player held before the time away, for the report.
var away_total: Dictionary = {} # Time away, counted and credited, summed over the catch-up jobs.

func _ready() -> void:
	var opened: Dictionary = codec.open_slots(SLOT, LEGACY_SLOTS, int(Time.get_unix_time_from_system()))
	if opened.has("recovery"):
		_ask_recovery(opened.recovery)
	else:
		_start(opened)

func _start(opened: Dictionary) -> void:
	can_save = opened.can_save
	save_notice = opened.notice
	var loaded: Dictionary = opened.loaded
	if not loaded.is_empty():
		session = loaded.session
		guardians_seen = session.guardians.wins()
		_credit_away(loaded.saved_at, _finish_start)
	else:
		_finish_start()

func _finish_start() -> void:
	game = Game.new(session)
	# Picked once and saved, so each player gets their own Heirloom unlock order.
	if session.prestige.heirloom_seed() == 0:
		game.act("seed_heirlooms", {"seed": randi_range(1, Heirlooms.SEED_MAX)})
	_build_ui()
	_refresh()

# Credits the time since `since`, then calls `then`.
func _credit_away(since: int, then: Callable) -> void:
	var job: Dictionary = codec.start_catch_up(session, since, int(Time.get_unix_time_from_system()))
	if away_before.is_empty():
		away_before = AwayView.snapshot(session)
	AwayView.add_job(away_total, job)
	if job.seconds <= STEPPED_SECONDS:
		codec.step_catch_up(session, job, job.left)
		_after_away(then)
		return
	var view := CatchUpView.new()
	add_child(view)
	view.show_job(job)
	catching = {"job": job, "view": view, "then": then, "again": false}

func _step_away() -> void:
	var until: int = Time.get_ticks_msec() + FRAME_MS
	var done := false
	while not done and Time.get_ticks_msec() < until:
		done = codec.step_catch_up(session, catching.job, STEP_TICKS)
	catching.view.show_job(catching.job)
	if not done:
		return
	var finished: Dictionary = catching
	catching = {}
	finished.view.queue_free()
	skip_resume_delta = true
	# Left in the background partway through: that time is still owed.
	if finished.again:
		_credit_away(codec.accounted_until(), finished.then)
	else:
		_after_away(finished.then)

func _after_away(then: Callable) -> void:
	lodes_seen = session.lodes.count("held") # Lode mined while away is no single find.
	session.veins.take_news()
	then.call()
	_report_away()

# Lists everything the time away added, once the game is on screen again.
func _report_away() -> void:
	var lines: Array[String] = AwayView.gains(away_before, AwayView.snapshot(session))
	var total: Dictionary = away_total
	away_before = {}
	away_total = {}
	if int(total.get("seconds", 0)) >= AwayView.MIN_SECONDS and not lines.is_empty():
		add_child(AwayView.new(total, lines))

# Nothing runs and nothing is written until the player has chosen.
func _ask_recovery(recovery: Dictionary) -> void:
	theme = ArtTheme.build()
	var margin := MarginContainer.new()
	recovery_panel = margin
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	var page := Design.stack(margin)
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	Design.line(page, "Your Bastion run could not be loaded", "title")
	if recovery.problem == RunCodec.UNSUPPORTED:
		Design.line(page, "It was saved under run rules this version of the game does not have.")
	else:
		Design.line(page, "That part of your save is damaged.")
	if recovery.backup >= 0:
		Design.line(page, "Load an earlier save: everything goes back to how it was then.", "detail")
		Design.button(page, "Load the earlier save", _recover.bind(recovery, true), "PrimaryButton")
	Design.line(page, "Continue without the run: the rest of your latest save is kept. The run and its unspent Charge are lost; Marks and milestones already earned stay.", "detail")
	Design.button(page, "Continue without the run", _recover.bind(recovery, false))
	Design.line(page, "The file that could not be loaded is kept under a new name.", "detail")

func _recover(recovery: Dictionary, use_backup: bool) -> void:
	var opened: Dictionary = codec.recover(SLOT, recovery, use_backup, int(Time.get_unix_time_from_system()))
	if opened.is_empty():
		return
	recovery_panel.queue_free()
	recovery_panel = null
	_start(opened)

func _build_ui() -> void:
	theme = ArtTheme.build()
	shell_margin = MarginContainer.new()
	add_child(shell_margin)
	shell_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		shell_margin.add_theme_constant_override("margin_" + side, 16)
	var root := _column(shell_margin)
	root.add_theme_constant_override("separation", 8)
	var header := _row(root)
	var identity := _column(header)
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation", 0)
	var brand := Design.line(identity, "AETHERFORGE  /  THE HOLLOW", "detail")
	brand.add_theme_font_size_override("font_size", 12)
	status = Design.line(identity, "Excavation", "title")
	page_context = Design.line(identity, "", "detail")
	working_note = Design.line(identity, "", "detail")
	working_note.add_theme_color_override("font_color", Palette.TEAL)
	working_note.hide()
	if save_notice != "":
		notice_button = _button(root, save_notice + "  Tap to hide.", func(): notice_button.hide())
		notice_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	save_retry = _button(root, "Save failed. Tap to try again.", _save)
	save_retry.hide()
	resource_strip = GridContainer.new()
	resource_strip.columns = 4
	resource_strip.add_theme_constant_override("h_separation", 4)
	root.add_child(resource_strip)
	for entry in [["ore", "Ore"], ["bar", "Bars"], ["mark", "Marks"], ["damage", "Damage"]]:
		_chip(resource_strip, entry[0], entry[1])
	_build_guide(root)
	mining_footer = VBoxContainer.new()
	mining_footer.add_theme_constant_override("separation", 4)
	tabs = TabContainer.new()
	tabs.tabs_visible = false
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(tabs)
	_build_excavation(_tab(tabs, "Excavation"))
	_build_bastion(_tab(tabs, "Bastion"))
	forge_page = ForgePage.new()
	_tab(tabs, "Forge").add_child(forge_page)
	forge_page.refine_requested.connect(func(): _do("refine_all"))
	forge_page.make_requested.connect(func(alloy: int, limit: int): _do("make_alloy", {"alloy": alloy, "limit": limit}))
	guardians_page = GuardiansPage.new()
	_tab(tabs, "Guardians").add_child(guardians_page)
	guardians_page.open_requested.connect(_open_guardian)
	guardian_screen = GuardianScreen.new()
	guardian_screen.challenge_requested.connect(func():
		# Looking at another guardian must never redirect a challenge to the next one.
		if guardian_screen.shown == session.guardians.target():
			_do("challenge_guardian"))
	guardian_screen.rank_choice_requested.connect(func(on: bool):
		_do("prefer_rank_fight", {"on": on})
		guardian_screen.look_at_target())
	add_child(guardian_screen)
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
	geode_page.open_all_requested.connect(_open_all)
	lode_page = LodePage.new()
	_tab(tabs, "Lode").add_child(lode_page)
	lode_page.upgrade_requested.connect(func(id: String): _do("buy_lode_upgrade", {"id": id}))
	veins_page = VeinsPage.new()
	_tab(tabs, "Veins").add_child(veins_page)
	veins_page.survey_requested.connect(func(kind: int): _do("survey_vein", {"kind": kind}))
	veins_page.carve_requested.connect(func(kind: int): _do("carve_vein", {"kind": kind}))
	reforge_page = ReforgePage.new()
	_tab(tabs, "Reforge").add_child(reforge_page)
	reforge_page.reforge_requested.connect(func(revision: String): _do("reforge", {"revision": revision}))
	reforge_page.unlock_requested.connect(_unlock_heirloom)
	reforge_page.upgrade_requested.connect(func(id: String): _do("upgrade_heirloom", {"id": id}))
	reforge_page.great_requested.connect(func(id: String): _do("buy_great_heirloom", {"id": id}))
	reforge_page.tier_requested.connect(func(id: String): _do("buy_tier_heirloom", {"id": id}))
	reforge_page.auto_carve_requested.connect(func(on: bool): _do("set_auto_carve", {"on": on}))
	reforge_page.auto_throw_requested.connect(func(on: bool): _do("set_auto_throw", {"on": on}))
	reforge_page.bench_requested.connect(func(id: String): _do("buy_bench", {"id": id}))
	reforge_page.auto_requested.connect(func(on: bool, player_level: int, minutes: int): _do("set_auto_reforge", {"on": on, "level": player_level, "minutes": minutes}))
	for id in ["collections", "supplies", "companions", "exploration", "cultivation", "provisions", "arcanum", "challenges", "mastery", "records"]:
		_build_venture_page(id)
	var tactics_page := TacticsPage.new()
	_tab(tabs, Screens.TITLES["tactics"]).add_child(tactics_page)
	tactics_page.action_requested.connect(func(action: String, args: Dictionary): _do(action, args))
	venture_pages["tactics"] = tactics_page
	statistics_page = StatisticsPage.new()
	_tab(tabs, "Statistics").add_child(statistics_page)
	_build_settings(_tab(tabs, "Settings"))
	effigy_page = EffigyPage.new()
	_tab(tabs, Screens.TITLES["effigies"]).add_child(effigy_page)
	regions_page = RegionsPage.new()
	_tab(tabs, Screens.TITLES["regions"]).add_child(regions_page)
	menu_page = MenuPage.new()
	_tab(tabs, "More").add_child(menu_page)
	root.add_child(mining_footer)
	_build_navigation(root)
	resized.connect(_adapt_layout)
	_adapt_layout()

func _build_guide(parent: Control) -> void:
	guide_panel = _column(parent)
	guide_panel.add_theme_constant_override("separation", 4)
	var row := _row(guide_panel)
	guide_title = Design.line(row, "", "detail")
	guide_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	guide_go = _button(row, "Go", _guide_action)
	guide_go.size_flags_horizontal = Control.SIZE_SHRINK_END
	guide_go.theme_type_variation = "QuietButton"
	var info := _small_button(row, "?", "Show the current objective instructions", func(): guide_hint.visible = not guide_hint.visible)
	info.theme_type_variation = "QuietButton"
	guide_hint = Design.line(guide_panel, "", "detail")
	guide_hint.hide()

func _build_settings(parent: Control) -> void:
	settings_page = SettingsPage.new()
	parent.add_child(settings_page)
	guide_toggle = settings_page.guide_toggle
	settings_page.guide_requested.connect(_toggle_guide)
	settings_page.save_requested.connect(_save)
	var preferences := Preferences.read()
	_apply_motion(preferences.reduced_motion)
	settings_page.motion_toggle.set_pressed_no_signal(mine_floor.reduced_motion)
	settings_page.reduced_motion_changed.connect(func(on: bool):
		_apply_motion(on)
		_keep_preference("reduced_motion", on))
	Fx.set_quality(preferences.effects)
	settings_page.show_effects(Fx.quality)
	settings_page.effects_changed.connect(func(mode: String):
		Fx.set_quality(mode)
		_keep_preference("effects", mode))
	Design.notation = preferences.notation
	settings_page.show_notation(preferences.notation)
	settings_page.notation_changed.connect(func(notation: String):
		Design.notation = notation
		_keep_preference("notation", notation))
	if OS.is_debug_build():
		settings_page.add_developer(DEV_SPEED)
		dev_button = settings_page.dev_button
		settings_page.speed_changed.connect(func(on: bool):
			dev_speed = DEV_SPEED if on else 1
			mine_floor.time_scale = dev_speed)

func _keep_preference(key: String, value: Variant) -> void:
	var values := Preferences.read()
	values[key] = value
	if not Preferences.write(values):
		push_warning("Preferences were not saved")

func _apply_motion(reduced: bool) -> void:
	Fx.set_reduced(reduced)
	mine_floor.reduced_motion = reduced
	bastion_view.reduced_motion = reduced
	guardian_screen.art.reduced_motion = reduced

func _refresh_settings() -> void:
	if settings_page == null:
		return
	save_retry.visible = save_failed
	var age := -1 if saved_ms < 0 else (Time.get_ticks_msec() - saved_ms) / 1000
	settings_page.show_save(can_save, save_failed, age, save_notice)

func _adapt_layout() -> void:
	var insets: Dictionary = {"left": 16, "right": 16, "top": 16, "bottom": 16}
	if OS.has_feature("mobile"):
		insets = Design.safe_margins(size, DisplayServer.screen_get_size(), DisplayServer.get_display_safe_area())
	for side in insets:
		shell_margin.add_theme_constant_override("margin_" + side, insets[side])
	compact = size.x < 560
	if mine_floor == null:
		return
	mine_floor.custom_minimum_size = Vector2(0, 340 if compact else 370)
	# The mine's controls move out of the rocks on a phone, preserving tap room.
	var host: Node = mine_toolbar if compact else mine_floor
	for controls in [meter_controls, floor_controls]:
		if controls.get_parent() != host:
			controls.reparent(host)
		controls.vertical = not compact
		if compact:
			controls.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
			controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			controls.alignment = BoxContainer.ALIGNMENT_CENTER
		else:
			controls.alignment = BoxContainer.ALIGNMENT_BEGIN
			controls.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT if controls == meter_controls else Control.PRESET_CENTER_RIGHT)
			controls.grow_vertical = Control.GROW_DIRECTION_BOTH
			controls.grow_horizontal = Control.GROW_DIRECTION_END if controls == meter_controls else Control.GROW_DIRECTION_BEGIN
			controls.offset_left = 16 if controls == meter_controls else -16
			controls.offset_right = controls.offset_left
	mine_toolbar.visible = compact
	mine_floor.compact = compact
	mine_floor.queue_redraw()

func _toggle_guide() -> void:
	_do("set_guide_paused", {"on": not session.guide.paused()})

func _guide_action() -> void:
	var guide = session.guide
	var target: String = guide.destination(session)
	if guide.step() == guide.PREVIEW and tabs.get_tab_title(tabs.current_tab) == target:
		_do("finish_guide")
	elif guide.step() == guide.PICK and tabs.get_tab_title(tabs.current_tab) == "Excavation":
		shop_panel.show()
		equipment_toggle.set_pressed_no_signal(true)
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
	guide_panel.visible = guide.step() < guide.DONE and not guide.paused()
	guide_toggle.text = "Resume getting started" if guide.paused() else "Pause getting started"
	guide_toggle.visible = guide.step() < guide.DONE
	if not guide_panel.visible:
		return
	var target: String = guide.destination(session)
	var on_target: bool = tabs.get_tab_title(tabs.current_tab) == target
	guide_go.visible = not on_target or guide.step() == guide.PREVIEW or guide.step() == guide.PICK
	guide_go.text = "Finish" if on_target and guide.step() == guide.PREVIEW else ("Equipment" if on_target and guide.step() == guide.PICK else "Go")
	guide_title.text = "NEXT  ·  " + guide.TITLES[guide.step()]
	if guide.step() == guide.ORE:
		guide_title.text = "Hold a rock to mine  ·  %d/5" % mini(5, session.chests.count("rocks"))
	guide_hint.text = guide.instruction(session)

# Screens drawn by the venture engine. Add them in the order of Screens.IDS.
func _build_venture_page(id: String) -> void:
	var page := VenturePage.new(id)
	_tab(tabs, Screens.TITLES[id]).add_child(page)
	page.action_requested.connect(func(action: String, args: Dictionary): _do(action, args))
	venture_pages[id] = page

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
		open_all_result.hide()
		if session.navigation.fresh().has(_current_screen()):
			_do("see_screen", {"id": _current_screen()})
		_refresh_navigation())

func _open_screen(id: String) -> void:
	if Screens.MINE.has(id):
		if Screens.page_of(id) < tabs.get_tab_count():
			tabs.current_tab = Screens.page_of(id)
		return
	if not Unlocks.open(session, id):
		return
	tabs.current_tab = Screens.IDS.find(id)

# The id of the screen being shown, or "" on the main menu.
func _current_screen() -> String:
	return Screens.id_at(tabs.current_tab)

func _refresh_navigation() -> void:
	nav_bar.show_state(session, _current_screen())
	menu_page.show_state(session)
	_refresh_context()

func _build_excavation(page: VBoxContainer) -> void:
	mine_toolbar = VBoxContainer.new()
	mine_toolbar.add_theme_constant_override("separation", 4)
	page.add_child(mine_toolbar)
	mine_floor = MineFloor.new()
	mine_floor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mine_floor.strike_requested.connect(_strike)
	page.add_child(mine_floor)
	open_all_button = _button(page, "", _open_all)
	open_all_result = Design.line(page, "", "detail")
	open_all_result.hide()
	_build_meters(mine_floor)
	_build_floor_controls(mine_floor)
	_build_guardian(page)
	var forge := mining_footer
	_build_level(forge)
	var crafting := Design.grid(forge, 220, 2)
	refine_button = _button(crafting, "", func(): _do("refine_all"))
	refine_button.theme_type_variation = "PrimaryButton"
	keg_button = _button(crafting, "", func(): _do("throw_keg"))
	keg_button.tooltip_text = "Blast keg: hits every rock on the floor"
	forge_status = Design.line(forge, "", "detail")
	equipment_toggle = _button(page, "Equipment & upgrades", func(): pass)
	equipment_toggle.toggled.connect(_toggle_equipment)
	equipment_toggle.theme_type_variation = "QuietButton"
	equipment_toggle.toggle_mode = true
	shop_panel = _column(page)
	shop_hint = Design.line(shop_panel, "", "detail")
	_build_shop(shop_panel)
	upgrades_archive = _button(shop_panel, "View upcoming upgrades", func(): pass)
	upgrades_archive.theme_type_variation = "QuietButton"
	upgrades_archive.toggle_mode = true
	upgrades_archive.toggled.connect(func(on: bool):
		show_future_upgrades = on
		_refresh_shop())
	shop_panel.hide()
	research_button = _button(page, "", func(): _do("research_auto_mine"))
	sigil_label = Design.line(shop_panel, "", "detail")

func _toggle_equipment(on: bool) -> void:
	shop_panel.visible = on
	if shop_panel.visible:
		_scroll_to_equipment.call_deferred()

func _scroll_to_equipment() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var scroll := tabs.get_current_tab_control() as ScrollContainer
	if scroll != null:
		scroll.ensure_control_visible(shop_hint)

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
	if level >= session.level_limit():
		level_bar.value = level_bar.max_value
		var beaten: int = session.guardians.beaten()
		var top: bool = level >= PlayerLevel.MAX_LEVEL or session.guardians.done()
		var next := ""
		var hint := ""
		if not top and session.guardians.all_beaten():
			var rank: int = session.guardians.rank() + 1
			next = "Limit: clear rank %d" % rank
			hint = "Beat all ten guardians at rank %d to raise the level limit to %d" % [rank, PlayerLevel.limit(beaten, rank)]
		elif not top:
			next = "Limit: beat %s" % Ladder.title(beaten)
			hint = "Beat the %s to raise the level limit to %d" % [Ladder.title(beaten), PlayerLevel.limit(beaten + 1)]
		level_label.text = "Level %d  ·  %s" % [level, "Top level" if top else next]
		level_bar.tooltip_text = hint
		return
	var into: int = session.xp.total() - PlayerLevel.total_for(level)
	var need: int = PlayerLevel.cost(level)
	level_bar.value = 100.0 * into / (need * PlayerLevel.POINT)
	var words := "Level %d  ·  %d / %d XP" % [level, into / PlayerLevel.POINT, need]
	var next: String = Upgrades.next_unlock(level)
	level_bar.tooltip_text = "%s at level %d" % [UpgradeBalance.tracks[next].title, Upgrades.unlock_level(next)] if next != "" else ""
	level_label.text = words

func _build_shop(parent: Control) -> void:
	var row := Design.grid(parent, 150, 4)
	var group := ButtonGroup.new()
	for title in Upgrades.MENUS:
		var button := _button(row, title, _show_menu.bind(title))
		button.custom_minimum_size.y = 48
		button.theme_type_variation = "TabButton"
		button.toggle_mode = true
		button.button_group = group
		menu_buttons[title] = button
	buy_mode = _small_button(row, "Buy ×1", "Switch between one level and as many as you can afford", func(): pass)
	buy_mode.custom_minimum_size = Vector2(80, 48)
	buy_mode.toggle_mode = true
	buy_mode.toggled.connect(func(_enabled: bool): _refresh())
	var cards := Design.grid(parent, 180, 3)
	for id in UpgradeBalance.tracks:
		var card := _column(cards)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_constant_override("separation", 2)
		var labels: Array[Label] = []
		for i in range(3):
			var label := Label.new()
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.add_theme_font_size_override("font_size", 16 if i == 0 else 14)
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
	_refresh_shop()

func _buy_limit() -> int:
	return 100 if buy_mode.button_pressed else 1

func _buy(id: String) -> void:
	_do("buy_upgrade", {"id": id, "limit": _buy_limit()})

func _crit_odds(level: int) -> String:
	var chance := Swing.crit_chance(level)
	if chance == 0:
		return "No critical swings yet"
	return "%d%% critical, certain within %d swings" % [chance, Swing.certain_within(chance)]

func _effect_text(id: String) -> String:
	match id:
		"pickaxe": return "%s damage" % Design.full(session.strike_damage())
		"drill": return "%.1f hits/s" % (20.0 / session.strike_interval())
		"swing": return "%.2f held swings/s" % (Swing.rate(session.level(id)) / 100.0)
		"sweep": return "Up to %d more %s a swing" % [session.level(id), "rock" if session.level(id) == 1 else "rocks"]
		"aim": return _crit_odds(session.level(id))
		"impact": return "Critical swings do %d%%" % Swing.crit_force(session.level(id))
		"prospect", "seams": return "+%d%% ore" % (10 * session.level(id))
		"edge": return "+%d%% damage" % (10 * session.level(id))
		"study": return "+%d%% XP" % (10 * session.level(id))
		"grease": return "+%d%% automaton damage" % (10 * session.level(id))
		"salvage": return "+%d%% Cogs" % (10 * session.level(id))
		"bellows": return "%.1f s per batch" % (session.refinery.duration() / 20.0)
	return "Refines alone"

func _refresh_shop() -> void:
	var next: String = Upgrades.next_unlock(session.player_level())
	shop_hint.text = "%s opens at level %d" % [UpgradeBalance.tracks[next].title, Upgrades.unlock_level(next)] if next != "" else "All equipment tracks discovered"
	if next != "" and Upgrades.unlock_level(next) > session.level_limit() and not session.guardians.all_beaten():
		shop_hint.text += " · beat the %s to raise your level limit" % Ladder.title(session.guardians.beaten())
	buy_mode.text = "Buy max" if buy_mode.button_pressed else "Buy ×1"
	for id in shop:
		var card: Dictionary = shop[id]
		var track: Dictionary = UpgradeBalance.tracks[id]
		var level: int = session.level(id)
		var cap: int = session.cap(id)
		var waiting: bool = session.player_level() < Upgrades.unlock_level(id)
		card.title.text = track.title
		card.level.text = "Locked" if cap == 0 and level == 0 else "Level %d / %d" % [level, maxi(level, cap)]
		card.card.modulate.a = 1.0
		card.card.visible = track.menu == forge_menu and (show_future_upgrades or ((not waiting or level > 0) and (id != "drill" or session.mining.automation_unlocked())))
		card.effect.text = _effect_text(id)
		var deal: Dictionary = session.plan(id, _buy_limit())
		var button: Button = card.button
		button.disabled = deal.count == 0
		if level >= track.max:
			button.text = "Maxed"
		elif id == "drill" and not session.mining.automation_unlocked():
			button.text = "Needs Auto"
		elif waiting:
			button.text = "Player level %d" % Upgrades.unlock_level(id)
		elif level >= cap:
			button.text = "Go deeper"
		elif deal.count > 1:
			button.text = "+%d levels" % deal.count
		else:
			var price := Upgrades.cost(id, level)
			button.text = "%d %s" % [price.amount, Materials.item_name(price.item, price.amount)]
		button.tooltip_text = _cost_hint(id, level, deal)

func _cost_hint(id: String, level: int, deal: Dictionary) -> String:
	if level >= UpgradeBalance.tracks[id].max:
		return ""
	var costs: Dictionary = deal.cost
	if deal.count == 0:
		var price := Upgrades.cost(id, level)
		costs = {price.item: price.amount}
	var lines: Array[String] = []
	for item in costs:
		var line := "%d %s (you have %d)" % [costs[item], Materials.item_name(item, costs[item]), session.refinery.stock()[item]]
		if item >= Materials.BARS:
			var parts: Array = Materials.ALLOYS[item - Materials.BARS].parts
			line += ": made on the Forge tab from %s and %s bars" % [Materials.ORES[parts[0]], Materials.ORES[parts[1]]]
		else:
			line += ": mined from floor %d" % Materials.first_floor(item)
		lines.append(line)
	return "\n".join(lines)

func _refresh_forge() -> void:
	var refinery = session.refinery
	refine_button.text = ForgePage.refine_text(refinery, session.mining.ores())
	refine_button.disabled = refinery.room(session.mining.ores()) == 0
	forge_status.text = ForgePage.status_text(refinery)

func _build_meters(parent: Control) -> void:
	var meters := BoxContainer.new()
	meters.vertical = true
	parent.add_child(meters)
	meter_controls = meters
	meters.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	meters.grow_vertical = Control.GROW_DIRECTION_BOTH
	meters.offset_left = 20
	meters.offset_right = 20
	meters.add_theme_constant_override("separation", 6)
	cache_meter = ChestMeter.new("chest.cache", "Cache", Palette.AMBER)
	cache_meter.tooltip_text = "Salvage Cache: supplies, one per %d rocks" % DropBalance.cache_rocks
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
	var controls := BoxContainer.new()
	controls.vertical = true
	parent.add_child(controls)
	floor_controls = controls
	controls.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	controls.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	controls.grow_vertical = Control.GROW_DIRECTION_BOTH
	controls.offset_right = -18
	controls.offset_left = -18
	previous_button = _floor_control(controls, "▲", "Previous floor (stays there)", func(): _do("previous_floor"))
	floor_button = _floor_control(controls, "▼", "Next floor", func(): _do("next_floor"))
	repeat_button = _floor_control(controls, "Repeat", "Stay on this floor; off moves deeper when cleared", func(): pass)
	repeat_button.custom_minimum_size.x = 72
	repeat_button.toggle_mode = true
	repeat_button.toggled.connect(func(enabled: bool): _do("set_repeat", {"on": enabled}))
	repeat_button.add_theme_font_size_override("font_size", 13)
	auto = _floor_control(controls, "Auto", "Automatic mining", func(): pass)
	auto.toggle_mode = true
	auto.button_pressed = session.mining.auto_enabled()
	auto.toggled.connect(func(enabled: bool): _do("set_auto_mine", {"on": enabled}))

# The marked rocks, the keg button and the Lode screen. Richer finds are called out.
func _refresh_lodes() -> void:
	mine_floor.show_lodes(session.lode_grades())
	if not session.kegs_open():
		keg_button.text = "Kegs: floor %d" % DropBalance.keg_unlock_floor
	else:
		keg_button.text = "Blast keg %d/%d" % [session.kegs.count("stored"), session.kegs.capacity(session.keg_effects())]
	keg_button.visible = session.kegs_open()
	keg_button.disabled = not session.can_throw_keg()
	var gained: int = session.lodes.count("held") - lodes_seen
	if gained >= DropBalance.lode_grades[1].yield:
		mine_floor.announce("Rich find: +%d Lode" % gained)
	lodes_seen = session.lodes.count("held")
	lode_page.show_state(session)

# The Veins screen. New versions and the richer forms are called out on the mine.
func _refresh_veins() -> void:
	var news: Array = session.veins.take_news()
	if not news.is_empty() and (news[3] or news[1] >= 2):
		mine_floor.announce("%s%s %s: +%d" % ["New! " if news[3] else "", DropBalance.vein_forms[news[1]].title, Veins.title(news[0]), news[2]])
	veins_page.show_state(session)

# Guardian details live below the mine, leaving every rock unobstructed.
func _build_guardian(parent: Control) -> void:
	guardian_panel = GuardianPanel.new()
	guardian_panel.visible = false
	guardian_panel.open_requested.connect(_open_guardian)
	parent.add_child(guardian_panel)

func _open_guardian() -> void:
	guardian_screen.open(session)

func _refresh_guardian() -> void:
	guardian_panel.show_state(session)
	guardian_screen.show_state(session)
	# Guardian information never consumes the mine's interaction area.
	mine_floor.bottom_lane = 0.0
	var wins: int = session.guardians.wins()
	if wins > guardians_seen:
		# The guardian last beaten and its rank; a win counted on load falls back to the count.
		var won: Vector2i = session.guardians.last_won()
		var index: int = won.x if won.x >= 0 else (wins - 1) % Guardians.COUNT
		var rank: int = won.y if won.x >= 0 else 1 + (wins - 1) / Guardians.COUNT
		var reward: Dictionary = Guardians.reward(index)
		var opens: Array = Ladder.opens(index)
		var gained := "" if rank > 1 or opens.all(func(id): return session.navigation.access().has(id)) else "\nOpened: %s" % Ladder.gives(index)
		mine_floor.announce("%s beaten!\n+%d %s, +%d Cogs\nLevel limit %d%s" % [Ladder.ranked_title(index, rank), reward.bars, Materials.item_name(reward.item, reward.bars), session.guardian_cogs(index), session.level_limit(), gained])
	guardians_seen = wins

func _floor_control(parent: Control, text_value: String, hint: String, action: Callable) -> Button:
	var button := _button(parent, text_value, action)
	button.custom_minimum_size = Vector2(48, 48)
	button.tooltip_text = hint
	return button

func _build_bastion(page: VBoxContainer) -> void:
	bastion_view = BastionView.new()
	bastion_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(bastion_view)
	# The arena is the point of this page: at least 40% of the window's height.
	var fit := func() -> void: bastion_view.custom_minimum_size.y = maxf(BastionView.MIN_HEIGHT, 0.4 * get_viewport_rect().size.y)
	fit.call()
	get_viewport().size_changed.connect(fit)
	var stats := _row(page)
	var core := _column(_panel(stats))
	core_label = Label.new()
	core_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	core.add_child(core_label)
	core_bar = _bar(core)
	var waves := _column(_panel(stats))
	wave_label = Label.new()
	wave_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	waves.add_child(wave_label)
	wave_bar = _bar(waves)
	run_note = Design.line(page, "", "detail")
	report_note = Design.line(page, "", "detail")
	var controls := _row(page)
	defense_start = _button(controls, "", _toggle_run)
	defense_start.theme_type_variation = "PrimaryButton"
	defense_start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retire_button = _button(controls, "Retire (keeps earnings)", func(): _do("retire_run"))
	retire_button.custom_minimum_size.y = Design.TOUCH
	defense_start.custom_minimum_size.y = Design.TOUCH
	# The tier's words have their own line: beside four buttons a phone gave them none.
	tier_label = Label.new()
	tier_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tier_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tier_label.add_theme_font_size_override("font_size", 14)
	page.add_child(tier_label)
	var tiers := _row(page)
	tiers.alignment = BoxContainer.ALIGNMENT_CENTER
	tier_down = _small_button(tiers, "◀", "Lower tier", func(): _do("select_tier", {"tier": session.bastion.tier() - 1}))
	tier_up = _small_button(tiers, "▶", "Higher tier", func(): _do("select_tier", {"tier": session.bastion.tier() + 1}))
	speed_button = _small_button(tiers, "×1", "Run speed", _cycle_speed)
	skip_button = _small_button(tiers, "⏭", "Skip this wave (a cleared stretch only)", func(): _do("skip_wave"))
	var amounts := _row(page)
	var amount_group := ButtonGroup.new()
	for option in [["×1", 1], ["×10", 10], ["Max", 0]]:
		var pick := _button(amounts, "Buy " + option[0], func():
			buy_amount = option[1]
			_refresh())
		pick.custom_minimum_size.y = Design.TOUCH
		pick.theme_type_variation = "TabButton"
		pick.toggle_mode = true
		pick.button_group = amount_group
		pick.set_pressed_no_signal(option[1] == buy_amount)
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		amount_buttons[option[1]] = pick
	var cinder_box := _column(_panel(page))
	cinder_label = _heading(cinder_box)
	var cinder_row := _row(cinder_box)
	for id in session.bastion.CINDER_ORDER:
		var buy := _button(cinder_row, id, func(): _do("buy_cinder_upgrade", {"id": id}))
		buy.custom_minimum_size.y = Design.TOUCH
		buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cinder_buttons[id] = buy
	var upgrades := _column(_panel(page))
	defense_status = _heading(upgrades)
	_build_categories(upgrades)
	var grid := Design.grid(upgrades, 170, 3)
	bastion_grid = grid
	for group in session.bastion.CATEGORIES:
		for stat in session.bastion.CATEGORIES[group]:
			_stat_card(grid, group, stat)
	var forge := _column(_panel(grid))
	power_value = Label.new()
	power_value.add_theme_font_size_override("font_size", 14)
	forge.add_child(power_value)
	defense_upgrade = _button(forge, "", func(): _do("raise_power"))
	cards["power"] = {"group": "Attack", "panel": forge.get_parent()}
	_show_category(category)

func _build_categories(parent: Control) -> void:
	var row := _row(parent)
	var group := ButtonGroup.new()
	for title in session.bastion.CATEGORIES:
		var button := _button(row, title, _show_category.bind(title))
		button.custom_minimum_size.y = 48
		button.theme_type_variation = "TabButton"
		button.toggle_mode = true
		button.button_group = group
		category_buttons[title] = button

func _stat_card(parent: Control, group: String, stat: String) -> void:
	var card := _column(_panel(parent))
	var title := Label.new()
	title.add_theme_font_size_override("font_size", 14)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(title)
	var buy := _button(card, "", func(): _buy_upgrades(stat))
	cards[stat] = {"group": group, "panel": card.get_parent(), "title": title, "buy": buy}

# Buys up to the chosen amount of levels, one action each, so every purchase is the
# ordinary one. A button never buys more than the preview showed.
func _buy_upgrades(stat: String) -> void:
	var count: int = session.bastion.upgrade_preview(stat, buy_amount).count
	for i in range(maxi(1, count)):
		if not _do("upgrade_defense", {"stat": stat}).ok:
			break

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
	var bastion = session.bastion
	var speeds: Array[int] = bastion.speeds()
	_do("set_bastion_speed", {"speed": speeds[(speeds.find(bastion.speed()) + 1) % speeds.size()]})

func _toggle_run() -> void:
	var bastion = session.bastion
	if bastion.status() == bastion.RUNNING:
		_do("pause_run")
	elif bastion.status() == bastion.PAUSED:
		_do("resume_run")
	else:
		_do("start_run")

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
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	parent.add_child(label)
	return label

func _button(parent: Control, text_value: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(0, 48)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _chip(parent: Control, key: String, title: String) -> void:
	var chip := PanelContainer.new()
	chip.theme_type_variation = "ResourcePanel"
	chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(chip)
	resource_panels[key] = chip
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	chip.add_child(column)
	var caption := Design.line(column, title, "detail")
	caption.add_theme_font_size_override("font_size", 12)
	chip_titles[key] = caption
	var row := _row(column)
	row.add_theme_constant_override("separation", 4)
	var icon := Icon.new("icon." + key, 20)
	row.add_child(icon)
	chip_icons[key] = icon
	var value := Design.line(row, "0")
	value.autowrap_mode = TextServer.AUTOWRAP_OFF
	value.custom_minimum_size = Vector2(36, 24)
	value.clip_text = true
	values[key] = value

func _refresh_context() -> void:
	var current := _current_screen()
	status.text = Screens.title(current)
	status.add_theme_color_override("font_color", MenuPage.accent_of(current))
	var tier: int = session.mining.tier()
	var captions := {"excavation": "Floor %d · %s · %.1f ore per rock" % [session.mining.floor_number(), Materials.ORES[tier], session.mining.ore_percent() / 100.0],
		"bastion": "Defend the forge · mining continues in the Hollow",
		"forge": "Materials & alloys", "guardians": "%d of %d beaten" % [session.guardians.beaten(), Guardians.COUNT], "market": "%s Gold · sell ore and improve your tools" % Design.full(session.market.balance()),
		"research": "Permanent discoveries · one active project", "automatons": "%s Cogs · your mining crew" % Design.full(session.automata.cogs()),
		"skills": "Lasting improvements from Sigil Coffers", "geodes": "Rare finds from the Hollow",
		"lodes": "%s Lode · permanent mining upgrades" % Design.full(session.lodes.count("held")), "veins": "%d of %d versions found" % [session.veins.found_versions(), Veins.versions()], "reforge": "%s Temper · start stronger" % Design.full(session.prestige.temper()),
		"statistics": "Your progress through the Hollow", "tactics": "Bastion loadout · %s targeting" % session.tactics.loadout().targeting, "settings": "Display, saving & help", "effigies": "Iron figures and the great works of each world", "regions": "%d of %d regions open" % [session.regions.open_count() + 1, RegionGates.REGIONS.size()], "": "Discoveries & navigation",
		"tools": "Equipment, the guardian and getting started", "finds": "Caches, coffers and geodes", "crew": "Your mining crew"}
	page_context.text = captions.get(current, Ventures.SCREENS.get(current, ""))
	if current == "excavation" and not session.ventures.goals.state_view().run.is_empty():
		page_context.text = session.ventures.goals.banner()
	working_note.text = _working_text(current)
	working_note.visible = working_note.text != ""
	if venture_pages.has(current): # Only the one being looked at is kept up to date.
		venture_pages[current].show_state(session)
	mining_footer.visible = current == "excavation"
	resource_strip.visible = current in ["excavation", "bastion", "forge"]
	resource_panels.ore.visible = current != "bastion"
	resource_panels.bar.visible = true
	resource_panels.mark.visible = current != "forge"
	resource_panels.damage.visible = current == "excavation"
	resource_strip.columns = 2 if current == "bastion" or current == "forge" else 4

# What is working that matters on this screen, or "". A phone's mine keeps its
# room, so Excavation gives only names and times there; Provisions has the effects.
func _working_text(screen: String) -> String:
	if not screen in ["excavation", "bastion", "guardians"]:
		return ""
	var farm = session.ventures.farm
	var lines: Array = Array(farm.banner(screen).split("\n", false))
	if screen == "excavation" and session.guardians.fight() > 0: # The fight is fought here.
		for line in farm.banner("guardians").split("\n", false):
			if not lines.has(line):
				lines.append(line)
	if screen == "excavation" and compact: # A line reads "Name: effect · time left".
		lines = lines.map(func(line: String) -> String: return "%s · %s" % [line.get_slice(": ", 0), line.get_slice(" · ", 1)])
	return "\n".join(lines)

func _open_cache() -> void:
	var result := _do("open_cache")
	if result.ok:
		var supply: Array = result.value
		var tier := Materials.tier_of(session.mining.deepest())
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
		geode_page.announce("%s geode: +%s" % [DropBalance.geode_grades[inside[0]].title, GeodePage.reward_text(session, inside[1], inside[2])])

# The totals stay under both buttons until the player leaves the screen.
func _open_all() -> void:
	var result := _do("open_all")
	if not result.ok:
		return
	var total: Dictionary = result.value
	var words := Openings.summary(total, session.openable())
	mine_floor.announce(Openings.opened(total))
	geode_page.announce(words)
	open_all_result.text = words
	open_all_result.show()

# Runs a player action, saves if the action asks for it, and redraws.
func _do(action: String, args: Dictionary = {}) -> Dictionary:
	var result: Dictionary = game.act(action, args)
	if result.save:
		_save()
	_refresh()
	return result

func _strike(index: int) -> void:
	var drawn: int = session.mining.crit().rolls
	if _do("wide_strike", {"index": index, "near": mine_floor.footprint(index)}).ok:
		if session.mining.crit().rolls > drawn and session.mining.crit().dry == 0:
			mine_floor.mark_crit()

func _process(delta: float) -> void:
	if suspended or recovery_panel != null:
		return
	if not catching.is_empty():
		_step_away()
		return
	if skip_resume_delta:
		skip_resume_delta = false
		return
	save_elapsed += delta
	_hidden_age += delta
	_since_refresh += delta
	if save_elapsed >= 30.0:
		save_elapsed = 0.0
		_save()
	accumulator += delta * dev_speed
	var ticks := mini(1200,int(accumulator * 20.0))
	if ticks > 0:
		accumulator -= ticks / 20.0
		_advance(ticks, true)

# Runs the clock. An automatic Reforge is saved at once and called out. With frame set,
# the screen is brought up to date in part; any other call redraws all of it.
func _advance(ticks: int, frame: bool = false) -> void:
	_playing = frame
	var temper: int = session.prestige.temper()
	var reforged: Dictionary = game.step(ticks, session.bastion.speed())
	var wanted: bool = game.take_save_request()
	if reforged.get("save", false):
		_save()
		mine_floor.announce("Automatic Reforge: +%d Temper" % (session.prestige.temper() - temper))
	elif wanted:
		_save()
	# The numbers and pages follow the clock five times a second; the rocks every time.
	if not frame or reforged.get("save", false) or wanted or _since_refresh >= 0.2:
		_since_refresh = 0.0
		_refresh()
		if _hidden_age >= 1.0:
			_hidden_age = 0.0
	else:
		_refresh_rocks()
	_playing = false

# While the clock runs, a page nobody can see is brought up to date once a second, not
# every frame: some pages cost several milliseconds each. Any other call redraws all.
func _refresh_rocks() -> void:
	mine_floor.show_state(session.mining.nodes(), session.mining.node_health(), session.mining.floor_number())
	mine_floor.show_automata(session.automata.worn(), session.automata.targets(), session.automata.swings(), session.automata.routes())

func _due(page: Control) -> bool:
	return not _playing or _hidden_age >= 1.0 or page.is_visible_in_tree()

func _refresh() -> void:
	_refresh_settings()
	_refresh_guide()
	_refresh_navigation()
	auto.visible = session.mining.automation_unlocked()
	auto.disabled = not session.mining.automation_unlocked()
	var chests = session.chests
	cache_meter.show_state(chests.cache_progress(), chests.caches_ready())
	coffer_meter.show_state(chests.coffer_progress(), chests.coffers_ready())
	sigil_label.text = "Sigils   Keen %d/3: +%d damage   Ember %d/3: %.1f s faster refining   Ward %d/3: +%d power" % [chests.rank("keen"), chests.rank("keen"), chests.rank("ember"), chests.rank("ember") * session.EMBER_TICKS / 20.0, chests.rank("ward"), session.bastion.ward()]
	sigil_label.visible = chests.coffers_earned() > 0
	research_button.visible = not session.mining.automation_unlocked() and (session.bastion.marks() >= 10 or session.guide.step() >= session.guide.DRILL)
	research_button.text = "Research automatic mining (10 Marks from the Bastion)"
	research_button.disabled = session.bastion.marks() < 10
	repeat_button.set_pressed_no_signal(session.mining.repeating())
	previous_button.disabled = session.mining.floor_number() <= 1
	_refresh_bastion()

	# The first two chips follow the material of the floor being mined.
	var tier: int = session.mining.tier()
	chip_titles.ore.text = "Ore"
	chip_titles.bar.text = "Bars"
	for key in ["ore", "bar"]:
		resource_panels[key].tooltip_text = Materials.ORES[tier] + (" ore" if key == "ore" else " bars")
	for key in ["ore", "bar"]:
		chip_icons[key].set_accent(Palette.ORES[tier])
	values.ore.text = Design.amount(session.mining.ores()[tier])
	values.ore.tooltip_text = str(session.mining.ores()[tier])
	values.bar.text = Design.amount(session.refinery.stock()[tier])
	values.bar.tooltip_text = str(session.refinery.stock()[tier])
	if _due(forge_page):
		forge_page.show_state(session)
	geode_meter.show_state(session.geodes.count("dry") / float(DropBalance.geode_find_limit), session.geodes.waiting())
	# One thing waiting is a tap on its own button, so this needs two.
	var openable: int = session.openable()
	open_all_button.visible = openable > 1
	open_all_button.text = "Open all (%d waiting)" % openable
	if _due(geode_page):
		geode_page.show_state(session)
	if _due(reforge_page):
		reforge_page.show_state(session)
	if _due(skill_page):
		skill_page.show_state(session)
	if _due(automata_page):
		automata_page.show_state(session)
	if _due(statistics_page):
		statistics_page.show_state(session)
	if _due(effigy_page):
		effigy_page.show_state(session)
	if _due(regions_page):
		regions_page.show_state(session)
	if _due(guardians_page):
		guardians_page.show_state(session)
	if _due(research_page):
		research_page.show_state(session)
	if _due(market_page):
		market_page.show_state(session)
	values.mark.text = Design.amount(session.bastion.marks())
	values.mark.tooltip_text = str(session.bastion.marks())
	values.damage.text = Design.amount(session.strike_damage())
	values.damage.tooltip_text = Design.full(session.strike_damage())
	mine_floor.width = session.level("sweep")
	mine_floor.hold_interval = Swing.hold_interval(session.level("swing"))
	mine_floor.show_state(session.mining.nodes(), session.mining.node_health(), session.mining.floor_number())
	mine_floor.show_automata(session.automata.worn(), session.automata.targets(), session.automata.swings(), session.automata.routes())
	_refresh_lodes()
	_refresh_veins()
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
	var active: bool = bastion.has_active_run()
	var paused: bool = bastion.status() == bastion.PAUSED
	var note := ""
	if active:
		core_label.text = "Core %d / %d  ·  Shield %d" % [bastion.health(), bastion.max_health(), bastion.shield()]
		wave_label.text = "%s %d  ·  %d destroyed" % ["Paused at wave" if paused else "Wave", bastion.wave(), bastion.kills()]
		if bastion.left_over() > 0:
			wave_label.text += "  ·  %d left over" % bastion.left_over()
		if paused:
			note = "The run waits for you. The Bastion does not fight while the game is closed."
		elif bastion.spawns_waiting():
			note = "The field is full. More enemies are waiting."
		if not bastion.offer().is_empty():
			note = "A run perk is ready: choose it on the Tactics screen." + ("\n" + note if note != "" else "")
	else:
		core_label.text = "Core %d" % bastion.max_health()
		var result: Dictionary = bastion.summary()
		if result.is_empty():
			wave_label.text = "Bastion idle"
		else:
			var endings := {bastion.DEFEATED: "Fell at wave", bastion.RETIRED: "Retired at wave", bastion.RAIDED: "Raid won at wave"}
			wave_label.text = "%s %d" % [endings[result.reason], result.wave]
			note = "Last run, tier %d: %d waves cleared, %d destroyed, +%d Marks, +%d %s." % [result.tier, result.cleared, result.kills, result.marks, result.bars, Materials.item_name(0, result.bars)]
	run_note.text = note
	run_note.visible = note != ""
	var report: Array[String] = bastion.report_lines(Design.amount)
	report_note.text = "Battle report\n" + "\n".join(report)
	report_note.visible = not report.is_empty()
	core_bar.max_value = bastion.max_health()
	core_bar.value = bastion.health() if active else bastion.max_health()
	wave_bar.max_value = bastion.wave_ticks()
	wave_bar.value = bastion.elapsed() if active else 0
	var goal: Array = bastion.next_milestone()
	var pay: int = bastion.milestone_pay(goal, bastion.tier())
	var reward := "wave %d: %d %s" % [goal[0], pay, Materials.item_name(0, pay) if goal[1] == "bars" else "Marks"]
	if goal[0] == bastion.TIER_UNLOCK_WAVE and bastion.tier() == bastion.unlocked_tier() and bastion.tier() < bastion.open_tiers():
		reward += " + tier %d" % (bastion.tier() + 1)
	tier_label.text = "Tier %d  ·  best wave %d\nNext %s" % [bastion.tier(), bastion.best()[bastion.tier() - 1], reward]
	tier_down.disabled = active or bastion.tier() <= 1
	tier_up.disabled = active or bastion.tier() >= bastion.unlocked_tier()
	speed_button.text = "×%d" % bastion.speed()
	skip_button.text = "⏭ %d" % bastion.skips()
	skip_button.disabled = bastion.skips() < 1 or not active
	cinder_label.text = "Cinders  ·  %d" % bastion.cinders()
	for id in cinder_buttons:
		var cost: int = bastion.cinder_cost(id)
		cinder_buttons[id].text = "%s %d/%d\n%s" % [CINDER_NAMES[id], bastion.cinder_level(id), bastion.CINDER_UPGRADES[id].max, "maxed" if cost < 0 else "%d Cinders" % cost]
		cinder_buttons[id].disabled = cost < 0 or bastion.cinders() < cost
	for option in amount_buttons:
		amount_buttons[option].set_pressed_no_signal(option == buy_amount)
	defense_status.text = "Run upgrades  ·  %d Charge" % (bastion.charge() / 100) if active else "Workshop  ·  permanent, costs Marks"
	for stat in bastion.STATS:
		var card: Dictionary = cards[stat]
		card.title.text = "%s %d\n%s" % [stat.capitalize(), bastion.level(stat), bastion.stat_text(stat)]
		var maxed: bool = bastion.run_levels()[stat] >= bastion.RUN_MAX if active else bastion.workshop()[stat] >= bastion.workshop_max()
		if maxed:
			# A higher tier raises the Workshop cap.
			var more: bool = not active and bastion.unlocked_tier() < bastion.open_tiers()
			card.buy.text = "Maxed until tier %d" % (bastion.unlocked_tier() + 1) if more else "Maxed"
		else:
			var plan: Dictionary = bastion.upgrade_preview(stat, buy_amount)
			var unit := "Charge" if active else "Marks"
			if plan.count > 1:
				card.buy.text = "+%d → %d · %d %s" % [plan.count, plan.level, plan.cost, unit]
			else:
				card.buy.text = "%d %s" % [bastion.run_cost(stat) if active else bastion.workshop_cost(stat), unit]
		card.buy.disabled = not bastion.can_upgrade(stat)
	power_value.text = "Power %d / %d\n+%d%% damage" % [bastion.power(), MineBalance.power_max, 10 * (bastion.power() + bastion.ward() - 1)]
	if bastion.ward() > 0:
		power_value.text += " (%d sigil)" % bastion.ward()
	defense_upgrade.text = "Maxed" if bastion.power() >= MineBalance.power_max else "%d %s" % [MineBalance.power_bars, Materials.item_name(0, MineBalance.power_bars)]
	defense_upgrade.disabled = not session.can_raise_power()
	if paused:
		defense_start.text = "Resume run"
	elif active:
		defense_start.text = "Pause run"
	else:
		defense_start.text = "Start tier %d run" % bastion.tier()
	retire_button.visible = active
	bastion_view.show_state(bastion)

func _finish_resume() -> void:
	_save()
	_refresh()

func _draw() -> void:
	ForgeBackdrop.draw(self, size)

var last_back_ms := -1

# Android Back: close the screen, then ask twice on the main pages before quitting.
func _go_back() -> void:
	var now := Time.get_ticks_msec()
	match Screens.back_action(_current_screen(), last_back_ms, now):
		"menu":
			tabs.current_tab = Screens.IDS.size()
		"leave":
			_save()
			get_tree().quit()
		_:
			last_back_ms = now

func _save() -> void:
	# Half caught up, the file on disk stays as it was.
	if not can_save or not catching.is_empty():
		return
	save_failed = not codec.save_slot(SLOT,session,int(Time.get_unix_time_from_system()))
	if save_failed:
		push_warning("Excavation save failed")
	else:
		saved_ms = Time.get_ticks_msec()
	_refresh_settings()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready() and game != null:
		_go_back()
		return
	if not is_node_ready() or game == null:
		return
	if not catching.is_empty():
		if what == NOTIFICATION_APPLICATION_PAUSED:
			suspended = true
			catching.again = true
		elif what == NOTIFICATION_APPLICATION_RESUMED:
			suspended = false
		return
	if what == NOTIFICATION_APPLICATION_PAUSED and not suspended:
		suspended = true
		# Left in the background, a run waits until the player resumes it.
		game.act("pause_run")
		codec.account_until(int(Time.get_unix_time_from_system()))
		_save()
	elif what == NOTIFICATION_APPLICATION_RESUMED and suspended:
		suspended = false
		skip_resume_delta = true
		_credit_away(codec.accounted_until(), _finish_resume)
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and not suspended:
		_save()
