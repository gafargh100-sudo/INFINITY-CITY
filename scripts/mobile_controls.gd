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
var _display: JoystickDisplay
var _touch_buttons: Array[Button] = []
var _touch_anchors: Array[float] = []
var _last_viewport_size := Vector2.ZERO

func _ready() -> void:
	add_to_group("mobile_movement_joystick")
	var control_layer := JoystickDisplay.new()
	_display = control_layer
	control_layer.theme = preload("res://scripts/infinity_city_theme.gd").create_theme()
	control_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(control_layer)
	control_layer.stick_center = _get_default_center()
	_make_button(control_layer, "JUMP", "jump", 0.86, 0.82, Vector2(112, 72))
	_make_button(control_layer, "TALK", "interact", 0.86, 0.64, Vector2(112, 62))
	_make_button(control_layer, "SHOOT", "shoot", 0.86, 0.46, Vector2(112, 62))
	control_layer.queue_redraw()

func _process(_delta: float) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	if viewport_size != _last_viewport_size:
		_last_viewport_size = viewport_size
		for i in range(_touch_buttons.size()):
			var button := _touch_buttons[i]
			var anchor := _touch_anchors[i]
			button.position = Vector2(viewport_size.x - button.custom_minimum_size.x - 18.0, clampf(viewport_size.y * anchor, 12.0, viewport_size.y - button.custom_minimum_size.y - 12.0))
		if is_instance_valid(_display):
			_display.queue_redraw()
	var modal_open := false
	for modal_node in get_tree().get_nodes_in_group("game_ui_modal"):
		var modal_control := modal_node as CanvasItem
		if is_instance_valid(modal_control) and modal_control.visible:
			modal_open = true
			break
	if is_instance_valid(_display):
		_display.visible = not modal_open

func _get_default_center() -> Vector2:
	var size := get_viewport().get_visible_rect().size
	return Vector2(112.0, size.y - 118.0)


func get_move_vector() -> Vector2:
	return _stick_vector if _active else Vector2.ZERO

func _input(event: InputEvent) -> void:
	if is_instance_valid(_display) and not _display.visible:
		return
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
	if is_instance_valid(_display):
		_display.stick_vector = _stick_vector
		_display.active = _active
		_display.queue_redraw()

func _release_stick() -> void:
	_touch_index = -1
	_mouse_active = false
	_active = false
	_stick_vector = Vector2.ZERO
	if is_instance_valid(_display):
		_display.stick_vector = Vector2.ZERO
		_display.active = false
		_display.queue_redraw()

func _make_button(parent: Control, caption: String, action: String, _x_anchor: float, y_anchor: float, custom_size: Vector2) -> void:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = custom_size
	button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var viewport_size := get_viewport().get_visible_rect().size
	button.position = Vector2(viewport_size.x - custom_size.x - 18.0, clampf(viewport_size.y * y_anchor, 12.0, viewport_size.y - custom_size.y - 12.0))
	_touch_buttons.append(button)
	_touch_anchors.append(y_anchor)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color(0.94, 0.97, 0.99))
	button.add_theme_color_override("font_hover_color", Color(0.22, 0.82, 0.74))
	button.add_theme_stylebox_override("normal", _touch_style(Color(0.025, 0.055, 0.08, 0.78), Color(0.25, 0.58, 0.62, 0.8)))
	button.add_theme_stylebox_override("hover", _touch_style(Color(0.06, 0.16, 0.18, 0.9), Color(0.22, 0.82, 0.74, 1.0)))
	button.add_theme_stylebox_override("pressed", _touch_style(Color(0.08, 0.25, 0.27, 0.96), Color(0.96, 0.72, 0.32, 1.0)))
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	parent.add_child(button)

func _touch_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style
