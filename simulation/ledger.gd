extends RefCounted
# The currencies, ore and bars the player holds, each under one stable id. Actions
# report what they used up and gave of these by comparing two readings.

static func balances(s) -> Dictionary:
	# Charge is the Bastion's run currency, counted in hundredths.
	var out := {"marks": s.bastion.marks(), "charge": s.bastion.charge(), "cogs": s.automata.cogs(), "gold": s.market.balance(), "temper": s.prestige.temper()}
	for tier in range(s.mining.ores().size()):
		out["ore:%d" % tier] = s.mining.ores()[tier]
	for item in range(s.refinery.stock().size()):
		out["bar:%d" % item] = s.refinery.stock()[item]
	for currency in s.ventures.CURRENCIES:
		out[currency] = s.ventures.held(currency)
	return out

# {"lost": {id: amount}, "gained": {id: amount}}, with only what changed. "Lost"
# covers both spending and what a Reforge clears.
static func changes(before: Dictionary, after: Dictionary) -> Dictionary:
	var lost := {}
	var gained := {}
	for id in before:
		var difference: int = after[id] - before[id]
		if difference < 0:
			lost[id] = -difference
		elif difference > 0:
			gained[id] = difference
	return {"lost": lost, "gained": gained}
