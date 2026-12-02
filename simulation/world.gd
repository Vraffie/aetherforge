extends RefCounted
## Composition for extracted owners. The legacy Session still composes owners
## not yet migrated; only this file constructs the Statistics component.
const Statistics = preload("res://components/statistics/component.gd")
const StatisticsFrame = preload("res://contracts/statistics_frame.gd")
static func create_statistics():
	return Statistics.new()
static func statistics_frame(ticks: int, away: int, rocks: int) -> Dictionary:
	return StatisticsFrame.make(ticks, away, rocks)
