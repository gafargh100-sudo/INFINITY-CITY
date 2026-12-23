extends CanvasLayer

func _ready() -> void:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(layer)
	_make_button(layer, "▲", "move_forward", 0.04, 0.70)
	_make_button(layer, "▼", "move_back", 0.04, 0.87)
	_make_button(layer, "◀", "move_left", 0.00, 0.785)
	_make_button(layer, "▶", "move_right", 0.08, 0.785)
	_make_button(layer, "JUMP", "jump", 0.86, 0.82, Vector2(112, 72))
	_make_button(layer, "TALK", "interact", 0.86, 0.64, Vector2(112, 62))
	_make_button(layer, "PHONE", "phone", 0.86, 0.48, Vector2(112, 62))

func _make_button(parent: Control, caption: String, action: String, x_anchor: float, y_anchor: float, custom_size: Vector2 = Vector2(64, 64)) -> void:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = custom_size
	button.anchor_left = x_anchor
	button.anchor_top = y_anchor
	button.anchor_right = x_anchor
	button.anchor_bottom = y_anchor
	button.offset_left = 0
	button.offset_top = 0
	button.offset_right = custom_size.x
	button.offset_bottom = custom_size.y
	button.add_theme_font_size_override("font_size", 18)
	button.modulate = Color(1, 1, 1, 0.82)
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	parent.add_child(button)
