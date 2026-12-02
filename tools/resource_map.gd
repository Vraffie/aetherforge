extends SceneTree
## Read-only CLI: -- json [output] or -- markdown [output]. Run with scratch HOME/XDG.
const Catalog = preload("res://tools/resource_catalog.gd")
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var report := Catalog.new().build()
	var rendered := Catalog.markdown(report) if args.size()>0 and args[0]=="markdown" else JSON.stringify(report,"\t")+"\n"
	if args.size()>1:
		var file := FileAccess.open(args[1],FileAccess.WRITE)
		if file==null:
			printerr("Cannot write requested audit output")
			quit(1)
			return
		file.store_string(rendered)
	else: print(rendered)
	quit(0 if report.validation.is_empty() else 1)
