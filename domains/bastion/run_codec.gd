extends RefCounted
## Compatibility dispatcher; validation stays inside the Bastion component.
const Content=preload("res://content/bastion_run.gd")
const SCHEMA=Content.SCHEMA
const MODE=Content.MODE
const RAID=Content.RAID
const VALUE_MAX=Content.VALUE_MAX
const DAMAGED=Content.DAMAGED
const UNSUPPORTED=Content.UNSUPPORTED
const SUMMARY_COUNTS=Content.SUMMARY_COUNTS
static func encode(b)->Dictionary:return b.encode_run()
static func restore(saved:Variant,b)->String:return b.restore_run(saved)
static func seed_cleared(b)->void:b.seed_cleared()
