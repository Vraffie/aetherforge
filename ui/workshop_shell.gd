extends Control
# Swiss industrial workshop shell. Presentation only; all mutations are requested as actions.
signal screen_requested(id: String)
signal action_requested(action: String, args: Dictionary)
signal find_requested(kind: String)
signal guide_requested
signal sheet_moved
const P = preload("res://art/palette.gd")
const D = preload("res://ui/design.gd")
const PurchaseRow = preload("res://ui/purchase_row.gd")
const IconArt = preload("res://art/workshop_icon.gd")
const Materials = preload("res://content/materials.gd")
const Swing = preload("res://domains/mining/swing.gd")
const SWING_TIPS: Dictionary = {
	"swing": "How often a held pickaxe swings. Taps are not limited.",
	"sweep": "A swing also hits rocks in the square around its target, just as hard.",
	"aim": "One draw per swing. After twice the average wait, the next is certain.",
	"impact": "What a critical swing does, as a share of a normal one.",
}
const Upgrades = preload("res://domains/mining/upgrades.gd")
const Screens = preload("res://domains/screens.gd")
const Unlocks = preload("res://domains/unlocks.gd")
const Save = preload("res://persistence/excavation_save.gd")
const MineBalance = preload("res://content/balance/mine.gd")
const Gates = preload("res://content/region_gates.gd")
const DropBalance = preload("res://content/balance/drops.gd")
const UpgradeBalance = preload("res://content/balance/upgrades.gd")
const ProgressionBalance = preload("res://content/balance/progression.gd")
const MobileHud = preload("res://ui/mobile_hud.gd")
const ScreenButton = preload("res://ui/screen_button.gd")
const Bevel = preload("res://art/bevel.gd")
const ChestIcon = preload("res://art/icon.gd")
const BAR_HEIGHT := 64.0
const LANE := 56.0 # Beside the rocks on a phone, for the floating controls.
const SHEET_GAP := 6.0 # Around the panel when it is open on a phone.
const PAGE_GUTTER := 16 # On phones, the space beside every page but the mine.
const PILLARS: Array = [["excavation","mine","Mine"],["forge","forge","Forge"],["bastion","bastion","Bastion"],["research","research","Research"],["cultivation","garden","Garden"],["","archive","Archive"],["reforge","reforge","Reforge"]]
var mobile: bool = false
var stacked: bool = false
var pages_host: VBoxContainer
var gutters: Array[MarginContainer] = [] # Side space around every page but the mine.
var mine_host: Control
var inspector: PanelContainer
var world_frame: PanelContainer
var mine_title: Label
var clearance: ProgressBar
var milestone: Label
var detail: Label
var instruction: Label
var health_note: Label
var content: VBoxContainer
var root_column: VBoxContainer
var body: HBoxContainer
var work_area: BoxContainer
var rail: PanelContainer
var bottom: HBoxContainer
var hud: HBoxContainer
var hud_values: Dictionary = {}
var hud_items: Dictionary = {}
var buff: Label
var cap: Label
var rail_buttons: Dictionary = {}
var mobile_buttons: Dictionary = {} # Screen id, "" for the menu and "close".
var bar_spacers: Array[Control] = []
var top_frame: PanelContainer
var mobile_hud: MobileHud
var world_column: VBoxContainer
var floor_row: HBoxContainer
var floor_pad: VBoxContainer # The floating floor arrows.
var meters: VBoxContainer # The floating cache and coffer bars.
var meter_bars: Dictionary = {}
var inspector_scroll: ScrollContainer
var panel_open: bool = false # On a phone the panel is off the mine until Menu opens it.
var upgrade_cards: Dictionary = {}
var tools_view: VBoxContainer
var finds_view: VBoxContainer
var crew_view: VBoxContainer
var drawer_buttons: Dictionary = {}
var tabs_row: HBoxContainer
var drawer_stack: VBoxContainer
var screen_hosts: Dictionary = {} # Screen id to the page that holds that view on a phone.
var guide_button: Button
var equipment_buttons: Dictionary = {}
var equipment_category: String = "Upgrades"
var forge_actions: VBoxContainer
var forge_note: Label
var forge_bar: ProgressBar
var crew_note: Label
var claim_crew: Button
var auto_button: Button
var repeat_button: Button
var next_button: Button
var previous_button: Button
var find_buttons: Dictionary = {}
var find_tracks: Dictionary = {}
var open_waiting: Button
var research_auto: Button
var secondary_title: Label
var secondary_context: Label
var secondary_guide: Button
var secondary_header: VBoxContainer
var event_note: Label
var preparations: Label
var preparations_box: PanelContainer
var warning: Button
var safe_frame: MarginContainer
var _built: bool = false
var _automation_open: bool = false
var _mine_screen: bool = true
var _tab: String = "Tools"

func _ready() -> void:
	_build()
	_built = true
	resized.connect(_arrange)
	_arrange.call_deferred()

