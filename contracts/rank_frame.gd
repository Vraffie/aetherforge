extends RefCounted
## Detached prerequisite facts for permanent venture ranks.
static func make(screens: Dictionary, groups: Dictionary, shells: Array, titles: Dictionary) -> Dictionary:
	return {"screens":screens.duplicate(),"group_levels":groups.duplicate(),"shells":shells.duplicate(),"shell_titles":titles.duplicate()}
static func screen_open(frame: Dictionary, id: String) -> bool:
	var screens: Variant=frame.get("screens",{})
	return screens is Dictionary and screens.get(id,false)==true
static func group_levels(frame: Dictionary, id: String) -> int:
	var groups: Variant=frame.get("group_levels",{})
	var value: Variant=groups.get(id,0) if groups is Dictionary else 0
	return value if value is int else 0
static func has_shell(frame: Dictionary, id: String) -> bool:
	var shells: Variant=frame.get("shells",[])
	return shells is Array and shells.has(id)
static func shell_title(frame: Dictionary, id: String) -> String:
	var titles: Variant=frame.get("shell_titles",{})
	return str(titles.get(id,id)) if titles is Dictionary else id
