extends SceneTree
# Needs a real renderer: xvfb-run godot --rendering-driver opengl3 --script res://tests/fx_compile.gd
# Draws every shader once so that a compile error shows in the log and fails the run.
const Fx = preload("res://art/fx.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var host := Control.new()
	host.size = Vector2(390, 844)
	root.add_child(host)
	for kind in ["fog", "embers"]:
		for mode in ["low", "high"]:
			Fx.set_quality(mode)
			var rect := Fx.overlay(host, kind)
	for i in 3:
		await process_frame
	print(JSON.stringify({"suite": "fx_compile", "passed": true}))
	quit(0)
