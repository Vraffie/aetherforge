extends VBoxContainer
# Three views. Reforge shows what it pays, loses and keeps, and asks twice before
# doing it. Heirlooms and the Bench are where the Temper it pays is spent; the
# Bench also holds the settings of automatic Reforge.
signal reforge_requested(revision: String)
signal unlock_requested
signal upgrade_requested(id: String)
signal great_requested(id: String)
signal tier_requested(id: String)
signal bench_requested(id: String)
signal auto_requested(on: bool, player_level: int, minutes: int)
signal auto_carve_requested(on: bool)
signal auto_throw_requested(on: bool)
const Design = preload("res://ui/design.gd")
const Bench = preload("res://domains/prestige/bench.gd")
const Ladder = preload("res://domains/mining/ladder.gd")
const GuardianPanel = preload("res://ui/guardian_panel.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
const Icon = preload("res://art/icon.gd")
const AdaptiveRow = preload("res://ui/adaptive_row.gd")
const Palette = preload("res://art/palette.gd")
const Save = preload("res://persistence/excavation_save.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")
const ContentCard = preload("res://ui/content_card.gd")
const BUYS_SHOWN: int = 4 # Purchases named in the preview before "and more".
var reforge_tab: Button
var heirloom_tab: Button
var reforge_view: VBoxContainer
var heirloom_view: VBoxContainer
var temper_label: Label
var offer_label: Label
var buys_label: Label
var losing_label: Label
var great_note: Label
var great_rows: Dictionary = {} # By Great Heirloom id, like rows.
var tier_rows: Dictionary = {} # By later Heirloom id, like rows.
var tier_notes: Dictionary = {} # By set number.
# Later sets reuse the picture of the first Heirloom that does the same kind of thing.
const KIND_ICONS := {"damage": "maul", "ore": "compass", "xp": "coal", "crew": "spring", "cogs": "ledger", "carve": "dowser", "throw": "lantern"}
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
var bench_tab: Button
var bench_view: VBoxContainer
var bench_label: Label
var bench_rows: Dictionary = {} # By Bench id: title, effect and buy.
var auto_status: Label
var auto_toggle: CheckButton
var carve_toggle: CheckButton # Under the Heirloom that carves veins on its own.
var throw_toggle: CheckButton # Under the Heirloom that throws full keg stores.
var level_label: Label
var lower_button: Button
var higher_button: Button
var wait_button: Button
var auto_level: int = 0 # The settings shown, to build a change from.
var auto_wait: int = 0
var armed: String = "" # Revision of the offer waiting to be confirmed.
var shown: Dictionary = {}

func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)
	var views := HBoxContainer.new()
	views.add_theme_constant_override("separation", 8)
	add_child(views)
	var group := ButtonGroup.new()
	reforge_tab = _view_button(views, group, show_view.bind(false))
	reforge_tab.text = "Reforge"
	heirloom_tab = _view_button(views, group, show_view.bind(true))
	bench_tab = _view_button(views, group, show_bench)
	bench_tab.text = "Bench"
	_build_reforge()
	_build_heirlooms()
	_build_bench()
	show_view(false)

