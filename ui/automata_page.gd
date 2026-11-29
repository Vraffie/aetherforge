extends VBoxContainer
# The automatons: how many there are, which shell each wears, and what Cogs buy.
signal automaton_requested
signal upgrade_requested(id: String)
signal shell_requested(id: String)
signal wear_requested(unit: int, id: String)
const Swarm = preload("res://domains/automata/swarm.gd")
const Icon = preload("res://art/icon.gd")
const Palette = preload("res://art/palette.gd")
var cogs_label: Label
var info_label: Label
var rows: Array[HBoxContainer] = []
var icons: Array[Icon] = []
var names: Array[Label] = []
var wear_buttons: Array[Dictionary] = [] # One button per shell for each automaton.
var buy_button: Button
var upgrade_buttons: Dictionary = {}
var shell_buttons: Dictionary = {}

func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 6)
	cogs_label = _label(self, 20)
	info_label = _label(self, 14)
	info_label.add_theme_color_override("font_color", Palette.TEXT_DIM)
	for unit in range(Swarm.MAX_COUNT):
		var row := HBoxContainer.new()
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
		var choices := {}
		for id in Swarm.SHELLS:
			var button := _button(row, func(): wear_requested.emit(unit, id if wear_buttons[unit][id].button_pressed else ""))
			button.custom_minimum_size = Vector2(150, 48)
			button.toggle_mode = true
			choices[id] = button
		wear_buttons.append(choices)
	buy_button = _button(self, func(): automaton_requested.emit())
	_label(self, 14).text = "Upgrades (all automatons)"
	var upgrades := HBoxContainer.new()
	add_child(upgrades)
	for id in Swarm.TRACKS:
		var button := _button(upgrades, func(): upgrade_requested.emit(id))
		button.custom_minimum_size.y = 76
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		upgrade_buttons[id] = button
	_label(self, 14).text = "Shells (one of each; move it to any automaton)"
	var shells := HBoxContainer.new()
	add_child(shells)
	for id in Swarm.SHELLS:
		var button := _button(shells, func(): shell_requested.emit(id))
		button.custom_minimum_size.y = 76
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		shell_buttons[id] = button

func _label(parent: Control, font_size: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label

func _button(parent: Control, action: Callable) -> Button:
	var button := Button.new()
	button.custom_minimum_size.y = 48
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
		"reach": return "%d %s per swing" % [swarm.rocks_per_swing(), "rock" if swarm.reach == 0 else "rocks"]
	return ""

func show_state(s) -> void:
	var swarm = s.automata
	cogs_label.text = "Cogs: %d" % swarm.cogs
	info_label.text = "Automatons mine by themselves. Each rock they break brings Cogs; deeper floors give more." if swarm.count > 0 else "Automatons mine by themselves and bring back Cogs. Your first one is free."
	for unit in range(Swarm.MAX_COUNT):
		rows[unit].visible = unit < swarm.count
		if unit >= swarm.count:
			continue
		var worn: String = swarm.worn[unit]
		var art := "automaton." + (worn if worn != "" else "plain")
		if icons[unit].id != art:
			icons[unit].id = art
			icons[unit].queue_redraw()
		names[unit].text = "Automaton %d  ·  %d damage" % [unit + 1, s.automaton_damage(unit)]
		for id in Swarm.SHELLS:
			var button: Button = wear_buttons[unit][id]
			button.visible = swarm.shells.has(id)
			button.set_pressed_no_signal(worn == id)
			button.text = ("Wearing %s" if worn == id else "Wear %s") % Swarm.SHELLS[id].title
	var price: int = swarm.automaton_price()
	buy_button.visible = price >= 0
	buy_button.text = "Claim your first automaton (free)" if swarm.count == 0 else "Buy automaton %d  ·  %s" % [swarm.count + 1, _cog_text(price)]
	buy_button.disabled = swarm.cogs < price
	for id in Swarm.TRACKS:
		var cost: int = swarm.upgrade_price(id)
		var track: Dictionary = Swarm.TRACKS[id]
		var button: Button = upgrade_buttons[id]
		button.text = "%s %d/%d\n%s\n%s" % [track.title, swarm.level(id), track.max, _upgrade_effect(s, id), "Maxed" if cost < 0 else _cog_text(cost)]
		button.disabled = swarm.count == 0 or cost < 0 or swarm.cogs < cost
	for id in Swarm.SHELLS:
		var shell: Dictionary = Swarm.SHELLS[id]
		var button: Button = shell_buttons[id]
		var owned: bool = swarm.shells.has(id)
		button.text = "%s shell\n%s\n%s" % [shell.title, shell.effect, "Owned" if owned else _cog_text(Swarm.SHELL_PRICE)]
		button.disabled = owned or swarm.count == 0 or swarm.cogs < Swarm.SHELL_PRICE
