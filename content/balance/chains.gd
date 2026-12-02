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