func _view_button(parent: Control, group: ButtonGroup, action: Callable) -> Button:
	var button := Button.new()
	button.toggle_mode = true
	button.theme_type_variation = "TabButton"
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.button_group = group
	button.custom_minimum_size.y = 48
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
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
	var offer := ContentCard.add(text, "This Reforge", Palette.EMBER)
	temper_label = _text(offer, "", 14)
	offer_label = _text(offer, "", 16)
	buys_label = _text(offer, "", 14)
	var lose := ContentCard.add(text, "You lose", Palette.AMBER)
	losing_label = _text(lose, "", 14)
	_list(lose, Reforge.reset_text(), "–")
	var keep := ContentCard.add(text, "You keep", Palette.TEAL)
	_list(keep, Reforge.kept_text(), "+")
	notice_label = _text(text, "", 14)
	notice_label.visible = false
	start_button = _make_button(reforge_view, _arm)
	start_button.theme_type_variation = "PrimaryButton"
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
	unlock_button.theme_type_variation = "PrimaryButton"
	odds_label = _text(heirloom_view, "", 14)
	odds_label.add_theme_color_override("font_color", Palette.TEXT_DIM)
	news_label = _text(heirloom_view, "", 14)
	news_label.add_theme_color_override("font_color", Palette.TEAL)
	news_label.visible = false
	var list := _scrolling_list(heirloom_view, 6)
	var plain := ContentCard.add(list, "Heirlooms", Palette.AMBER)
	for id in PrestigeBalance.heirlooms:
		rows[id] = _build_row(plain, id, func(): upgrade_requested.emit(id))
	var great := ContentCard.add(list, "Great Heirlooms", Palette.VIOLET)
	great_note = _text(great, "", 14)
	great_note.add_theme_color_override("font_color", Palette.TEXT_DIM)
	for id in PrestigeBalance.great_heirlooms:
		great_rows[id] = _build_row(great, id, func(): great_requested.emit(id))
	for tier in PrestigeBalance.heirloom_tiers:
		var group := ContentCard.add(list, PrestigeBalance.heirloom_tiers[tier].title, Palette.TEAL)
		tier_notes[tier] = _text(group, "", 14)
		tier_notes[tier].add_theme_color_override("font_color", Palette.TEXT_DIM)
		for id in PrestigeBalance.tier_heirlooms:
			var entry: Dictionary = PrestigeBalance.tier_heirlooms[id]
			if entry.tier == tier:
				tier_rows[id] = _build_row(group, id, func(): tier_requested.emit(id), KIND_ICONS[entry.kind])
				if entry.kind == "carve":
					carve_toggle = _toggle(group, "Carve veins automatically", auto_carve_requested)
				elif entry.kind == "throw":
					throw_toggle = _toggle(group, "Throw full keg stores automatically", auto_throw_requested)

func _toggle(group: Control, label: String, wanted: Signal) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.text = label
	toggle.custom_minimum_size.y = 48
	toggle.mouse_filter = Control.MOUSE_FILTER_PASS
	toggle.toggled.connect(func(on: bool): wanted.emit(on))
	group.add_child(toggle)
	return toggle

func _build_bench() -> void:
	bench_view = _view()
	var held := HBoxContainer.new()
	held.add_theme_constant_override("separation", 8)
	bench_view.add_child(held)
	held.add_child(Icon.new("icon.temper", 28))
	bench_label = _text(held, "", 18)
	bench_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var list := _scrolling_list(bench_view, 6)
	var tools := ContentCard.add(list, "Bench", Palette.AMBER)
	for id in PrestigeBalance.bench:
		_build_bench_row(tools, id)
	var automatic := ContentCard.add(list, "Automatic Reforge", Palette.TEAL)
	auto_status = _text(automatic, "", 14)
	auto_toggle = CheckButton.new()
	auto_toggle.text = "Reforge automatically"
	auto_toggle.custom_minimum_size.y = 48
	auto_toggle.mouse_filter = Control.MOUSE_FILTER_PASS
	auto_toggle.toggled.connect(func(on: bool): auto_requested.emit(on, auto_level, auto_wait))
	automatic.add_child(auto_toggle)
	var floors := HBoxContainer.new()
	floors.add_theme_constant_override("separation", 8)
	automatic.add_child(floors)
	lower_button = _setting_button(floors, "–", func(): auto_requested.emit(auto_toggle.button_pressed, auto_level - 1, auto_wait))
	level_label = _text(floors, "", 14)
	level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	higher_button = _setting_button(floors, "+", func(): auto_requested.emit(auto_toggle.button_pressed, auto_level + 1, auto_wait))
	wait_button = _setting_button(automatic, "", func(): auto_requested.emit(auto_toggle.button_pressed, auto_level, Bench.WAITS[(Bench.WAITS.find(auto_wait) + 1) % Bench.WAITS.size()]))
	var note := _text(automatic, "It is the same Reforge as the button, so you lose and keep the same things, and it cannot be undone. It never runs while the game is closed. Switching it on or changing a setting restarts the wait.", 14)
	note.add_theme_color_override("font_color", Palette.TEXT_DIM)

func _setting_button(parent: Control, words: String, action: Callable) -> Button:
	var button := _make_button(parent, action)
	button.text = words
	button.custom_minimum_size = Vector2(72, 48)
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	return button

func _build_bench_row(parent: Control, id: String) -> void:
	var row := AdaptiveRow.new()
	row.add_theme_constant_override("separation", 8)
	row.custom_minimum_size.y = 56
	parent.add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	var title := _text(words, "", 16)
	var effect := _text(words, "", 14)
	effect.add_theme_color_override("font_color", Palette.TEXT_DIM)
	var buy := _make_button(row, func(): bench_requested.emit(id))
	buy.custom_minimum_size = Vector2(130, 48)
	buy.mouse_filter = Control.MOUSE_FILTER_PASS
	bench_rows[id] = {"title": title, "effect": effect, "buy": buy}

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

