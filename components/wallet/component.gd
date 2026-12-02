extends RefCounted
## Venture currency owner. No Session, sibling, UI or saved-envelope dependency.
const Content=preload("res://content/wallet.gd")
var _state: Dictionary={}
func held(currency: String) -> int:
	return _state.get(currency,0)
func give(currency: String, amount: int) -> void:
	# Preserve legacy grant arithmetic and saturation, including zero entries.
	_state[currency]=held(currency)+mini(amount,Content.LIMIT-held(currency))
func take(currency: String, amount: int) -> bool:
	if amount<0 or held(currency)<amount: return false
	_state[currency]=held(currency)-amount
	return true
func view() -> Dictionary:
	return _state.duplicate()
func encode() -> Dictionary:
	var out: Dictionary={}
	for key in _state: out[key]=str(_state[key])
	return out
func restore(saved: Variant) -> void:
	# Original venture _counters semantics: replace, keep positive known IDs only.
	var restored: Dictionary={}
	if saved is Dictionary:
		for key in Content.CURRENCIES:
			var value: Variant=saved.get(key)
			if value is String and value.is_valid_int() and value.to_int()>0 and str(value.to_int())==value:
				restored[key]=value.to_int()
	_state=restored
func unlocked() -> bool:
	return true
func actions() -> Array[String]:
	return [] # Currency changes come from existing consumer actions through Game.act.
func advance(ticks: int, _away: bool = false) -> bool:
	return ticks>=0 # Balances have no independent production clock.
func reforge_policy() -> Dictionary:
	return {"kept":[Content.SAVE_KEY],"reset":[]}
