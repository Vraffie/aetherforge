extends Control
# Covers the screen while time away is worked through. Takes all input, so
# nothing underneath can be pressed meanwhile. Changes nothing.
const Design = preload("res://ui/design.gd")
const ArtTheme = preload("res://art/theme.gd")
const Palette = preload("res://art/palette.gd")
var bar: ProgressBar
var detail: Label

func _init() -> void:
	theme = ArtTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = Palette.BACKDROP
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	var page := Design.stack(margin)
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	Design.line(page, "Catching up", "title")
	detail = Design.line(page, "", "detail")
	bar = ProgressBar.new()
	bar.max_value = 100
	page.add_child(bar)

func show_job(job: Dictionary) -> void:
	var minutes: int = int(job.get("away", job.seconds)) / 60
	detail.text = "Working through %d h %02d min away." % [minutes / 60, minutes % 60]
	var total: int = int(job.get("ticks", job.seconds * 20))
	bar.value = 100.0 * (total - job.left) / maxi(1, total)

func _input(_event: InputEvent) -> void:
	if is_inside_tree():
		get_viewport().set_input_as_handled()