func _build_row(parent: Control, id: String, action: Callable, picture: String = "") -> Dictionary:
	# A button stacked under its words must sit nearer them than the next row.
	parent.add_theme_constant_override("separation", 14)
	var row := AdaptiveRow.new()
	row.add_theme_constant_override("separation", 4)
	row.custom_minimum_size.y = 56
	parent.add_child(row)
	# The picture stays beside its words on a phone, where the button drops below.
	var head := HBoxContainer.new()
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_theme_constant_override("separation", 8)
	row.add_child(head)
	var icon := Icon.new("heirloom." + (id if picture == "" else picture), 40)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(icon)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	head.add_child(words)
	var title := _text(words, "", 16)
	var effect := _text(words, "", 14)
	effect.add_theme_color_override("font_color", Palette.TEXT_DIM)
	var buy := _make_button(row, action)
	buy.custom_minimum_size = Vector2(130, 48)
	# Lets a drag that starts on a button scroll the list.
	buy.mouse_filter = Control.MOUSE_FILTER_PASS
	return {"icon": icon, "title": title, "effect": effect, "buy": buy}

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
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(action)
	parent.add_child(button)
	return button

# Leaving the Reforge view drops a half-made confirmation.
func show_view(heirlooms: bool) -> void:
	_switch(heirloom_view if heirlooms else reforge_view, heirloom_tab if heirlooms else reforge_tab)

func show_bench() -> void:
	_switch(bench_view, bench_tab)

func _switch(view: Control, tab: Button) -> void:
	disarm()
	for each in [reforge_view, heirloom_view, bench_view]:
		each.visible = each == view
	# Setting it this way also releases the other buttons in the group.
	tab.button_pressed = true
	news_label.visible = false

# Says what the last unlock gave.
func announce(id: String) -> void:
	news_label.text = "Unlocked: %s" % PrestigeBalance.heirlooms[id].title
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
	# Gaining a level changes the offer, so it has to be read again.
	if armed != "" and armed != shown.revision:
		disarm()
		_notice("The offer changed. Check it and choose again.")
	temper_label.text = "%s Temper unspent  ·  reforged %d %s\nTemper does nothing until you spend it on Heirlooms or the Bench." % [Design.full(session.prestige.temper()), session.prestige.reforges(), "time" if session.prestige.reforges() == 1 else "times"]
	if shown.available:
		offer_label.text = "Reforge now: +%s Temper, for %s unspent.\n%s" % [Design.full(shown.temper_gain), Design.full(shown.temper_after), _pay_words(session)]
	elif not Reforge.defense_ready(session):
		offer_label.text = "First Reforge: reach player level %d (%d/%d) and clear Bastion tier 1, wave 1." % [PrestigeBalance.gate_level, mini(session.player_level(), PrestigeBalance.gate_level), PrestigeBalance.gate_level]
	elif session.player_level() < PrestigeBalance.gate_level:
		offer_label.text = "Reach player level %d to Reforge. Current level: %d." % [PrestigeBalance.gate_level, session.player_level()]
	elif session.prestige.reforges() >= Reforge.COUNT_MAX:
		offer_label.text = "Reforge limit reached."
	else:
		offer_label.text = "Spend some Temper to make room for more."
	buys_label.visible = shown.available
	buys_label.text = _buy_words()
	losing_label.text = Reforge.losses(session, Design.full)
	start_button.disabled = not shown.available
	start_button.text = "Reforge for +%d Temper…" % shown.temper_gain if shown.available else "Reforge"
	confirm_button.text = "Confirm: reforge for +%d Temper" % shown.temper_gain
	_show_heirlooms(session)
	_show_great(session)
	_show_tiers(session)
	_show_bench(session)

# How the offer is made up, and the next level that would raise it.
func _pay_words(session) -> String:
	var words := "Your player level, %d, pays %d Temper" % [session.player_level(), shown.level_pay]
	if shown.bonus_percent > 0:
		words += ", and your +%d%% makes it %d" % [shown.bonus_percent, Reforge.temper_for(session.player_level(), session.prestige.heirlooms(), session.prestige.great_heirlooms(), session.prestige.reforges() == 0)]
	words += "."
	if shown.next_level > 0:
		words += " Level %d would pay %d." % [shown.next_level, shown.next_gain]
		if shown.next_level > session.level_limit():
			words += " Current level limit: %d." % session.level_limit()
	else:
		words += " No higher level pays more."
	return words