func _label(parent: Node, words: String = "", pixels: int = 14, color: Color = P.TEXT, numeric: bool = false) -> Label:
	var label := Label.new()
	label.text = words
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	if numeric:
		label.theme_type_variation = "Numbers"
	parent.add_child(label)
	return label

func _heading(parent: Node, words: String) -> Label:
	var label := _label(parent, words.to_upper(), 10)
	var font := FontVariation.new()
	font.base_font = load("res://art/fonts/Inter.ttf")
	font.spacing_glyph = 1
	font.variation_opentype = {"wght": 600.0}
	label.add_theme_font_override("font", font)
	return label

func _column(parent: Node, gap: int = 8) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", gap)
	parent.add_child(box)
	return box

func _row(parent: Node, gap: int = 8) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", gap)
	parent.add_child(box)
	return box

func _button(parent: Node, words: String, callback: Callable, role: String = "Button") -> Button:
	return D.button(parent, words, callback, role)

func _frame(parent: Node, fill: Color = P.NAVY, padding: int = 12) -> PanelContainer:
	var box := preload("res://art/theme.gd")._box(fill)
	box.set_content_margin_all(padding)
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", box)
	parent.add_child(panel)
	return panel

# A forged slab that meets the screen edge: square corners and no lip.
func _slab(padding: int) -> StyleBox:
	var box := Bevel.new(P.NAVY, 0.0)
	box.radius = 0
	box.set_content_margin_all(padding)
	return box

func _track(parent: Node, color: Color = P.TEAL) -> ProgressBar:
	var track := ProgressBar.new()
	track.custom_minimum_size.y = 2
	track.show_percentage = false
	track.add_theme_stylebox_override("fill", preload("res://art/forged_bar.gd").new(color))
	parent.add_child(track)
	return track

func _build() -> void:
	safe_frame = MarginContainer.new()
	add_child(safe_frame)
	safe_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe_frame.minimum_size_changed.connect(_refit, CONNECT_DEFERRED)
	root_column = _column(safe_frame, 0)
	mobile_hud = MobileHud.new()
	var hud_margin := MarginContainer.new()
	for edge in ["left", "right", "top", "bottom"]:
		hud_margin.add_theme_constant_override("margin_" + edge, 6 if edge in ["top", "bottom"] else 8)
	root_column.add_child(hud_margin)
	hud_margin.add_child(mobile_hud)
	mobile_hud.screen_requested.connect(func(id: String): screen_requested.emit(id))
	var top := _frame(root_column, P.NAVY, 0)
	top_frame = top
	top.custom_minimum_size.y = 40
	top.add_theme_stylebox_override("panel", _slab(0))
	hud = _row(top, 0)
	var monogram := _label(hud, "AF", 14, P.TEXT_DIM)
	monogram.custom_minimum_size.x = 56
	monogram.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	monogram.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	monogram.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud_items.brand = monogram
	for item in [["ore","ORE"],["bar","BARS"],["gold","GOLD"],["marks","MARKS"],["temper","TEMPER"],["floor","FLOOR"]]:
		var panel := _frame(hud, P.NAVY, 6)
		var hud_box := StyleBoxEmpty.new() # The top bar's own surface shows through.
		hud_box.set_content_margin_all(6)
		panel.add_theme_stylebox_override("panel",hud_box)
		var row := _row(panel, 5)
		var icon := IconArt.new(item[0], 14)
		icon.ink = P.VIOLET if item[0] == "temper" else P.TEXT_DIM
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
		var caption := _label(row, item[1].capitalize(), 11, P.TEXT_DIM)
		caption.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		caption.autowrap_mode = TextServer.AUTOWRAP_OFF
		panel.set_meta("caption", caption)
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hud_values[item[0]] = _label(row, "0", 14, P.TEXT, true)
		hud_values[item[0]].vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hud_values[item[0]].autowrap_mode = TextServer.AUTOWRAP_OFF
		hud_items[item[0]] = panel
	buff = _label(hud, "", 11, P.TEXT_DIM)
	buff.custom_minimum_size.x = 0
	buff.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cap = _label(hud, "", 11, P.TEXT_DIM, true)
	cap.custom_minimum_size.x = 150
	cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	body = _row(root_column, 0)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rail = _frame(body, P.NAVY, 0)
	rail.custom_minimum_size.x = 76
	rail.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var rail_column := _column(rail, 0)
	for item in PILLARS:
		rail_buttons[item[0]] = _nav_button(rail_column, item[0], item[1], item[2], true)
	content = _column(body, 0)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	warning = _button(content, "", func(): screen_requested.emit("settings"))
	warning.hide()
	secondary_header = _column(_gutter(content), 4)
	secondary_title = _label(secondary_header, "", 26)
	secondary_context = _label(secondary_header, "", 14, P.TEXT_DIM)
	secondary_guide = _button(secondary_header,"",func():guide_requested.emit(),"QuietButton")
	preparations_box = _frame(content, P.NAVY, 8)
	preparations = _label(preparations_box, "", 12, P.TEAL)
	preparations.custom_minimum_size.x = 280 # Wrapping at no width would measure it as very tall.
	preparations_box.hide()
	work_area = BoxContainer.new()
	work_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	work_area.add_theme_constant_override("separation", 0)
	content.add_child(work_area)
	_build_world()
	_build_inspector()
	var page_gutter := _gutter(content)
	page_gutter.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pages_host = _column(page_gutter)
	content.resized.connect(func(): _cap_page_width(page_gutter))
	pages_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom = _row(root_column, 0)
	_build_bar()

