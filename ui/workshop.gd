extends "res://ui/main.gd"
# Incremental presentation adapter. Existing controller remains the action/save owner.
const WorkshopShell = preload("res://ui/workshop_shell.gd")
const WorkshopMine = preload("res://art/workshop_mine.gd")
const Orientation = preload("res://ui/orientation.gd")
var workshop: WorkshopShell
var legacy_root: Control
var mine_guardian_button: Button

func _build_ui() -> void:
	super._build_ui()
	Orientation.lock_for_device()
	legacy_root = shell_margin
	legacy_root.hide()
	# Preserve controller-owned controls and their signals; world art is replaced.
	meter_controls.reparent(legacy_root)
	floor_controls.reparent(legacy_root)
	var old_mine: Control = mine_floor
	mine_floor = WorkshopMine.new()
	mine_floor.reduced_motion = old_mine.reduced_motion
	mine_floor.strike_requested.connect(_strike)
	old_mine.free()
	workshop = WorkshopShell.new()
	add_child(workshop)
	workshop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	workshop.screen_requested.connect(_workshop_screen)
	workshop.action_requested.connect(func(action: String,args:Dictionary):_do(action,args))
	workshop.find_requested.connect(_workshop_find)
	workshop.guide_requested.connect(_workshop_guide)
	workshop.mine_host.add_child(mine_floor)
	mine_floor.custom_minimum_size = Vector2.ZERO
	mine_floor.compact = true
	mine_floor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mine_floor.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tabs.reparent(workshop.pages_host)
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# The mine's sections are screens of their own after the menu page. They hold the views.
	var hosts := {}
	for id in Screens.MINE:
		hosts[id] = _tab(tabs, Screens.MINE_TITLES[id])
	workshop.set_screen_hosts(hosts)
	# Real tactical action, anchored to the world view for both input methods.
	keg_button.reparent(workshop.mine_host)
	keg_button.custom_minimum_size = Vector2(128,48)
	keg_button.add_theme_font_size_override("font_size",12)
	keg_button.theme_type_variation = "EmberButton"
	keg_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	keg_button.offset_left = -148
	keg_button.offset_right = -16
	keg_button.offset_top = -56
	keg_button.offset_bottom = -8
	mine_guardian_button = Design.button(workshop.mine_host,"Guardian",_open_guardian,"QuietButton")
	mine_guardian_button.custom_minimum_size = Vector2(128,48)
	mine_guardian_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	mine_guardian_button.offset_left = 16
	mine_guardian_button.offset_right = 144
	mine_guardian_button.offset_top = -56
	mine_guardian_button.offset_bottom = -8
	# Guardian information is contextual rather than floating over mine targets.
	guardian_panel.reparent(workshop.tools_view)
	workshop.tools_view.move_child(guardian_panel,1)
	sigil_label.reparent(workshop.finds_view)
	refine_button.reparent(workshop.forge_actions)
	guide_toggle.reparent(workshop.tools_view)
	open_all_result.reparent(workshop.finds_view)
	workshop.sheet_moved.connect(_place_mine_overlays)
	menu_page.panel_requested.connect(_workshop_panel)
	tabs.tab_changed.connect(func(_index:int):_refresh_workshop.call_deferred())
	_adapt_layout()

# Keeps the rocks clear of what floats over the mine.
func _place_mine_overlays() -> void:
	mine_floor.side_lane = workshop.LANE if workshop.stacked else 0.0
	mine_floor.bottom_lane = 56 if keg_button.visible or mine_guardian_button.visible else 0

func _adapt_layout() -> void:
	if workshop == null:
		return
	compact = size.x < 1000
	workshop._arrange()
	_keep_section_shown()

# A section's own screen is empty beside the mine: a turn or resize shows its tab of the panel instead.
func _keep_section_shown() -> void:
	var current: String = _current_screen()
	if not workshop.stacked and current in Screens.MINE:
		_workshop_panel(Screens.MINE_TITLES[current])

# A Menu entry for one section of the mine: its own screen on a phone, a tab of the panel beside the mine elsewhere.
func _workshop_panel(tab: String) -> void:
	if not workshop.stacked:
		_open_screen("excavation")
	workshop.open_panel(tab)
	_refresh_workshop()

func _workshop_screen(id: String) -> void:
	workshop.close_panel()
	if id == "":
		tabs.current_tab = Screens.IDS.size()
	else:
		_open_screen(id)
	_refresh_workshop()

func _workshop_guide() -> void:
	if session.guide.step() in [session.guide.BAR,session.guide.PICK,session.guide.CACHE,session.guide.DRILL] and session.guide.destination(session) == "Excavation":
		_workshop_screen("excavation")
		workshop.open_panel("Finds" if session.guide.step() == session.guide.CACHE else "Tools")
		workshop._show_equipment("Upgrades")
		var target: Control = workshop.upgrade_cards.pickaxe.buy
		if session.guide.step() == session.guide.BAR:
			target = refine_button
		elif session.guide.step() == session.guide.CACHE:
			target = workshop.find_buttons.cache
		elif session.guide.step() == session.guide.DRILL:
			target = workshop.auto_button if session.mining.automation_unlocked() else workshop.research_auto
		target.grab_focus.call_deferred()
	else:
		_guide_action()
	_refresh_workshop()

func _workshop_find(kind: String) -> void:
	match kind:
		"cache": _open_cache()
		"coffer": _open_coffer()
		"geode": _open_screen("geodes")
		"all": _open_all()
	_refresh_workshop()

func _refresh() -> void:
	super._refresh()
	_refresh_workshop()

func _refresh_workshop() -> void:
	if workshop == null:
		return
	var current: String = _current_screen()
	# The pages host owns visibility; leave TabContainer itself visible.
	workshop.refresh(session,current,status.text,page_context.text,save_notice if not can_save else ("Save failed · open Settings to retry" if save_failed else ""),_working_text(current))
	mine_guardian_button.visible = current == "excavation" and not workshop.panel_shown() and (session.guardians.fight() > 0 or session.guardians.done() or session.mining.deepest() > 1)
	# A quiet button reads as disabled, so a waiting guardian turns it hot.
	var waiting: bool = session.guardians.reached(session) or session.guardians.fight() > 0
	mine_guardian_button.theme_type_variation = "EmberButton" if waiting else "QuietButton"
	mine_guardian_button.tooltip_text = "View guardian roster" if session.guardians.done() else ("Open the active guardian fight" if session.guardians.fight()>0 else "Inspect the guardian on floor %d" % Guardians.floor_of(session.guardians.target()))
	menu_page.show_panels(workshop.stacked, session.guardians.reached(session), not (workshop.find_buttons.cache.disabled and workshop.find_buttons.coffer.disabled))
	# The panel's own notice line is out of sight while it is closed.
	mine_floor.draws_notice = workshop.stacked and not workshop.panel_open
	_place_mine_overlays()
	workshop.event_note.text = mine_floor.notice if mine_floor.notice_left > 0 else ""
	workshop.event_note.visible = not workshop.event_note.text.is_empty()

func _refresh_context() -> void:
	super._refresh_context()
	# Keep presentation updates outside TabContainer's tab_changed signal.
	_refresh_workshop.call_deferred()
