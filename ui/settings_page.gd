extends VBoxContainer
# Choices about the app, and the state of the save. The page only asks; the main
# screen does the work.
signal reduced_motion_changed(on: bool)
signal guide_requested
signal save_requested
signal speed_changed(on: bool)
const Design = preload("res://ui/design.gd")
var motion_toggle: CheckButton
var guide_toggle: Button
var save_label: Label
var save_button: Button
var dev_button: Button

func _init() -> void:
	add_theme_constant_override("separation", Design.SPACE)
	Design.line(self, "Display", "section")
	motion_toggle = CheckButton.new()
	motion_toggle.custom_minimum_size.y = Design.TOUCH
	motion_toggle.text = "Reduced motion"
	motion_toggle.toggled.connect(func(on: bool): reduced_motion_changed.emit(on))
	add_child(motion_toggle)
	Design.line(self, "Stills the movement in the mine and the Bastion. Kept on this device.", "detail")
	Design.line(self, "Saving", "section")
	save_label = Design.line(self, "", "detail")
	save_button = Design.button(self, "Save now", func(): save_requested.emit())
	Design.line(self, "The game also saves every 30 seconds, when you leave it and after important choices.", "detail")
	Design.line(self, "Help", "section")
	guide_toggle = Design.button(self, "", func(): guide_requested.emit(), "QuietButton")

# Only for debug builds.
func add_developer(speed: int) -> void:
	Design.line(self, "Developer", "section")
	dev_button = Design.button(self, "Developer ×%d speed" % speed, func(): pass, "QuietButton")
	dev_button.toggle_mode = true
	dev_button.toggled.connect(func(on: bool): speed_changed.emit(on))
	Design.line(self, "Testing aid. Never saved, and it changes nothing while the game is closed.", "detail")

# `age` is the seconds since the last save made in this session, or -1 for none.
func show_save(can_save: bool, failed: bool, age: int, notice: String) -> void:
	save_button.disabled = not can_save
	save_button.text = "Try saving again" if failed else "Save now"
	if not can_save:
		save_label.text = "Saving is off, so this session will not be kept. %s" % notice
	elif failed:
		save_label.text = "The last save failed. Your earlier save is unchanged."
	elif age < 0:
		save_label.text = "Not saved yet in this session."
	elif age < 5:
		save_label.text = "Saved just now."
	elif age < 120:
		save_label.text = "Saved %d seconds ago." % age
	else:
		save_label.text = "Saved %d minutes ago." % (age / 60)
