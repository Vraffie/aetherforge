extends RefCounted
## A combat observation copied at the existing guardian phase.
static func make(strike:float=0.0,interval:int=0,deepest:int=0,breaker:int=0,guardian:int=0)->Dictionary:
	return {"strike":strike,"interval":interval,"deepest":deepest,"breaker":breaker,"guardian":guardian}
static func ready(frame:Dictionary)->bool:
	return frame.has_all(["strike","interval","deepest","breaker","guardian"]) and frame.interval>0 and frame.deepest>0
