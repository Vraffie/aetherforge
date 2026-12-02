extends RefCounted
## Package-only synthetic cursor fixture; forbidden in production.
static func patch(owner,updates:Dictionary)->void:
	if updates.has("accounted_until"):owner._accounted_until=int(updates.accounted_until)
	if updates.has("revision"):owner._revision=int(updates.revision)
