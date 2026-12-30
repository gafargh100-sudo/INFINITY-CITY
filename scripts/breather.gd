class_name Breather
extends RefCounted

# Building the city takes a phone a long time. While the start screen is up, the
# builders pause here now and then so a frame can be drawn and Android sees an app
# that is still alive. Otherwise it returns at once.

static var staged := false
static var _last := 0


static func rest(node: Node) -> void:
	if not staged or Time.get_ticks_msec() - _last < 150:
		return
	await node.get_tree().process_frame
	_last = Time.get_ticks_msec()
