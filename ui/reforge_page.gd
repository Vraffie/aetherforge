extends VBoxContainer
# Two views. Reforge shows what it pays, loses and keeps, and asks twice before
# doing it. Heirlooms is where the Temper it pays is spent.
signal reforge_requested(revision: String)
signal unlock_requested
signal upgrade_requested(id: String)
const Reforge = preload("res://domains/prestige/reforge.gd")
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
const Icon = preload("res://art/icon.gd")
const Palette = preload("res://art/palette.gd")
var reforge_tab: Button
var heirloom_tab: Button
var reforge_view: VBoxContainer
var heirloom_view: VBoxContainer
var temper_label: Label
var offer_label: Label
var notice_label: Label
var warning_label: Label
var start_button: Button
var cancel_button: Button
var confirm_button: Button
var held_label: Label
var unlock_button: Button
var odds_label: Label
var news_label: Label
var rows: Dictionary = {} # By Heirloom id: icon, title, effect and buy.
var armed: String = "" # Revision of the offer waiting to be confirmed.
var shown: Dictionary = {}

func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)
	var views := HBoxContainer.new()
	views.add_theme_constant_override("separation", 8)
	add_child(views)
	var group := ButtonGroup.new()
	reforge_tab = _view_button(views, group, false)
	reforge_tab.text = "Reforge"
	heirloom_tab = _view_button(views, group, true)
	_build_reforge()
	_build_heirlooms()
	show_view(false)

func _view_button(parent: Control, group: ButtonGroup, heirlooms: bool) -> Button:
	var button := Button.new()
	button.toggle_mode = true
	button.button_group = group
	button.custom_minimum_size.y = 48
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(show_view.bind(heirlooms))
	parent.add_child(button)
	return button

func _view() -> VBoxContainer:
	var view := VBoxContainer.new()
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.add_theme_constant_override("separation", 8)
	add_child(view)
	return view

func _build_reforge() -> void:
	reforge_view = _view()
	# The text scrolls if it must, so the buttons never push the tabs off screen.
	var text := _scrolling_list(reforge_view, 8)
	temper_label = _text(text, "", 14)
	offer_label = _text(text, "", 16)
	var lose := _text(text, "You lose", 16)
	lose.add_theme_color_override("font_color", Palette.AMBER)
	_list(text, Reforge.RESET_TEXT, "–")
	var keep := _text(text, "You keep", 16)
	keep.add_theme_color_override("font_color", Palette.TEAL)
	_list(text, Reforge.KEPT_TEXT, "+")
	notice_label = _text(text, "", 14)
	notice_label.visible = false
	start_button = _make_button(reforge_view, _arm)
	# Cancel takes the first button's place, so a double tap cannot confirm.
	cancel_button = _make_button(reforge_view, disarm)
	cancel_button.text = "Keep digging"
	confirm_button = _make_button(reforge_view, _confirm)
	warning_label = _text(reforge_view, "This cannot be undone.", 14)
	disarm()

func _build_heirlooms() -> void:
	heirloom_view = _view()
	var held := HBoxContainer.new()
	held.add_theme_constant_override("separation", 8)
	heirloom_view.add_child(held)
	held.add_child(Icon.new("icon.temper", 28))
	held_label = _text(held, "", 18)
	held_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unlock_button = _make_button(heirloom_view, func(): unlock_requested.emit())
	odds_label = _text(heirloom_view, "", 14)
	odds_label.add_theme_color_override("font_color", Palette.TEXT_DIM)
	news_label = _text(heirloom_view, "", 14)
	news_label.add_theme_color_override("font_color", Palette.TEAL)
	news_label.visible = false
	var list := _scrolling_list(heirloom_view, 6)
	for id in Heirlooms.ITEMS:
		_build_row(list, id)

# A list that takes the height left over and scrolls past it.
func _scrolling_list(parent: Control, separation: int) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", separation)
	scroll.add_child(list)
	return list

