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
