extends SceneTree
const Screens=preload("res://content/screens.gd")
var failures:Array[String]=[]
func check(ok:bool,label:String)->void:
	if not ok:failures.append(label)
func _initialize()->void:
	check(Screens.back_action(Screens.IDS[0],-1,0)=="menu","screen goes to menu")
	check(Screens.back_action("",-1,100)=="again","first Back on main asks again")
	check(Screens.back_action("",100,1500)=="leave","second Back within 2 s leaves")
	check(Screens.back_action("",100,2500)=="again","late second Back asks again")
	check(Screens.back_action(Screens.MINE[0],-1,0)=="again","mine page is a main page")
	for failure in failures:printerr(failure)
	print(JSON.stringify({"suite":"back_button","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)
