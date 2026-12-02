extends RefCounted
## Statistics owns these saved counters and the cycle baseline. Structural IDs:
## keep them unchanged so existing saves retain the same keys and values.
const ID: String = "statistics"
const SAVE_KEY: String = "stats"
const TOTALS: Array[String] = ["ore", "bars", "cogs", "marks", "temper"]
const CYCLE: Array[String] = ["ticks", "away", "rocks", "ore", "bars"]
