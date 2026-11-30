extends RefCounted
# Phones are only ever shown in portrait; tablets may rotate. The project setting
# locks portrait, and this opens rotation again on a screen big enough for a tablet.
const TABLET_SHORT_SIDE := 600.0 # Density-independent pixels.

static func wanted(pixels: Vector2i, dpi: int) -> int:
	if dpi > 0 and mini(pixels.x, pixels.y) * 160.0 / dpi >= TABLET_SHORT_SIDE:
		return DisplayServer.SCREEN_SENSOR
	return DisplayServer.SCREEN_PORTRAIT

static func lock_for_device() -> void:
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(wanted(DisplayServer.screen_get_size(), DisplayServer.screen_get_dpi()))