func _build_row(parent: Control, id: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.custom_minimum_size.y = 56
	parent.add_child(row)
	var icon := Icon.new("heirloom." + id, 40)
	row.add_child(icon)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	var title := _text(words, "", 16)
	var effect := _text(words, "", 14)
	effect.add_theme_color_override("font_color", Palette.TEXT_DIM)
	var buy := _make_button(row, func(): upgrade_requested.emit(id))
	buy.custom_minimum_size = Vector2(130, 48)
	# Lets a drag that starts on a button scroll the list.
	buy.mouse_filter = Control.MOUSE_FILTER_PASS
	rows[id] = {"icon": icon, "title": title, "effect": effect, "buy": buy}

func _text(parent: Control, text_value: String, size_value: int) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", size_value)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

func _list(parent: Control, lines: Array[String], mark: String) -> void:
	for line in lines:
		_text(parent, "%s  %s" % [mark, line], 14)

func _make_button(parent: Control, action: Callable) -> Button:
	var button := Button.new()
	button.custom_minimum_size.y = 56
	button.pressed.connect(action)
	parent.add_child(button)
	return button

# Leaving the Reforge view drops a half-made confirmation.
func show_view(heirlooms: bool) -> void:
	disarm()
	reforge_view.visible = not heirlooms
	heirloom_view.visible = heirlooms
	# Setting it this way also releases the other button in the group.
	(heirloom_tab if heirlooms else reforge_tab).button_pressed = true
	news_label.visible = false

# Says what the last unlock gave.
func announce(id: String) -> void:
	news_label.text = "Unlocked: %s" % Heirlooms.ITEMS[id].title
	news_label.visible = true

func _arm() -> void:
	if shown.get("available", false):
		armed = shown.revision
		_notice("")
		_show_buttons()

# Hidden when empty, so it takes no room.
func _notice(words: String) -> void:
	notice_label.text = words
	notice_label.visible = words != ""

func disarm() -> void:
	armed = ""
	_show_buttons()

func _confirm() -> void:
	var seen := armed
	disarm()
	if seen != "":
		reforge_requested.emit(seen)

func _show_buttons() -> void:
	start_button.visible = armed == ""
	for control in [cancel_button, confirm_button, warning_label]:
		control.visible = armed != ""

func show_state(session) -> void:
	shown = Reforge.preview(session)
	# Digging deeper changes the offer, so it has to be read again.
	if armed != "" and armed != shown.revision:
		disarm()
		_notice("The offer changed. Check it and choose again.")
	temper_label.text = "%d Temper unspent  ·  reforged %d %s\nTemper does nothing until you spend it on Heirlooms." % [session.temper, session.reforges, "time" if session.reforges == 1 else "times"]
	if shown.available:
		offer_label.text = "Reforge now: +%d Temper, for %d unspent.\nThe deeper you dig, the more it pays." % [shown.temper_gain, shown.temper_after]
	elif not Reforge.defense_ready(session):
		offer_label.text = "First Reforge: reach floor %d (%d/%d) and clear Bastion tier 1, wave 1." % [Reforge.GATE_FLOOR, mini(session.mining.deepest, Reforge.GATE_FLOOR), Reforge.GATE_FLOOR]
	elif session.mining.deepest < Reforge.GATE_FLOOR:
		offer_label.text = "Reach floor %d to Reforge. Deepest so far: %d." % [Reforge.GATE_FLOOR, session.mining.deepest]
	elif session.reforges >= Reforge.COUNT_MAX:
		offer_label.text = "Reforge limit reached."
	else:
		offer_label.text = "Spend Temper on Heirlooms to make room for more."
	start_button.disabled = not shown.available
	start_button.text = "Reforge for +%d Temper…" % shown.temper_gain if shown.available else "Reforge"
	confirm_button.text = "Confirm: reforge for +%d Temper" % shown.temper_gain
	_show_heirlooms(session)

func _show_heirlooms(session) -> void:
	var owned: Dictionary = session.heirlooms
	heirloom_tab.text = "Heirlooms  ·  %d Temper" % session.temper
	held_label.text = "%d Temper to spend" % session.temper
	var price := Heirlooms.unlock_price(owned)
	var left := Heirlooms.locked(owned)
	unlock_button.disabled = price < 0 or session.temper < price
	unlock_button.text = "Unlock an Heirloom  ·  %d Temper" % price if price >= 0 else "All Heirlooms unlocked"
	if owned.is_empty():
		odds_label.text = "The first is always the %s. Later unlocks are random." % Heirlooms.ITEMS[Heirlooms.FIRST].title
	elif left.size() > 1:
		odds_label.text = "Next: one of the %d locked, 1 in %d each. No repeats.\nEach unlock costs twice the one before." % [left.size(), left.size()]
	elif left.size() == 1:
		odds_label.text = "Next: the last one, %s." % Heirlooms.ITEMS[left[0]].title
	else:
		odds_label.text = "You own every Heirloom. Raise their levels."
	for id in rows:
		_show_row(rows[id], id, session)

func _show_row(row: Dictionary, id: String, session) -> void:
	var item: Dictionary = Heirlooms.ITEMS[id]
	var now := Heirlooms.level(session.heirlooms, id)
	var price := Heirlooms.upgrade_price(session.heirlooms, id)
	row.icon.modulate.a = 1.0 if now > 0 else 0.35
	if now == 0:
		row.title.text = "%s  ·  locked" % item.title
		row.effect.text = "Level 1: " + Heirlooms.effect(id, 1)
	elif price < 0:
		row.title.text = "%s  ·  level %d, full" % [item.title, now]
		row.effect.text = "Now: %s" % Heirlooms.effect(id, now)
	else:
		row.title.text = "%s  ·  level %d of %d" % [item.title, now, item.max]
		row.effect.text = "Now: %s\nNext: %s" % [Heirlooms.effect(id, now), Heirlooms.effect(id, now + 1)]
	# Kept in place while hidden, so the text beside it does not rewrap.
	row.buy.modulate.a = 1.0 if price >= 0 else 0.0
	row.buy.disabled = price < 0 or session.temper < price
	row.buy.text = "Raise\n%d Temper" % price if price >= 0 else ""
