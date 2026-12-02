extends SceneTree
## Fixture-only colour/grayscale review sheets and real mine screenshots.
## Future designs are art studies, not additional game content or unlocks.
const Shapes = preload("res://art/shapes.gd")
const Materials = preload("res://content/materials.gd")
const Palette = preload("res://art/palette.gd")

class Sheet extends Control:
	var studies: bool = false
	var grayscale: bool = false
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,size),Palette.NAVY)
		var font := preload("res://art/fonts/Inter.ttf")
		var title := "Future ore studies · individual identities · no gameplay unlocks" if studies else "The Hollow · material silhouettes at mine and inventory sizes"
		draw_string(font,Vector2(28,34),title,HORIZONTAL_ALIGNMENT_LEFT,-1,20,Palette.TEXT)
		var total := 120 if studies else Materials.ORES.size()
		var columns := 10 if studies else 5
		var cell := Vector2(140,135) if studies else Vector2(260,230)
		for i in range(total):
			var at := Vector2(28,58) + Vector2(i%columns,i/columns)*cell
			var id: String = "ore.study.material-%03d" % i if studies else Shapes.OreShapes.id_for(i)
			var center := at + Vector2(cell.x/2,65 if studies else 78)
			if grayscale:
				_draw_gray(id,center,40 if studies else 51)
			else:
				Shapes.draw(self,id,center,40 if studies else 51,0)
			if not studies:
				for j in range(3):
					var small := at + Vector2(67+j*62,155)
					if grayscale:
						_draw_gray(id,small,16 if j==0 else 23)
					else:
						Shapes.draw(self,id,small,16 if j==0 else 23,j+1)
			var label: String = "Study %03d" % (i+1) if studies else Materials.ORES[i]
			draw_string(font,at+Vector2(0,123 if studies else 206),label,HORIZONTAL_ALIGNMENT_CENTER,cell.x,14,Palette.TEXT)
	func _draw_gray(id: String, center: Vector2, radius: float) -> void:
		draw_set_transform(center,0,Vector2.ONE*radius)
		for part in Shapes.parts(id):
			var lum: float = part.fill.get_luminance()
			draw_colored_polygon(part.points,Color(lum,lum,lum,part.fill.a))
			if part.line.a>0:
				var edge: float = part.line.get_luminance()
				draw_polyline(part.loop,Color(edge,edge,edge,part.line.a),1.5/radius,true)
		draw_set_transform(Vector2.ZERO)

class MemorySave extends "res://persistence/excavation_save.gd":
	func open_slots(_slot: String, _older: Array[String], _time: int) -> Dictionary:
		return {"loaded":{},"can_save":false,"notice":""}

var destination: String

func _initialize() -> void:
	_run.call_deferred()

func _shot(name: String) -> void:
	for frame in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(destination.path_join(name+".png"))

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	destination = args[0] if not args.is_empty() else "/tmp/aetherforge-ores"
	DirAccess.make_dir_recursive_absolute(destination)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var sheet := Sheet.new()
	root.add_child(sheet)
	for studies in [false,true]:
		sheet.studies = studies
		root.size = Vector2i(1460,1700) if studies else Vector2i(1360,540)
		sheet.size = Vector2(root.size)
		for gray in [false,true]:
			sheet.grayscale = gray
			sheet.queue_redraw()
			await _shot(("future-ore-studies" if studies else "hollow-ores")+("-grayscale" if gray else ""))
	sheet.free()
	var main = load("res://ui/workshop.tscn").instantiate()
	main.codec = MemorySave.new()
	root.add_child(main)
	main.set_process(false)
	main.session.guide.restore(main.session.guide.encode().merged({"step":main.session.guide.DONE},true))
	preload("res://tests/component_fixture.gd").guardians(main.session.guardians,{"beaten":10})
	main.guardians_seen = 10
	main.session.apply_bonuses()
	for extent in [Vector2i(390,844),Vector2i(1440,810)]:
		root.size = extent
		for tier in range(Materials.ORES.size()):
			preload("res://tests/component_fixture.gd").mining(main.session.mining,{"floor_number":Materials.first_floor(tier)})
			preload("res://tests/component_fixture.gd").mining(main.session.mining,{"deepest":30})
			main.session.mining.reset_trial_nodes()
			main._refresh()
			await _shot("mine-%s-%d" % [Materials.ORES[tier].to_lower(),extent.x])
	root.size = Vector2i(390,844)
	main._workshop_screen("forge")
	await _shot("forge-ores-phone")
	main.free()
	quit()
