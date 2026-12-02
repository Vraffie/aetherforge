extends RefCounted
# The Bastion run as it stands, saved exactly so that it can be resumed. Large
# numbers are text. Nothing is changed unless the whole block holds together.
const SCHEMA: int = 1
const MODE: String = "tier"
const RAID: String = "raid"
const VALUE_MAX: int = 1000000000000000 # Enemy health and damage stop here.
const DAMAGED: String = "damaged"
const UNSUPPORTED: String = "unsupported" # Rules or a layout this build lacks.

const SUMMARY_COUNTS: Array[String] = ["run", "kills", "base_ticks", "combat_ticks", "marks", "bars", "unspent", "health", "max_health"]
