extends CanvasLayer

const JOYSTICK_RADIUS := 76.0
const DEAD_ZONE := 0.10

class JoystickDisplay extends Control:
	var stick_center: Vector2 = Vector2.ZERO
	var stick_vector: Vector2 = Vector2.ZERO
	var active: bool = false

	func _draw() -> void:
		if not active:
			stick_center = Vector2(112.0, size.y - 118.0)
		var base_color := Color(0.06, 0.10, 0.15, 0.48)
		var rim_color := Color(0.78, 0.84, 0.9, 0.72)
		var knob_color := Color(0.93, 0.72, 0.32, 0.94)
		draw_circle(stick_center, 76.0, base_color)
		draw_arc(stick_center, 76.0, 0.0, TAU, 64, rim_color, 3.0, true)
		draw_circle(stick_center + stick_vector * 76.0, 31.0, knob_color)
		draw_arc(stick_center + stick_vector * 76.0, 31.0, 0.0, TAU, 48, Color(1, 1, 1, 0.9), 2.0, true)

var _stick_vector := Vector2.ZERO
var _touch_index := -1
var _mouse_active := false
var _active := false

func _ready() -> void:
	add_to_group("mobile_movement_joystick")
	var control_layer := JoystickDisplay.new()
	control_layer.theme = preload("res://scripts/infinity_city_theme.gd").create_theme()
	control_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(control_layer)
	control_layer.stick_center = _get_default_center()
	_make_button(control_layer, "JUMP", "jump", 0.86, 0.82, Vector2(112, 72))
	_make_button(control_layer, "TALK", "interact", 0.86, 0.64, Vector2(112, 62))
	_make_button(control_layer, "SHOOT", "shoot", 0.86, 0.46, Vector2(112, 62))
	control_layer.queue_redraw()

func _get_default_center() -> Vector2:
	var size := get_viewport().get_visible_rect().size
	return Vector2(112.0, size.y - 118.0)


func get_move_vector() -> Vector2:
	return _stick_vector if _active else Vector2.ZERO

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if _touch_index == -1 and event.position.distance_to(_get_default_center()) <= JOYSTICK_RADIUS * 1.75:
				_touch_index = event.index
				_active = true
				_update_stick(event.position)
				get_viewport().set_input_as_handled()
		elif event.index == _touch_index:
			_release_stick()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_update_stick(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _touch_index == -1 and event.position.distance_to(_get_default_center()) <= JOYSTICK_RADIUS * 1.75:
			_mouse_active = true
			_active = true
			_update_stick(event.position)
			get_viewport().set_input_as_handled()
		elif not event.pressed and _mouse_active:
			_mouse_active = false
			_release_stick()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _mouse_active:
		_update_stick(event.position)
		get_viewport().set_input_as_handled()

func _update_stick(position: Vector2) -> void:
	var joystick_offset := position - _get_default_center()
	var distance := joystick_offset.length()
	if distance > JOYSTICK_RADIUS:
		joystick_offset = joystick_offset.normalized() * JOYSTICK_RADIUS
	var raw_vector := joystick_offset / JOYSTICK_RADIUS
	_stick_vector = Vector2.ZERO if raw_vector.length() < DEAD_ZONE else raw_vector
	var display := get_child(0) as JoystickDisplay
	if is_instance_valid(display):
		display.stick_vector = _stick_vector
		display.active = _active
		display.queue_redraw()

func _release_stick() -> void:
	_touch_index = -1
	_mouse_active = false
	_active = false
	_stick_vector = Vector2.ZERO
	var display := get_child(0) as JoystickDisplay
	if is_instance_valid(display):
		display.stick_vector = Vector2.ZERO
		display.active = false
		display.queue_redraw()

func _make_button(parent: Control, caption: String, action: String, x_anchor: float, y_anchor: float, custom_size: Vector2) -> void:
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
	button.modulate = Color(1, 1, 1, 0.84)
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	parent.add_child(button)
