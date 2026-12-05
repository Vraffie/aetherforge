extends VBoxContainer
# The automatons: how many there are, which shell each wears, and what Cogs buy.
signal automaton_requested
signal upgrade_requested(id: String)
signal shell_requested(id: String)
signal wear_requested(unit: int, id: String)
const Design = preload("res://ui/design.gd")
const AdaptiveRow = preload("res://ui/adaptive_row.gd")
const Swarm = preload("res://domains/automata/swarm.gd")
const AutomataBalance = preload("res://content/balance/automata.gd")
const Icon = preload("res://art/icon.gd")
const Palette = preload("res://art/palette.gd")
var cogs_label: Label
var info_label: Label
var rows: Array[BoxContainer] = []
var icons: Array[Icon] = []
var names: Array[Label] = []
var wear_buttons: Array[Dictionary] = [] # One button per shell for each automaton.
var buy_button: Button
var upgrade_buttons: Dictionary = {}
var upgrade_details: Dictionary = {}
var shell_details: Dictionary = {}
var shell_buttons: Dictionary = {}
var shell_icons: Dictionary = {}

func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 6)
	cogs_label = _label(self, 20)
	cogs_label.hide() # Balance lives in the page header.
	info_label = _label(self, 14)
	info_label.add_theme_color_override("font_color", Palette.TEXT_DIM)
	for unit in range(Swarm.MAX_COUNT):
		var row := AdaptiveRow.new()
		row.custom_minimum_size.y = 48
		add_child(row)
		rows.append(row)
		var icon := Icon.new("automaton.plain", 44)
		row.add_child(icon)
		icons.append(icon)
		var title := _label(row, 16)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		names.append(title)
		var wrap := HFlowContainer.new()
		wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wrap.size_flags_stretch_ratio = 3.0
		row.add_child(wrap)
		var choices := {}
		for id in Swarm.SHELLS:
			var button := _button(wrap, func(): wear_requested.emit(unit, id if wear_buttons[unit][id].button_pressed else ""))
			button.custom_minimum_size = Vector2(108, 48)
			button.toggle_mode = true
			choices[id] = button
		wear_buttons.append(choices)
	buy_button = _button(self, func(): automaton_requested.emit())
	buy_button.theme_type_variation = "PrimaryButton"
	_label(self, 14).text = "Upgrades (all automatons)"
	var upgrades := Design.grid(self, 180, 3)
	for id in AutomataBalance.tracks:
		var body := Design.stack(upgrades)
		Design.line(body, AutomataBalance.tracks[id].title, "section")
		upgrade_details[id] = Design.line(body, "", "detail")
		var button := _button(body, func(): upgrade_requested.emit(id))
		button.custom_minimum_size.y = 48
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		upgrade_buttons[id] = button
	_label(self, 14).text = "Shells (one of each; move it to any automaton)"
	var shells := Design.grid(self, 150, 4)
	for id in Swarm.SHELLS:
		var body := Design.stack(shells)
		# The automaton in this shell stands beside the words, so the page grows no taller.
		var pair := HBoxContainer.new()
		pair.size_flags_vertical = Control.SIZE_EXPAND_FILL # Buy buttons in a row line up.
		body.add_child(pair)
		var figure := Icon.new("automaton." + id, 48)
		figure.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pair.add_child(figure)
		shell_icons[id] = figure
		var words := Design.stack(pair)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Design.line(words, Swarm.SHELLS[id].title, "section")
		shell_details[id] = Design.line(words, Swarm.shell_effect(id), "detail")
		var button := _button(body, func(): shell_requested.emit(id))
		button.custom_minimum_size.y = 48
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		shell_buttons[id] = button

func _label(parent: Control, font_size: int) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label

func _button(parent: Control, action: Callable) -> Button:
	var button := Button.new()
	button.custom_minimum_size.y = 48
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _cog_text(amount: int) -> String:
	return "free" if amount == 0 else "%d %s" % [amount, "Cog" if amount == 1 else "Cogs"]

func _upgrade_effect(s, id: String) -> String:
	var swarm = s.automata
	match id:
		"power": return "%d%% of pickaxe" % swarm.power_percent()
		"speed": return "swing every %.1f s" % (s.automaton_interval() / 20.0)
		"reach": return "Up to %d %s" % [swarm.rocks_per_swing(), "rock" if swarm.reach() == 0 else "rocks"]
	return ""

func show_state(s) -> void:
	var swarm = s.automata
	cogs_label.text = "Cogs: %s" % Design.full(swarm.cogs())
	info_label.text = "Automatons mine by themselves. Each rock they break brings Cogs; deeper floors give more." if swarm.count() > 0 else "Automatons mine by themselves and bring back Cogs. Your first one is free."
	for unit in range(Swarm.MAX_COUNT):
		rows[unit].visible = unit < swarm.count()
		if unit >= swarm.count():
			continue
		# With no shell owned the empty button box would still squeeze the name.
		(wear_buttons[unit].values()[0].get_parent() as Control).visible = not swarm.shells().is_empty()
		var worn: String = swarm.worn()[unit]
		var art := "automaton." + (worn if worn != "" else "plain")
		if icons[unit].id != art:
			icons[unit].id = art
			icons[unit].queue_redraw()
		names[unit].text = "Automaton %d  ·  %s damage" % [unit + 1, Design.full(s.automaton_damage(unit))]
		for id in Swarm.SHELLS:
			var button: Button = wear_buttons[unit][id]
			button.visible = swarm.shells().has(id)
			button.set_pressed_no_signal(worn == id)
			button.text = ("Wearing %s" if worn == id else "Wear %s") % Swarm.SHELLS[id].title
	var price: int = swarm.automaton_price()
	buy_button.visible = price >= 0
	buy_button.text = "Claim your first automaton (free)" if swarm.count() == 0 else "Buy automaton %d  ·  %s" % [swarm.count() + 1, _cog_text(price)]
	buy_button.disabled = swarm.cogs() < price
	for id in AutomataBalance.tracks:
		var cost: int = swarm.upgrade_price(id)
		var track: Dictionary = AutomataBalance.tracks[id]
		var button: Button = upgrade_buttons[id]
		upgrade_details[id].text = "Level %d/%d · %s" % [swarm.level(id), track.max, _upgrade_effect(s, id)]
		if id == "reach":
			upgrade_details[id].tooltip_text = "Hits the chosen rock and nearby live rocks. Distant rocks require a new walk."
			button.tooltip_text = upgrade_details[id].tooltip_text
		button.text = "Maxed" if cost < 0 else "Upgrade · " + _cog_text(cost)
		button.disabled = swarm.count() == 0 or cost < 0 or swarm.cogs() < cost
	for id in Swarm.SHELLS:
		var shell: Dictionary = Swarm.SHELLS[id]
		var button: Button = shell_buttons[id]
		var owned: bool = swarm.shells().has(id)
		button.text = "Owned" if owned else "Buy · " + _cog_text(AutomataBalance.shell_price)
		button.disabled = owned or swarm.count() == 0 or swarm.cogs() < AutomataBalance.shell_price
