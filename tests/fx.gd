extends SceneTree
# Shader overlays: the quality setting and Reduced motion reach every overlay.
# tests/fx_compile.gd compiles the shaders on a real renderer.
const Fx = preload("res://art/fx.gd")
var failures: Array[String] = []

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func _initialize() -> void:
	var host := Control.new()
	root.add_child(host)
	var fog := Fx.overlay(host, "fog")
	var embers := Fx.overlay(host, "embers")
	var material := embers.material as ShaderMaterial
	check(fog.visible and embers.visible, "low is the default and shows both")
	check(embers.mouse_filter == Control.MOUSE_FILTER_IGNORE, "overlays take no input")
	Fx.set_quality("high")
	check(material.get_shader_parameter("ember_density") == 14.0, "high raises the ember count")
	Fx.set_quality("off")
	check(not fog.visible and not embers.visible, "off hides both")
	Fx.set_quality("nonsense")
	check(Fx.quality == "low" and fog.visible, "unknown values fall back to low")
	Fx.set_reduced(true)
	check(material.get_shader_parameter("motion") == 0.0, "reduced motion freezes the shader clock")
	Fx.set_reduced(false)
	check(material.get_shader_parameter("motion") == 1.0, "motion returns")
	host.free()
	Fx.refresh()
	check(Fx._overlays.is_empty(), "freed overlays are dropped")
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "fx", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)
