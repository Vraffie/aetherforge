extends VBoxContainer
# Research: the queue at the top, then a card per project with what it costs, what it
# needs and what it gives. Reads the session and changes nothing.
signal start_requested(id: String)
signal cancel_requested(id: String)
const Ladder = preload("res://domains/mining/ladder.gd")
const Design = preload("res://ui/design.gd")
const ContentCard = preload("res://ui/content_card.gd")
const AdaptiveRow = preload("res://ui/adaptive_row.gd")
const Research = preload("res://domains/research/research.gd")
const Materials = preload("res://content/materials.gd")
const Palette = preload("res://art/palette.gd")
const Save = preload("res://persistence/excavation_save.gd")
const ProgressionBalance = preload("res://content/balance/progression.gd")
const TICKS_PER_SECOND: int = 20
var queue_title: Label
var queue_rows: Array[BoxContainer] = []
var queue_labels: Array[Label] = []
var cancel_buttons: Array[Button] = []
var progress_bar: ProgressBar
var note_label: Label
var away_label: Label
var project_cards: Dictionary = {} # id -> ContentCard
var project_buttons: Dictionary = {} # id -> Button
var project_titles: Dictionary = {}
var project_details: Dictionary = {}
var project_labels: Dictionary = {} # id -> Label
var queued_ids: Array[String] = []
var armed: String = "" # A cancel that has been tapped once.

func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)
	var queue := ContentCard.new("Queue", Palette.TEAL)
	add_child(queue)
	queue_title = queue.heading
	for i in range(Research.QUEUE_MAX):
		var row := AdaptiveRow.new()
		queue.body.add_child(row)
		queue_rows.append(row)
		var label := _line(row, 14, Palette.TEXT)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		queue_labels.append(label)
		var button := Button.new()
		button.custom_minimum_size = Vector2(132, 48)
		button.pressed.connect(_cancel.bind(i))
		row.add_child(button)
		cancel_buttons.append(button)
		if i == 0:
			progress_bar = ProgressBar.new()
			progress_bar.show_percentage = false
			progress_bar.custom_minimum_size.y = 10
			progress_bar.max_value = 1000
			queue.body.add_child(progress_bar)
	note_label = _line(queue.body, 12, Palette.AMBER)
	away_label = _line(queue.body, 14, Palette.TEXT_DIM)
	Design.line(self, "Projects", "section")
	for project in Research.PROJECTS:
		var card := ContentCard.new(project.title, Palette.TEAL)
		add_child(card)
		project_cards[project.id] = card
		project_titles[project.id] = card.heading
		var row := AdaptiveRow.new()
		card.body.add_child(row)
		var words := Design.stack(row)
		words.add_theme_constant_override("separation", 4)
		var label := Design.line(words, "")
		project_labels[project.id] = label
		project_details[project.id] = Design.line(words, "", "detail")
		var button := Button.new()
		button.custom_minimum_size = Vector2(132, 48)
		button.pressed.connect(func(): start_requested.emit(project.id))
		row.add_child(button)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		project_buttons[project.id] = button

func _line(parent: Control, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

# Cancelling loses progress, so it takes a second tap.
func _cancel(index: int) -> void:
	if index >= queued_ids.size():
		return
	var id := queued_ids[index]
	if armed == id:
		armed = ""
		cancel_requested.emit(id)
	else:
		armed = id
		cancel_buttons[index].text = "Tap again"

# "2 h 5 min", "5 min" or "40 s" of play.
static func span(ticks: int) -> String:
	var seconds := (ticks + TICKS_PER_SECOND - 1) / TICKS_PER_SECOND
	if seconds < 60:
		return "%d s" % seconds
	var minutes := (seconds + 59) / 60
	if minutes < 60:
		return "%d min" % minutes
	return "%d h %d min" % [minutes / 60, minutes % 60] if minutes % 60 > 0 else "%d h" % (minutes / 60)

static func price_text(project: Dictionary) -> String:
	var parts: Array[String] = []
	for item in project.bars:
		parts.append("%d %s" % [project.bars[item], Materials.item_name(item, project.bars[item])])
	if project.marks > 0:
		parts.append("%d Marks" % project.marks)
	return " + ".join(parts)

static func title_list(ids: Array) -> String:
	return ", ".join(ids.map(func(id: String) -> String: return Research.find(id).title))

func show_state(s) -> void:
	var limit: int = Save.offline_limit(s)
	away_label.text = "Research survives a Reforge. Time away counts at %d%%, up to %d h %d min away." % [ProgressionBalance.offline_percent, limit / 3600, limit / 60 % 60]
	var research = s.research
	queued_ids.clear()
	for entry in research.state_view().queue:
		queued_ids.append(entry.id)
	if not queued_ids.has(armed):
		armed = ""
	queue_title.text = "Queue · %d of %d" % [queued_ids.size(), Research.QUEUE_MAX] if not queued_ids.is_empty() else "Choose your next discovery"
	progress_bar.visible = not queued_ids.is_empty()
	progress_bar.value = 0 if queued_ids.is_empty() else research.state_view().progress * 1000 / Research.ticks_for(queued_ids[0])
	note_label.text = ""
	for i in range(Research.QUEUE_MAX):
		queue_rows[i].visible = i < queued_ids.size()
		if i >= queued_ids.size():
			continue
		var id := queued_ids[i]
		var left: String = span(research.ticks_left()) + " left" if i == 0 else "waiting, " + span(Research.ticks_for(id))
		queue_labels[i].text = "%s: %s" % [Research.find(id).title, left]
		cancel_buttons[i].text = "Tap again" if armed == id else "Cancel"
		if armed == id:
			var others: Array = research.cancelled_with(id).slice(1)
			var warning: String = "" if others.is_empty() else " This also cancels %s." % title_list(others)
			var kept: String = "The price comes back." if research.state_view().queue[i].paid == s.prestige.reforges() else "Paid before a Reforge: the price does not come back."
			note_label.text = "Progress will be lost. %s%s" % [kept, warning]
	note_label.visible = note_label.text != ""
	for project in Research.PROJECTS:
		var id: String = project.id
		var need: Array = research.missing(id)
		var gate := Ladder.goal(s, "research." + id)
		var text := ""
		var button: Button = project_buttons[id]
		var label: Label = project_labels[id]
		if research.state_view().done.has(id):
			text += "Finished"
			button.text = "Done"
		else:
			text += "%s  ·  %s" % [price_text(project), span(Research.ticks_for(id))]
			if not need.is_empty():
				text += "\nNeeds %s" % title_list(need)
			if gate != "" and research.position(id) < 0:
				text += "\n%s" % gate
			if research.position(id) >= 0:
				button.text = "In queue"
			elif not need.is_empty() or gate != "":
				button.text = "Locked"
			elif research.state_view().queue.size() >= Research.QUEUE_MAX:
				button.text = "Queue full"
			else:
				button.text = "Research" if research.state_view().queue.is_empty() else "Add to queue"
		button.disabled = not research.can_start(s, id)
		var card = project_cards[id]
		var edge: Color = Palette.AMBER if research.state_view().done.has(id) else Palette.TEAL if need.is_empty() and gate == "" else Palette.TEXT_DIM
		if card.accent != edge:
			card.accent = edge
			card.queue_redraw()
		label.text = Research.effect_text(id)
		project_details[id].text = text
		project_titles[id].add_theme_color_override("font_color", Palette.TEXT if need.is_empty() and (gate == "" or research.state_view().done.has(id)) else Palette.TEXT_DIM)
