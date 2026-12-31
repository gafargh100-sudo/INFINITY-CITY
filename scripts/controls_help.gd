extends CanvasLayer
## Shows the touch controls once, on the first launch.

const SEEN_PATH := "user://controls_help_seen"

func _ready() -> void:
	if FileAccess.file_exists(SEEN_PATH):
		queue_free()
		return
	layer = 50
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	var text := Label.new()
	text.text = "HOW TO PLAY\n\nLeft stick: move\nSwipe the screen: look around\nRUN, JUMP and MELEE: buttons on the right\nIn a car: stick steers, GAS and BRAKE drive"
	text.add_theme_font_size_override("font_size", 22)
	if not DisplayServer.is_touchscreen_available():
		text.text = "HOW TO PLAY\n\nW A S D or arrows: move and steer\nClick, then move the mouse: look around (Esc frees the mouse)\nShift: run    Space: jump    E: interact\nTab: phone    M: map    H: horn\nC: sit    Z: lie down\nF: melee    K: kick    B: block    X: dodge    Q: swap    R: reload"
	column.add_child(text)
	var close := Button.new()
	close.text = "GOT IT"
	close.custom_minimum_size = Vector2(0, 64)
	close.pressed.connect(_close)
	column.add_child(close)

func _close() -> void:
	var file := FileAccess.open(SEEN_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string("1")
		file.close()
	queue_free()
