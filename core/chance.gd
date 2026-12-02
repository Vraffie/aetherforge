extends RefCounted
## Shared deterministic draws and bounded-chance math, extracted unchanged.
static func draw(seed_value: int, stream: String, number: int) -> int:
	return ("%d:%s:%d" % [seed_value, stream, number]).sha256_buffer().decode_u32(0) % 100

static func average_wait(percent: int, limit: int) -> float:
	var chance := percent / 100.0
	return (1.0 - pow(1.0 - chance, limit)) / chance