# Up to three pinned screens around the main menu, which stays in the middle,
# with a way back to the mine beside it.
func _build_bar() -> void:
	bottom.add_theme_constant_override("separation", 6)
	for id in Screens.IDS:
		_bar_button(id, "nav." + id, Screens.TITLES[id], func(): screen_requested.emit(id))
	_bar_button("", "nav.menu", "Menu", func(): screen_requested.emit(""))
	_bar_button("close", "", "Close", func(): screen_requested.emit("excavation"))
	var cross := IconArt.new("close", 24)
	cross.ink = P.TEXT
	mobile_buttons.close.add_child(cross)
	cross.set_anchors_preset(Control.PRESET_CENTER_TOP)
	cross.offset_left = -12
	cross.offset_right = 12
	cross.offset_top = 10
	cross.offset_bottom = 34
	for i in 4:
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bottom.add_child(spacer)
		bar_spacers.append(spacer)

func _bar_button(id: String, art_id: String, title: String, action: Callable) -> void:
	var button := ScreenButton.new(art_id, title, 24.0, BAR_HEIGHT)
	button.toggle_mode = true
	button.pressed.connect(action)
	button.fit_caption()
	bottom.add_child(button)
	mobile_buttons[id] = button

func _refresh_bar(model, current: String) -> void:
	var pins: Array = model.navigation.pins()
	var order: Array = []
	var away: bool = current != "excavation" or panel_shown()
	for place in [pins[0] if pins.size() > 0 else null, pins[1] if pins.size() > 1 else null, "", "close" if away else null, pins[2] if pins.size() > 2 else null]:
		order.append(mobile_buttons[place] if place != null else null)
	var spare := 0
	for i in order.size():
		if order[i] == null:
			order[i] = bar_spacers[spare]
			spare += 1
	# This runs on every game update, and hiding a button drops a press that has
	# started on it, so only what changes is touched.
	for child in bottom.get_children():
		child.visible = order.has(child)
	for i in order.size():
		bottom.move_child(order[i], i)
	for id in mobile_buttons:
		var button: ScreenButton = mobile_buttons[id]
		var screen: bool = Screens.IDS.has(id)
		var available: bool = not screen or Unlocks.open(model, id)
		button.disabled = not available
		button.set_greyed(not available)
		# The open panel was reached through the menu, which stays lit for it.
		var lit: bool = (id == "") if panel_shown() else (id == current or (id == "" and not pins.has(current)))
		button.set_pressed_no_signal(lit)
		button.tooltip_text = Unlocks.goal(model, id) if not available else button.caption.text
		var words := ""
		var colour := P.AMBER
		if screen and available and model.navigation.fresh().has(id):
			words = "New"
		elif screen and _status(model, id).a > 0:
			words = {"excavation":"Guardian", "forge":"Busy", "research":"Ready", "reforge":"Ready"}.get(id, "")
			colour = _status(model, id)
		elif id == "" and model.navigation.fresh().any(func(other): return not pins.has(other) and Unlocks.open(model, other)):
			words = "New"
		button.set_note(words, colour)

