extends RefCounted
# Supply-chain recipes that join existing stocks: Mossbinder here, later the Vent
# jacket, Banked fuel and Combustion tuning. The game only reads these. Tools may
# change single numbers for one run: set=chains.name:value. Changing a number never
# rejects a save or takes anything owned.

# --- tunable: Mossbinder (Farm bench) ------------------------------------------

# Lampmoss crops and Cinderite ore (the first ore tier) paid for one run.
# Raise: binder is slower to stock, so old Cinderite and Lampmoss keep their use.
static var binder_lampmoss: int = 2
static var binder_cinderite: int = 20
# Binder made by one run, and the bench time of a run in ticks (twenty a second).
static var binder_yield: int = 4
static var binder_ticks: int = 12000

# --- tunable: Vent jackets (Jobs, Workshop machines) ----------------------------

# Mossbinder (stocked) and Cogs paid for one jacket.
# Raise: jackets are slower to stock, so Banked fuel stays rarer.
static var jacket_binder: int = 2
static var jacket_cogs: int = 100
# Jackets one install makes.
static var jacket_yield: int = 1
# Install clocks in ticks (twenty a second): the first install, and every one after.
static var jacket_first_ticks: int = 576000
static var jacket_later_ticks: int = 288000

# --- tunable: Banked fuel (Jobs, Supplies fuel section) --------------------------

# One run takes one basic fuel, one Mossbinder and one jacket.
# Raise: Banked fuel is rarer, so each Combustion level takes longer to stock.
static var banked_fuel: int = 1
static var banked_binder: int = 1
static var banked_jackets: int = 1
# Banked fuel one run makes, and its clock in ticks (twenty a second): two hours.
static var banked_yield: int = 1
static var banked_ticks: int = 144000
# The Automatons tank: the most Banked fuel held, counting runs still to collect.
# A run that would not fit is not started, and nothing held is ever taken away.
static var banked_tank: int = 8

# --- tunable: Combustion tuning (Jobs, Machines section) -------------------------

# Levels of the track, and the automaton damage each gives, in percent. At level 0 it
# is exactly neutral. Raise the percent: Combustion is worth more.
static var combustion_levels: int = 24
static var combustion_percent: int = 1
# Install clocks in ticks: eight hours the first time, four hours every time after.
static var combustion_first_ticks: int = 576000
static var combustion_later_ticks: int = 288000
# Cost of level L: Banked fuel base + ceil(L / fuel_per); Cinderite bars ceil(L / cinder_per);
# Kilnsteel ceil(L / steel_per); and a later alloy ceil(L / alloy_per) from level 7 (Gravebrass),
# 13 (Wyrmglass) and 19 (Crownmetal). Raise a divisor: that part gets cheaper.
# The most Banked fuel one level may ask must stay within the tank, or it can never be paid.
static var combustion_fuel_base: int = 1
static var combustion_fuel_per: int = 6
static var combustion_cinder_per: int = 3
static var combustion_steel_per: int = 8
static var combustion_alloy_per: int = 6

static func _up(amount: int, per: int) -> int:
	return (amount + per - 1) / maxi(per, 1)

# What installing this level costs, as ledger inputs (level 1 is the first install).
static func combustion_inputs(level: int) -> Array:
	var lines: Array = [
		{"id": "banked", "amount": combustion_fuel_base + _up(level, combustion_fuel_per)},
		{"id": "bar0", "amount": _up(level, combustion_cinder_per)},
		{"id": "bar10", "amount": _up(level, combustion_steel_per)},
	]
	if level > 6:
		lines.append({"id": "bar%d" % (11 + mini((level - 7) / 6, 2)), "amount": _up(level, combustion_alloy_per)})
	return lines