func _buy_words() -> String:
	var buys: Array = shown.buys
	if buys.is_empty():
		return "%s Temper buys nothing new yet. It is kept until you spend it." % Design.full(shown.temper_after)
	var words := "With %s Temper you could pay for any one of these:" % Design.full(shown.temper_after)
	for line in buys.slice(0, BUYS_SHOWN):
		words += "\n·  %s" % line
	if buys.size() > BUYS_SHOWN:
		words += "\n·  and %d more" % (buys.size() - BUYS_SHOWN)
	return words

func _show_tiers(session) -> void:
	var owned: Dictionary = session.prestige.tier_heirlooms()
	var rank: int = session.guardians.rank()
	for tier in tier_notes:
		var needed: int = PrestigeBalance.heirloom_tiers[tier].gate_rank
		var open := rank >= needed or Heirlooms.tier_count(owned, tier) > 0
		tier_notes[tier].text = "Pick any. This set multiplies on top of the others." if open else "Clear guardian rank %d to open these." % needed
	for id in tier_rows:
		var row: Dictionary = tier_rows[id]
		var entry: Dictionary = PrestigeBalance.tier_heirlooms[id]
		var table: Dictionary = PrestigeBalance.heirloom_tiers[entry.tier]
		var now := Heirlooms.level(owned, id)
		var price := Heirlooms.tier_price(owned, id)
		var open: bool = now > 0 or rank >= table.gate_rank
		row.icon.modulate.a = 1.0 if now > 0 else 0.35
		row.title.text = "%s  ·  %s" % [entry.title, "locked" if now == 0 else "level %d, full" % now if price < 0 else "level %d of %d" % [now, table.max]]
		row.title.add_theme_color_override("font_color", Palette.TEXT if open else Palette.TEXT_DIM)
		if now == 0:
			row.effect.text = "Level 1: " + Heirlooms.effect(id, 1)
		elif price < 0:
			row.effect.text = "Now: %s" % Heirlooms.effect(id, now)
		else:
			row.effect.text = "Now: %s\nNext: %s" % [Heirlooms.effect(id, now), Heirlooms.effect(id, now + 1)]
		AdaptiveRow.offer(row.buy, price >= 0)
		row.buy.disabled = not open or price < 0 or session.prestige.temper() < price
		row.buy.text = "Locked" if not open else "%s\n%d Temper" % ["Unlock" if now == 0 else "Raise", price] if price >= 0 else ""
	if carve_toggle != null:
		carve_toggle.visible = Heirlooms.carve_interval(owned) > 0
		carve_toggle.set_pressed_no_signal(session.prestige.auto_carve_on())
	if throw_toggle != null:
		throw_toggle.visible = Heirlooms.throws(owned)
		throw_toggle.set_pressed_no_signal(session.prestige.auto_throw_on())

func _show_great(session) -> void:
	var gate := Ladder.goal(session, Heirlooms.GREAT_GATE)
	great_note.text = "%s to open these." % gate if gate != "" else "Bought directly, in any order. Nothing here is random."
	for id in great_rows:
		var row: Dictionary = great_rows[id]
		var item: Dictionary = PrestigeBalance.great_heirlooms[id]
		var now := Heirlooms.level(session.prestige.great_heirlooms(), id)
		var price := Heirlooms.great_price(session.prestige.great_heirlooms(), id)
		row.icon.modulate.a = 1.0 if now > 0 else 0.35
		row.title.text = "%s  ·  %s" % [item.title, "locked" if now == 0 else "level %d, full" % now if price < 0 else "level %d of %d" % [now, item.max]]
		row.title.add_theme_color_override("font_color", Palette.TEXT_DIM if gate != "" else Palette.TEXT)
		if now == 0:
			row.effect.text = "Level 1: " + Heirlooms.effect(id, 1)
		elif price < 0:
			row.effect.text = "Now: %s" % Heirlooms.effect(id, now)
		else:
			row.effect.text = "Now: %s\nNext: %s" % [Heirlooms.effect(id, now), Heirlooms.effect(id, now + 1)]
		if gate != "":
			row.effect.text += "\n%s" % gate
		elif id == "lantern":
			var limit: int = Save.offline_limit(session)
			row.effect.text += "\nTime away now counts up to %d h %d min" % [limit / 3600, limit / 60 % 60]
		AdaptiveRow.offer(row.buy, price >= 0)
		row.buy.disabled = gate != "" or price < 0 or session.prestige.temper() < price
		row.buy.text = "Locked" if gate != "" else "%s\n%d Temper" % ["Unlock" if now == 0 else "Raise", price] if price >= 0 else ""

