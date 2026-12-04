extends VBoxContainer
# The market: the open contract, ore for sale, and gear bought with Gold. The
# chosen portion is only what the buttons will ask for. Reads the session and
# changes nothing.
signal sell_requested(tier: int, percent: int)
signal gear_requested(id: String)
signal contract_requested
const Design = preload("res://ui/design.gd")
const AdaptiveRow = preload("res://ui/adaptive_row.gd")
const Market = preload("res://domains/market/market.gd")
const Materials = preload("res://content/materials.gd")
const Palette = preload("res://art/palette.gd")
const ProgressionBalance = preload("res://content/balance/progression.gd")
var portion: int = 100
var gold_label: Label
var contract_label: Label
var contract_note: Label
var contract_button: Button
var portion_buttons: Dictionary = {} # Percent to button.
var sale_rows: Array[BoxContainer] = []
var sale_labels: Array[Label] = []
var sale_buttons: Array[Button] = []
var none_label: Label
var all_button: Button
var armed: bool = false # Selling everything takes a second tap.
var gear_labels: Dictionary = {}
var gear_buttons: Dictionary = {}
var _shown = null # The session last shown, for redrawing after a view change.

func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 6)
	gold_label = _line(self, 18, Palette.AMBER)
	gold_label.hide() # The page header carries the balance.
	_line(self, 16, Palette.TEAL, "Contract")
	contract_label = _line(self, 14, Palette.TEXT)
	contract_note = _line(self, 14, Palette.TEXT_DIM)
	contract_button = _button(self, func(): contract_requested.emit())
	_line(self, 16, Palette.TEAL, "Sell ore")
	var picks := HBoxContainer.new()
	add_child(picks)
	for percent in Market.PORTIONS:
		var pick := _button(picks, _choose.bind(percent))
		pick.text = "All" if percent == 100 else "%d%%" % percent
		pick.toggle_mode = true
		pick.theme_type_variation = "TabButton"
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		portion_buttons[percent] = pick
	none_label = _line(self, 14, Palette.TEXT_DIM, "No ore to sell.")
	for tier in range(Materials.BARS):
		var row := AdaptiveRow.new()
		add_child(row)
		sale_rows.append(row)
		var label := _line(row, 16, Palette.TEXT)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sale_labels.append(label)
		var button := _button(row, _sell.bind(tier))
		button.custom_minimum_size.x = 164
		sale_buttons.append(button)
	all_button = _button(self, _sell_all)
	all_button.theme_type_variation = "QuietButton"
	_line(self, 16, Palette.TEAL, "Gear")
	for id in ProgressionBalance.market_gear:
		var row := AdaptiveRow.new()
		add_child(row)
		var label := _line(row, 16, Palette.TEXT)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gear_labels[id] = label
		var button := _button(row, _buy.bind(id))
		button.custom_minimum_size.x = 164
		gear_buttons[id] = button
	_line(self, 12, Palette.TEXT_DIM, "A Reforge resets Gold, gear and filled contracts. Gold cannot be bought.")

func _line(parent: Control, font_size: int, color: Color, words: String = "") -> Label:
	var label := Label.new()
	label.text = words
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _button(parent: Control, action: Callable) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(72, 48)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _choose(percent: int) -> void:
	portion = percent
	armed = false
	if _shown != null:
		show_state(_shown)

func _sell(tier: int) -> void:
	armed = false
	sell_requested.emit(tier, portion)

func _sell_all() -> void:
	if not armed:
		armed = true
		show_state(_shown)
		return
	armed = false
	sell_requested.emit(-1, portion)

func _buy(id: String) -> void:
	armed = false
	gear_requested.emit(id)

static func gear_text(id: String, level: int) -> String:
	var info: Dictionary = ProgressionBalance.market_gear[id]
	var what: String = {"damage": "pickaxe damage", "ore": "ore from rocks", "xp": "XP"}[info.effect]
	return "%s  %d/%d\n+%d%% %s, +%d%% so far" % [info.title, level, info.max, info.amount, what, info.amount * level]

func show_state(s) -> void:
	_shown = s
	var market = s.market
	gold_label.text = "%d Gold" % market.balance()
	var size_now: int = market.order_size()
	if market.state_view().contracts >= ProgressionBalance.contract_max:
		contract_label.text = "Every contract is filled."
	else:
		contract_label.text = "Contract %d: deliver %d %s (you have %d)." % [market.state_view().contracts + 1, size_now, Materials.item_name(market.state_view().wanted, size_now), s.refinery.stock()[market.state_view().wanted]]
	contract_note.text = "Each filled contract adds %d%% pickaxe damage. Filled since the last Reforge: %d, for +%d%%." % [ProgressionBalance.contract_damage, market.state_view().contracts, ProgressionBalance.contract_damage * market.state_view().contracts]
	contract_button.text = "Deliver"
	contract_button.disabled = not market.can_fill(s)
	for percent in portion_buttons:
		portion_buttons[percent].set_pressed_no_signal(percent == portion)
	var total := 0
	var any := false
	for tier in range(Materials.BARS):
		var held: int = s.mining.ores()[tier]
		sale_rows[tier].visible = held > 0
		if held == 0:
			continue
		any = true
		var offer: Array[int] = market.quote(s, tier, portion)
		total += offer[1]
		sale_labels[tier].text = "%s ore: %s\n%d Gold each" % [Materials.ORES[tier], Design.full(held), ProgressionBalance.market_prices[tier]]
		sale_buttons[tier].text = "Sell %s for %s Gold" % [Design.full(offer[0]), Design.full(offer[1])]
		sale_buttons[tier].disabled = offer[0] == 0
	none_label.visible = not any
	if total == 0:
		armed = false
	all_button.visible = any
	all_button.disabled = total == 0
	all_button.text = "Tap again to sell every ore" if armed else "Sell from every ore for %s Gold" % Design.full(total)
	for id in ProgressionBalance.market_gear:
		var level: int = market.state_view().gear[id]
		gear_labels[id].text = gear_text(id, level)
		var cost: int = market.price(id)
		gear_buttons[id].text = "Full" if cost == 0 else "Buy for %s Gold" % Design.full(cost)
		gear_buttons[id].disabled = cost == 0 or market.balance() < cost
