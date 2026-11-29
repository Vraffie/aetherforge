extends RefCounted
var wave: int = 1
var health: int = 100
var marks: int = 0
var power: int = 1
var running: bool = false
var elapsed: int = 0

func start() -> bool:
	if running:
		return false
	wave = 1
	health = 100
	elapsed = 0
	running = true
	return true

func advance(ticks: int) -> void:
	if not running:
		return
	elapsed += ticks
	while running and elapsed >= 100:
		elapsed -= 100
		health -= maxi(1, wave * 3 - power * 2)
		if health <= 0:
			health = 0
			running = false
		else:
			marks += wave
			wave += 1