func _show_heirlooms(session) -> void:
	var owned: Dictionary = session.prestige.heirlooms()
	heirloom_tab.text = "Heirlooms"
	heirloom_tab.tooltip_text = "%s Temper" % Design.full(session.prestige.temper())
	held_label.text = "%s Temper to spend" % Design.full(session.prestige.temper())
	var price := Heirlooms.unlock_price(owned)
	var left := Heirlooms.locked(owned)
	unlock_button.disabled = price < 0 or session.prestige.temper() < price
	unlock_button.text = "Unlock an Heirloom  ·  %d Temper" % price if price >= 0 else "All Heirlooms unlocked"
	if owned.is_empty():
		odds_label.text = "The first is always the %s. Later unlocks are random." % PrestigeBalance.heirlooms[Heirlooms.FIRST].title
	elif left.size() > 1:
		odds_label.text = "Next: one of the %d locked, 1 in %d each. No repeats.\nEach unlock costs twice the one before." % [left.size(), left.size()]
	elif left.size() == 1:
		odds_label.text = "Next: the last one, %s." % PrestigeBalance.heirlooms[left[0]].title
	else:
		odds_label.text = "You own every Heirloom. Raise their levels."
	for id in rows:
		_show_row(rows[id], id, session)

func _show_row(row: Dictionary, id: String, session) -> void:
	var item: Dictionary = PrestigeBalance.heirlooms[id]
	var now := Heirlooms.level(session.prestige.heirlooms(), id)
	var price := Heirlooms.upgrade_price(session.prestige.heirlooms(), id)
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
	AdaptiveRow.offer(row.buy, price >= 0)
	row.buy.disabled = price < 0 or session.prestige.temper() < price
	row.buy.text = "Raise\n%d Temper" % price if price >= 0 else ""

func _show_bench(session) -> void:
	var bench = session.bench
	bench_label.text = "%s Temper to spend" % Design.full(session.prestige.temper())
	for id in bench_rows:
		var item: Dictionary = PrestigeBalance.bench[id]
		var row: Dictionary = bench_rows[id]
		var now: int = bench.level(id)
		var price: int = bench.price(id)
		row.title.text = "%s  ·  %s" % [item.title, "level %d of %d" % [now, item.max] if item.max > 1 else ("owned" if now > 0 else "not owned")]
		if now == 0 or item.max == 1:
			var words: String = Bench.effect(id, 1)
			row.effect.text = words.left(1).to_upper() + words.substr(1)
		elif price < 0:
			row.effect.text = "Now: %s" % Bench.effect(id, now)
		else:
			row.effect.text = "Now: %s\nNext: %s" % [Bench.effect(id, now), Bench.effect(id, now + 1)]
		var gate := Ladder.goal(session, "bench." + id) if now == 0 else ""
		if gate != "":
			row.effect.text += "\n%s" % gate
		row.buy.text = "Locked" if gate != "" else "%d Temper" % price if price >= 0 else "Complete"
		row.buy.disabled = gate != "" or price < 0 or session.prestige.temper() < price
	var owned: bool = bench.level("clockwork") > 0
	auto_level = bench.auto_level()
	auto_wait = bench.auto_wait()
	auto_toggle.set_pressed_no_signal(bench.auto_on())
	auto_toggle.disabled = not owned
	lower_button.disabled = not owned or auto_level <= Bench.level_low()
	higher_button.disabled = not owned or auto_level >= maxi(session.player_level(), session.level_limit())
	wait_button.disabled = not owned
	level_label.text = "Once player level %d is reached" % auto_level
	wait_button.text = "At least %d minutes apart  (tap to change)" % auto_wait
	var left: int = bench.waiting(session.clock.total())
	if not owned:
		var gate := Ladder.goal(session, "bench.clockwork")
		auto_status.text = "Locked: buy the %s." % PrestigeBalance.bench.clockwork.title if gate == "" else "Locked. %s, then buy the %s." % [gate, PrestigeBalance.bench.clockwork.title]
	elif not bench.auto_on():
		auto_status.text = "Off."
	elif left > 0:
		auto_status.text = "On. Waits %s more, then for level %d. Current level: %d." % [GuardianPanel.clock(left), auto_level, session.player_level()]
	else:
		auto_status.text = "On. Waiting for level %d. Current level: %d." % [auto_level, session.player_level()]
