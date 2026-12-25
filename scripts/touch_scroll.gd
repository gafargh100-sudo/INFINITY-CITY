extends RefCounted
## Buttons, cards and bars stop touches by default, so a swipe that starts on
## one never reaches the ScrollContainer. Let those touches pass upward.

static func pass_drags_through(node: Node) -> void:
	if node is Control and node.mouse_filter == Control.MOUSE_FILTER_STOP:
		node.mouse_filter = Control.MOUSE_FILTER_PASS
	# Include built-in parts such as the text box inside a SpinBox.
	for child in node.get_children(true):
		pass_drags_through(child)
