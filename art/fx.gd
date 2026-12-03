extends RefCounted
## Shader overlays, and the one setting that scales them. Quality is "off", "low"
## or "high"; Reduced motion freezes them on one frame. The shaders in
## art/shaders/ draw only on their own ColorRect, never read the screen and
## carry no loops, so the cheapest tier stays safe on a weak phone.
const MODES: Array[String] = ["off", "low", "high"]
const FOG = preload("res://art/shaders/af_cave_fog.gdshader")
const EMBERS = preload("res://art/shaders/af_ember_heat.gdshader")
## Per quality: ember cells, ember strength, fog density.
const TIERS: Dictionary = {
	"low": {"cells": 8.0, "strength": 0.9, "fog": 0.14},
	"high": {"cells": 14.0, "strength": 1.3, "fog": 0.22},
}

static var quality: String = "low"
static var reduced: bool = false
static var _overlays: Array = []

static func set_quality(value: String) -> void:
	quality = value if MODES.has(value) else "low"
	refresh()

static func set_reduced(value: bool) -> void:
	reduced = value
	refresh()

## A full-rect overlay on `parent`, kind "fog" or "embers", tinted with `tint`.
static func overlay(parent: Control, kind: String, tint: Color = Color.TRANSPARENT) -> ColorRect:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var material := ShaderMaterial.new()
	material.shader = FOG if kind == "fog" else EMBERS
	if tint.a > 0.0:
		material.set_shader_parameter("fog_color" if kind == "fog" else "ember_color", tint)
	rect.material = material
	rect.set_meta("fx_kind", kind)
	parent.add_child(rect)
	_overlays.append(weakref(rect))
	_style(rect)
	return rect

static func refresh() -> void:
	var live: Array = []
	for ref in _overlays:
		var rect = ref.get_ref()
		if rect != null:
			_style(rect)
			live.append(ref)
	_overlays = live

static func _style(rect: ColorRect) -> void:
	rect.visible = quality != "off"
	if quality == "off":
		return
	var tier: Dictionary = TIERS[quality]
	var material := rect.material as ShaderMaterial
	material.set_shader_parameter("motion", 0.0 if reduced else 1.0)
	if rect.get_meta("fx_kind") == "fog":
		material.set_shader_parameter("fog_density", tier.fog)
	else:
		material.set_shader_parameter("ember_density", tier.cells)
		material.set_shader_parameter("ember_strength", tier.strength)
