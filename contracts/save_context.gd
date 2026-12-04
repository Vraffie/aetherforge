extends RefCounted
## Per-operation capabilities. Loaded records are opaque passthrough values;
## only composition interprets their payload. No persistent provider references.
var _ports:Dictionary
func _init(ports:Dictionary={})->void:_ports=ports.duplicate()
func has(name:String)->bool:return _ports.get(name,Callable()).is_valid()
func snapshot(timestamp:int)->Dictionary:return _ports.snapshot.call(timestamp) if has("snapshot") else {}
func restore_state(state:Dictionary)->Dictionary:return _ports.restore.call(state) if has("restore") else {}
func restore_clock(record:Dictionary,total:int,away:int)->bool:return has("restore_clock") and _ports.restore_clock.call(record,total,away)==true
func record_ticks(record:Dictionary)->int:return int(_ports.record_ticks.call(record)) if has("record_ticks") else 0
func clock()->Dictionary:return _ports.clock.call() if has("clock") else {}
func ready()->bool:return clock().get("ready",false)==true and has("away") and has("advance") and has("credit_away")
func away(on:bool)->void:
	if has("away"):_ports.away.call(on)
func advance(ticks:int)->void:
	if has("advance"):_ports.advance.call(ticks)
# Time away in coarse steps: at least `wanted`, at most `most` ticks. Returns the
# ticks advanced, 0 when the port is missing.
func advance_away(wanted:int,most:int,engine:Dictionary)->int:return int(_ports.advance_away.call(wanted,most,engine)) if has("advance_away") else 0
func credit_away(ticks:int)->void:
	if has("credit_away"):_ports.credit_away.call(ticks)
func idle(seconds:int)->int:return int(_ports.idle.call(seconds)) if has("idle") else 0
# The main holdings, to compare before and after time away. Empty without the port.
func holdings()->Dictionary:return _ports.holdings.call() if has("holdings") else {}
# Records a finished absence in the Chronicle.
func chronicle(job:Dictionary)->void:
	if has("chronicle"):_ports.chronicle.call(job)
func copy_file(from:String,to:String)->bool:return has("copy") and _ports.copy.call(from,to)==true
func move_file(from:String,to:String)->bool:return has("move") and _ports.move.call(from,to)==true
