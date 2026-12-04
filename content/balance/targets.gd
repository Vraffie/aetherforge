extends RefCounted
## Pacing targets. Only the tools in tools/ read these; the game does not.
## Change a value and run tools/balance.sh report again.

# The floor a run is measured to.
static var target_floor := 30
# Minutes the first run should take. Judged for every policy named below.
# The calendar in tools/pacing.gd is the source: first Reforge in the second hour at the latest.
static var first_run_min := 45.0
static var first_run_max := 90.0
static var first_run_policies: Array[String] = ["active", "handoff"]
# Each later run, as a share of the one before it.
static var next_run_min := 0.75
static var next_run_max := 0.90
# The tapping player is too uneven to judge run against run.
static var ratio_policies: Array[String] = ["handoff"]