func _nav_button(parent: Node, id: String, icon_name: String, caption: String, desktop: bool) -> Dictionary:
	var button := _button(parent, "", func(): screen_requested.emit(id), "NavButton")
	button.custom_minimum_size = Vector2(72 if desktop else 48, 64)
	button.toggle_mode = true
	var column := _column(button, 4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var icon := IconArt.new(icon_name, 24)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(icon)
	var label := _label(column, caption, 11, P.TEXT_DIM)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.tooltip_text = caption
	button.set_meta("caption", caption)
	return {"button":button,"icon":icon,"label":label}

# On a wide desktop a page keeps a readable column and sits in the middle.
const PAGE_MAX_WIDTH: float = 900.0
func _cap_page_width(page_gutter: MarginContainer) -> void:
	var side: int = PAGE_GUTTER if page_gutter.get_meta("phone", false) else maxi(0, int((content.size.x - PAGE_MAX_WIDTH) / 2.0))
	for edge in ["left", "right"]:
		if page_gutter.get_theme_constant("margin_" + edge) != side:
			page_gutter.add_theme_constant_override("margin_" + edge, side)

func _gutter(parent: Node) -> MarginContainer:
	var gutter := MarginContainer.new()
	parent.add_child(gutter)
	gutters.append(gutter)
	return gutter

func _build_world() -> void:
	world_frame = _frame(work_area, P.VOID, 0)
	world_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var column := _column(world_frame, 0)
	world_column = column
	var header := _frame(column, P.NAVY, 12)
	var header_box := Bevel.new(P.NAVY, 3.0)
	header_box.radius = 0
	header_box.set_content_margin_all(12)
	header_box.content_margin_bottom = 14
	header.add_theme_stylebox_override("panel", header_box)
	var header_row := _row(header, 12)
	var title_column := _column(header_row, 2)
	mine_title = _label(title_column, "The Hollow", 20)
	detail = _label(title_column, "", 12, P.TEXT_DIM)
	var gate := _column(header_row, 5)
	gate.size_flags_horizontal = Control.SIZE_FILL
	gate.custom_minimum_size.x = 124
	milestone = _label(gate, "", 11, P.TEXT_DIM, true)
	milestone.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clearance = _track(gate, P.TEAL)
	mine_host = Control.new()
	mine_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(mine_host)
	floor_row = _row(column, 4)
	previous_button = _button(floor_row, "▲", func(): action_requested.emit("previous_floor",{}), "QuietButton")
	previous_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	previous_button.custom_minimum_size.x = 48
	instruction = _label(floor_row,"Hold a rock to mine",14,P.AMBER)
	instruction.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var inset := StyleBoxEmpty.new()
	inset.content_margin_left = 12
	instruction.add_theme_stylebox_override("normal", inset)
	guide_button = _button(floor_row,"→",func():guide_requested.emit(),"QuietButton")
	guide_button.custom_minimum_size.x = 48
	guide_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	next_button = _button(floor_row,"▼",func():action_requested.emit("next_floor",{}),"QuietButton")
	next_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	next_button.custom_minimum_size.x = 48
	_build_floating()

func _build_floating() -> void:
	floor_pad = VBoxContainer.new()
	floor_pad.add_theme_constant_override("separation", 8)
	mine_host.add_child(floor_pad)
	meters = VBoxContainer.new()
	meters.add_theme_constant_override("separation", 10)
	mine_host.add_child(meters)
	for kind in ["cache", "coffer"]:
		var button := _button(meters, "", open_panel.bind("Finds"))
		button.custom_minimum_size = Vector2(48, 128)
		button.tooltip_text = "Salvage Cache" if kind == "cache" else "Sigil Coffer"
		var art := ChestIcon.new("chest." + kind, 26.0)
		button.add_child(art)
		art.position = Vector2(11, 8)
		art.size = Vector2(26, 26)
		var track := ProgressBar.new()
		track.show_percentage = false
		track.fill_mode = ProgressBar.FILL_BOTTOM_TO_TOP
		track.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(track)
		track.position = Vector2(17, 40)
		track.size = Vector2(14, 60)
		meter_bars[kind] = track
		var caption := _label(button, "Cache" if kind == "cache" else "Coffer", 11, P.TEXT_DIM)
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption.autowrap_mode = TextServer.AUTOWRAP_OFF
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.position = Vector2(0, 104)
		caption.size = Vector2(48, 18)
	mine_host.resized.connect(_place_sheet)

func _build_inspector() -> void:
	inspector = _frame(work_area,P.NAVY,16)
	inspector.add_theme_stylebox_override("panel", _slab(16))
	var inspector_column := _column(inspector,12)
	# Beside the mine the panel keeps its tabs. On a phone each section is its own screen.
	tabs_row = _row(inspector_column,0)
	for title in ["Tools","Finds","Crew"]:
		var button := _button(tabs_row,title,_show_drawer.bind(title),"TabButton")
		button.toggle_mode = true
		drawer_buttons[title] = button
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	inspector_scroll = scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inspector_column.add_child(scroll)
	var stack := _column(scroll,16)
	drawer_stack = stack
	event_note = _label(stack,"",12,P.TEXT_DIM)
	event_note.hide()
	tools_view = _column(stack,4)
	var categories := _row(tools_view,0)
	for category in Upgrades.MENUS:
		var button := _button(categories, "Tools" if category == "Upgrades" else category, _show_equipment.bind(category), "TabButton")
		button.toggle_mode = true
		button.add_theme_font_size_override("font_size",12)
		equipment_buttons[category] = button
	_heading(tools_view, "Equipment")
	for id in UpgradeBalance.tracks:
		var purchase := PurchaseRow.new()
		tools_view.add_child(purchase)
		purchase.pressed.connect(func():action_requested.emit("buy_upgrade",{"id":id,"limit":1}))
		upgrade_cards[id] = {"card":purchase,"title":purchase.title,"level":purchase.rank,"delta":purchase.delta,"cost":purchase.cost,"reason":purchase.reason,"buy":purchase}
	var forge := _column(_frame(tools_view, P.NAVY, 0),8)
	_heading(forge,"Refining")
	forge_note = _label(forge,"",13,P.TEXT,true)
	forge_bar = _track(forge,P.EMBER)
	forge_actions = _column(forge,8)
	_button(forge,"Open Forge",func():screen_requested.emit("forge"),"QuietButton")
	health_note = _label(tools_view,"",12,P.TEXT_DIM,true)
	var control_row := _row(tools_view,8)
	repeat_button = _button(control_row,"Repeat floor",func():pass,"TabButton")
	repeat_button.toggle_mode = true
	repeat_button.toggled.connect(func(on:bool):action_requested.emit("set_repeat",{"on":on}))
	auto_button = _button(control_row,"Auto mine",func():pass,"TabButton")
	auto_button.toggle_mode = true
	auto_button.toggled.connect(func(on:bool):action_requested.emit("set_auto_mine",{"on":on}))
	research_auto = _button(tools_view,"",func():action_requested.emit("research_auto_mine",{}))
	finds_view = _column(stack,12)
	for item in [["cache","Salvage Cache"],["coffer","Sigil Coffer"],["geode","Geodes"]]:
		var card := _frame(finds_view)
		var card_box := Bevel.new(P.SLATE, 3.0)
		card_box.set_content_margin_all(12)
		card_box.content_margin_bottom = 15
		card.add_theme_stylebox_override("panel", card_box)
		var group := _column(card,8)
		_heading(group,item[1])
		find_tracks[item[0]] = _track(group,P.VIOLET if item[0] == "coffer" else P.TEAL)
		find_buttons[item[0]] = _button(group,"",func():find_requested.emit(item[0]))
	open_waiting = _button(finds_view,"Open all waiting",func():find_requested.emit("all"),"QuietButton")
	crew_view = _column(stack,12)
	_heading(crew_view,"Mining crew")
	crew_note = _label(crew_view,"",14,P.TEXT)
	claim_crew = _button(crew_view,"",func():action_requested.emit("buy_automaton",{}),"PrimaryButton")
	_button(crew_view,"Automaton foundry",func():screen_requested.emit("automatons"),"QuietButton")
	_show_drawer("Tools")
	_show_equipment("Upgrades")

func _show_equipment(category: String) -> void:
	equipment_category = category
	for id in equipment_buttons:
		equipment_buttons[id].set_pressed_no_signal(id == category)
	for id in upgrade_cards:
		upgrade_cards[id].card.visible = UpgradeBalance.tracks[id].menu == category and (id != "drill" or _automation_open)

# Shows the panel over the mine on a phone. Elsewhere it is always beside it.
func open_panel(title: String) -> void:
	if stacked and screen_hosts.has(title.to_lower()):
		screen_requested.emit(title.to_lower())
		return
	panel_open = true
	_show_drawer(title)
	_place_sheet()

func close_panel() -> void:
	if panel_open:
		panel_open = false
		_place_sheet()

func panel_shown() -> bool:
	return stacked and panel_open

func _show_drawer(title: String) -> void:
	_tab = title
	_place_views()
	for id in drawer_buttons:
		drawer_buttons[id].set_pressed_no_signal(id == title)

# `hosts` maps each section's screen id to the page that holds it on a phone.
func set_screen_hosts(hosts: Dictionary) -> void:
	screen_hosts = hosts
	_place_views()

# Beside the mine the three sections share the panel and one shows at a time. On a
# phone each lives on its own screen and the panel is not used.
func _place_views() -> void:
	if not _built or screen_hosts.is_empty():
		return
	tabs_row.visible = not stacked
	var views := {"Tools": tools_view, "Finds": finds_view, "Crew": crew_view}
	for title in views:
		var view: VBoxContainer = views[title]
		var host: Control = screen_hosts[title.to_lower()] if stacked else drawer_stack
		if view.get_parent() != host:
			view.reparent(host, false)
		view.visible = stacked or title == _tab

# A turned phone can leave the frame at the taller size it needed for a moment.
func _refit() -> void:
	if safe_frame.size != size:
		safe_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _arrange() -> void:
	if not _built:
		return
	mobile = size.x < 1000
	stacked = mobile and not (size.x >= 600 and size.y < 600)
	var insets := {"left":16,"right":16,"top":16,"bottom":16}
	if OS.has_feature("mobile"):
		insets = D.safe_margins(size, DisplayServer.screen_get_size(), DisplayServer.get_display_safe_area())
	for edge in insets:
		safe_frame.add_theme_constant_override("margin_"+edge,insets[edge]-16)
	rail.visible = not mobile
	bottom.visible = mobile
	top_frame.visible = not mobile
	mobile_hud.get_parent().visible = mobile
	for gutter in gutters:
		for edge in ["left", "right"]:
			gutter.add_theme_constant_override("margin_" + edge, PAGE_GUTTER if mobile else 0)
		gutter.set_meta("phone", mobile)
	_cap_page_width(pages_host.get_parent())
	work_area.vertical = stacked
	for key in hud_items:
		if hud_items[key].has_meta("caption"):
			hud_items[key].get_meta("caption").visible = not mobile
		hud_items[key].visible = key != "floor"
	buff.visible = not mobile and not buff.text.is_empty()
	cap.visible = not mobile
	_float_controls()
	if stacked:
		# The mine fills the screen and the panel opens over all of it.
		inspector.custom_minimum_size.x = 0
		world_frame.custom_minimum_size.y = 0
		world_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		world_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		# Allocate whole pixels before the HBox lays out its remaining space (4.4 rounds fractional minima).
		inspector.custom_minimum_size.x = roundf(clampf(size.x * 0.42, 300, 360) if mobile else clampf((size.x - 76) * 0.35, 360, 480))
		inspector.size_flags_horizontal = Control.SIZE_FILL
		inspector.size_flags_vertical = Control.SIZE_EXPAND_FILL
		world_frame.custom_minimum_size.y = 0
		world_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		world_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if is_inside_tree() and not get_tree().process_frame.is_connected(_refit):
		get_tree().process_frame.connect(_refit, CONNECT_ONE_SHOT)
	mine_title.add_theme_font_size_override("font_size",16 if mobile else 20)
	detail.visible = not mobile

# Moves the panel and floor arrows over the mine on a phone, and back.
func _float_controls() -> void:
	var sheet_parent: Node = mine_host if stacked else work_area
	if inspector.get_parent() != sheet_parent:
		inspector.reparent(sheet_parent, false)
		var box: StyleBox
		if stacked:
			box = Bevel.new(P.NAVY, 4.0)
			box.set_content_margin_all(10)
			box.content_margin_bottom = 14
		else:
			box = _slab(16)
		inspector.add_theme_stylebox_override("panel", box)
		if not stacked:
			inspector.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var arrows_parent: Node = floor_pad if stacked else floor_row
	if previous_button.get_parent() != arrows_parent:
		previous_button.reparent(arrows_parent, false)
		next_button.reparent(arrows_parent, false)
		if not stacked:
			floor_row.move_child(previous_button, 0)
		world_column.move_child(floor_row, 1 if stacked else 2)
	_place_views()
	_place_sheet()

# Each is set once to its final value: this runs on every game update.
func _show_floating() -> void:
	floor_pad.visible = stacked and not panel_open
	meters.visible = stacked and not panel_open
	inspector.visible = panel_open or not stacked

func _place_sheet() -> void:
	if not _built:
		return
	_show_floating()
	if not stacked or inspector.get_parent() != mine_host:
		sheet_moved.emit()
		return
	inspector.set_anchors_preset(Control.PRESET_FULL_RECT)
	inspector.offset_left = SHEET_GAP
	inspector.offset_right = -SHEET_GAP
	inspector.offset_top = SHEET_GAP
	inspector.offset_bottom = -SHEET_GAP
	floor_pad.position = Vector2(mine_host.size.x - 52, 12)
	floor_pad.size = Vector2(48, 104)
	meters.position = Vector2(4, 12)
	meters.size = Vector2(48, 266)
	for node in [floor_pad, meters, inspector]:
		node.move_to_front()
	sheet_moved.emit()

func refresh(model, current: String, caption: String, context: String, notice: String = "", working: String = "") -> void:
	if not _built:
		return
	_automation_open = model.mining.automation_unlocked()
	_mine_screen = current == "excavation"
	if not _mine_screen:
		close_panel()
	work_area.visible = _mine_screen
	pages_host.visible = not _mine_screen
	for gutter in gutters:
		gutter.visible = not _mine_screen
	secondary_header.visible = not _mine_screen
	secondary_title.text = caption
	secondary_context.text = context
	warning.text = notice
	warning.visible = notice != ""
	preparations.text = working
	preparations_box.visible = working != ""
	var tier: int = model.mining.tier()
	var amounts := {"ore":model.mining.ores()[tier],"bar":model.refinery.stock()[tier],"gold":model.market.balance(),"marks":model.bastion.marks(),"temper":model.prestige.temper(),"floor":model.mining.floor_number()}
	for key in amounts:
		hud_values[key].text = D.amount(amounts[key])
		hud_values[key].tooltip_text = str(amounts[key])
		if key in ["ore","bar"]:
			hud_items[key].tooltip_text = "%s %s · %s" % [Materials.ORES[tier], "ore" if key == "ore" else "bars", D.full(amounts[key])]
	var region: String = Gates.REGIONS[Gates.region_index_of_floor(model.mining.floor_number())].name
	mine_title.text = "%s  /  Floor %d" % [region if region != "Hollow" else "The Hollow", model.mining.floor_number()]
	detail.text = "%s · %d / %d floors reached" % [Materials.ORES[tier],mini(model.mining.deepest(),Gates.LAST_FLOOR),Gates.LAST_FLOOR]
	# A deep floor of a later region names its Hazard; its rule comes with the region's stage.
	# Emberdeep's Scald is live: the header says when a vent pauses automatic mining, or that
	# the ward guardian has answered it.
	var hazard: String = Gates.hazard_name(model.mining.floor_number())
	if hazard != "":
		detail.text += " · Hazard: %s" % hazard
		if Gates.region_index_of_floor(model.mining.floor_number()) == 1:
			if not Gates.scalds(model.mining.floor_number(), model.guardians.beaten()):
				detail.text += " (answered)"
			elif model.mining.scald_ticks() > 0:
				detail.text += " (venting)"
	detail.tooltip_text = Gates.REGIONS[Gates.region_index_of_floor(model.mining.floor_number())].hazard if hazard != "" else ""
	var broken: int = model.mining.nodes().filter(func(value):return value == 0).size()
	milestone.text = "%02d / 20 cleared" % broken
	clearance.value = broken * 5
	var guiding: bool = model.guide.step() < model.guide.DONE and not model.guide.paused()
	secondary_guide.visible = guiding
	secondary_guide.text = "Finish getting started" if guiding and model.guide.step() == model.guide.PREVIEW and current == "reforge" else ("Next · " + model.guide.TITLES[model.guide.step()] + " →" if guiding else "")
	secondary_guide.tooltip_text = model.guide.instruction(model) if guiding else ""
	instruction.text = model.guide.TITLES[model.guide.step()] if guiding else Materials.ORES[tier] + " ore"
	if guiding and model.guide.step() == model.guide.ORE:
		instruction.text = "Hold a rock · %d/5" % mini(5,model.chests.count("rocks"))
	guide_button.visible = guiding and (model.guide.destination(model) != "Excavation" or model.guide.step() in [model.guide.BAR,model.guide.PICK,model.guide.CACHE,model.guide.DRILL,model.guide.PREVIEW])
	instruction.tooltip_text = model.guide.instruction(model) if guiding else "Hold a rock to mine · arrow keys to select · Space to strike"
	guide_button.tooltip_text = instruction.tooltip_text
	if model.guardians.reached(model):
		instruction.text = "Guardian blocks descent · press Guardian"
	previous_button.disabled = model.mining.floor_number() <= 1
	next_button.disabled = not model.mining.can_descend()
	var working_now: int = model.ventures.farm.state_view().slots.size()
	buff.text = "" if working_now == 0 else "%d active preparation%s" % [working_now, "" if working_now == 1 else "s"]
	buff.tooltip_text = "Meals and tonics are made and used in Provisions"
	cap.text = "Away cap  %d h · %d%%" % [Save.offline_limit(model)/3600, ProgressionBalance.offline_percent]
	hud_items.floor.tooltip_text = cap.text
	mobile_hud.show_state(model)
	_refresh_bar(model, current)
	for set in [rail_buttons]:
		for id in set:
			var item: Dictionary = set[id]
			var available: bool = id == "" or (Screens.IDS.has(id) and Unlocks.open(model,id))
			item.button.disabled = not available
			item.button.tooltip_text = "Cultivation is not available yet" if id == "cultivation" and not Screens.IDS.has(id) else (Unlocks.goal(model,id) if id != "" and not available else str(item.button.get_meta("caption")))
			var selected: bool = id == current or (id == "" and not set.has(current))
			item.button.set_pressed_no_signal(selected)
			item.icon.ink = P.AMBER if selected else (P.TEXT_DIM if available else P.LOCKED)
			item.label.add_theme_color_override("font_color",P.AMBER if selected else (P.TEXT_DIM if available else P.LOCKED))
			item.icon.dot = _status(model,id)
			if item.icon.dot.a > 0:
				item.button.tooltip_text += " · " + {"excavation":"Guardian ready", "forge":"Refining in progress", "research":"Research affordable", "reforge":"Reforge available"}.get(id,"")
			item.icon.queue_redraw()
	_refresh_cards(model)
	_arrange()

func _refresh_cards(model) -> void:
	for id in upgrade_cards:
		var card: Dictionary = upgrade_cards[id]
		var level: int = model.level(id)
		var full: bool = level >= UpgradeBalance.tracks[id].max
		var after: int = level if full else level+1
		card.title.text = UpgradeBalance.tracks[id].title
		card.level.text = str(level)
		card.card.visible = UpgradeBalance.tracks[id].menu == equipment_category and (id != "drill" or model.mining.automation_unlocked())
		if id == "pickaxe":
			var now: float = model.strike_damage()
			var next: float = model.strike_damage_at(after)
			card.delta.text = "+%s mine power" % D.full(next-now)
			card.delta.tooltip_text = "%s → %s (+%.1f%%)" % [D.full(now),D.full(next),100.0*(next-now)/maxf(1.0,now)]
		elif id == "drill":
			var now: float = 20.0/model.strike_interval()
			var next: float = 20.0/maxi(MineBalance.strike_ticks_min,MineBalance.strike_ticks-after)
			card.delta.text = "+%.2f hits/s" % (next-now)
		elif id == "swing":
			card.delta.text = "+%.2f held swings/s" % (MineBalance.swing_rate_step/100.0)
		elif id == "sweep":
			card.delta.text = "+1 rock a swing"
		elif id == "aim":
			card.delta.text = "%d%% → %d%% critical" % [Swing.crit_chance(level),Swing.crit_chance(after)]
		elif id == "impact":
			card.delta.text = "+%d pp critical force" % MineBalance.crit_force_step
		elif id == "bellows":
			card.delta.text = "−%.2f s / batch" % (model.BELLOWS_TICKS/20.0)
		else:
			var effect: String = {"prospect":"ore modifier", "study":"XP modifier", "grease":"crew power", "salvage":"Cog modifier", "edge":"mine modifier", "seams":"ore modifier"}.get(id,"modifier")
			card.delta.text = "+10 pp %s" % effect
		var price: Dictionary = Upgrades.cost(id,mini(level,UpgradeBalance.tracks[id].max-1))
		var held: int = model.refinery.stock()[price.item]
		card.cost.text = "%d %s" % [price.amount,Materials.item_name(price.item,price.amount)]
		card.reason.text = "%s / %s held" % [D.amount(held),D.amount(price.amount)]
		card.buy.funding = minf(1, float(held)/price.amount)
		var can: bool = not full and model.plan(id,1).count > 0
		card.buy.disabled = not can
		card.buy.set_available(can, full)
		card.buy.tooltip_text = "%s %d → %d\n%s\nCost: %s %s · %s held" % [UpgradeBalance.tracks[id].title,level,after,card.delta.text,D.full(price.amount),Materials.item_name(price.item,price.amount),D.full(held)]
		if not full and not can and held >= price.amount:
			card.reason.text = "Level %d required" % Upgrades.unlock_level(id) if model.player_level() < Upgrades.unlock_level(id) else "Reach deeper floors"
		if id in SWING_TIPS:
			card.delta.tooltip_text = SWING_TIPS[id]
		elif id not in ["pickaxe","drill"]:
			card.delta.tooltip_text = "This is the change to this upgrade's own modifier, before other bonuses. pp = percentage points."
		if full:
			card.delta.text = "Maximum level"
			card.cost.text = "Complete"
			card.reason.text = "All ranks acquired"
	var left: int = model.refinery.remaining()
	forge_note.text = "%d bars · %04.1f s remaining" % [model.refinery.batch_size(),left/20.0] if left > 0 else "No batch in progress"
	forge_bar.value = 100.0*(model.refinery.duration()-left)/maxi(1,model.refinery.duration()) if left > 0 else 0
	health_note.text = "Mine power  %s    Ore / rock  %.2f\nPlayer level  %d" % [D.full(model.strike_damage()),model.mining.ore_percent()/100.0,model.player_level()]
	repeat_button.set_pressed_no_signal(model.mining.repeating())
	auto_button.set_pressed_no_signal(model.mining.auto_enabled())
	auto_button.visible = model.mining.automation_unlocked()
	research_auto.visible = not model.mining.automation_unlocked()
	research_auto.disabled = model.bastion.marks() < 10
	research_auto.text = "Automatic mining · 10 Marks" if model.bastion.marks() >= 10 else "Automatic mining · %d / 10 Marks" % model.bastion.marks()
	open_waiting.disabled = model.openable() == 0
	var counts := {"cache":model.chests.caches_ready(),"coffer":model.chests.coffers_ready(),"geode":model.geodes.waiting()}
	for key in counts:
		find_buttons[key].text = "Open %d waiting" % counts[key] if key != "geode" else "Inspect geodes · %d waiting" % counts[key]
		find_buttons[key].disabled = key != "geode" and counts[key] == 0
	find_tracks.cache.value = model.chests.cache_progress()*100
	find_tracks.coffer.value = model.chests.coffer_progress()*100
	for kind in meter_bars:
		meter_bars[kind].value = find_tracks[kind].value
	find_tracks.geode.value = model.geodes.count("dry")*100.0/DropBalance.geode_find_limit
	crew_note.text = "%d / %d automatons\n%s Cogs\n%s damage per automaton" % [model.automata.count(),model.automata.MAX_COUNT,D.full(model.automata.cogs()),D.full(model.automaton_damage(0))]
	var price: int = model.automata.automaton_price()
	claim_crew.text = "Claim free automaton" if model.automata.count() == 0 else "Recruit · %d Cogs" % price
	claim_crew.visible = price >= 0
	claim_crew.disabled = not Unlocks.open(model,"automatons") or model.automata.cogs() < price

func _status(model, id: String) -> Color:
	if id == "excavation" and model.guardians.reached(model) and model.guardians.refusal(model) == "":
		return P.EMBER
	if id == "forge" and model.refinery.remaining() > 0:
		return P.EMBER
	if id == "research" and Unlocks.open(model,id):
		for project in model.research.PROJECTS:
			if model.research.can_start(model,project.id):
				return P.VIOLET
	if id == "reforge" and preload("res://domains/prestige/reforge.gd").preview(model).available:
		return P.VIOLET
	return Color.TRANSPARENT
