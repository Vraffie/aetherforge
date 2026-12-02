extends RefCounted
## Primitive guide observations; missing producers leave objectives unmet.
static func make(rocks:int=0,caches:int=0,bar:int=0,damage:int=0,crew:int=0,wave:int=0,marks:int=0,automation:bool=false,auto_on:bool=false)->Dictionary:
	return {"rocks":rocks,"caches":caches,"bar":bar,"damage":damage,"crew":crew,"wave":wave,"marks":marks,"automation":automation,"auto":auto_on}
