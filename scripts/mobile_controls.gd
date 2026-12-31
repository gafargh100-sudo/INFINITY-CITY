extends CanvasLayer

const JOYSTICK_RADIUS := 104.0
const KNOB_RADIUS := 46.0
## A resting thumb wobbles about this much, so it moves nothing.
const DEAD_ZONE := 0.16
const MIN_BUTTON_WIDTH := 88.0
const MAX_BUTTON_WIDTH := 124.0

## The size chosen in the phone's settings, and what it makes of the stick.
var _size := 1.0
var radius := JOYSTICK_RADIUS
var _sized_buttons: Array = [] ## [button, plain size, column]
var _overlay: Control
var _stick_center := Vector2.ZERO
var _stick_vector := Vector2.ZERO
var _touch_index := -1
var _mouse_active := false
var _active := false
var horn_button: Button
var combat_button: Button
var jump_button: Button
var sprint_button: Button
var vehicle_accelerate_button: Button
var vehicle_brake_button: Button
var joystick_label: Label
var _driving_mode: bool = false
var combat_extras: Dictionary = {}
var _finger_actions: Dictionary = {}

func _ready() -> void:
	add_to_group("mobile_movement_joystick")
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_joystick.bind(overlay))
	add_child(overlay)
	_overlay = overlay
	_stick_center = _get_default_center()
	var screen_width := get_viewport().get_visible_rect().size.x
	var control_width := clampf(screen_width * 0.16, MIN_BUTTON_WIDTH, MAX_BUTTON_WIDTH)
	jump_button = _make_right_button(overlay, "JUMP", "jump", 0.82, Vector2(control_width, 62))
	sprint_button = _make_right_button(overlay, "RUN", "sprint", 0.68, Vector2(control_width, 62))
	combat_button = _make_right_button(overlay, "MELEE", "shoot", 0.53, Vector2(control_width, 60))
	for entry in [["KICK", "kick", 0.53], ["BLOCK", "block", 0.68], ["DODGE", "dodge", 0.82], ["SWAP", "switch_weapon", 0.39], ["RELOAD", "reload", 0.25]]:
		var extra := _make_right_button(overlay, entry[0], entry[1], entry[2], Vector2(control_width, 60))
		# A second column, inside the movement buttons.
		extra.offset_left -= control_width + 12.0
		extra.offset_right -= control_width + 12.0
		_sized_buttons[-1][2] = 1
		extra.visible = false
		combat_extras[entry[1]] = extra
	horn_button = _make_right_button(overlay, "HORN", "horn", 0.53, Vector2(control_width, 60))
	horn_button.visible = false
	vehicle_accelerate_button = _make_right_button(overlay, "GAS", "move_forward", 0.68, Vector2(control_width, 68))
	vehicle_brake_button = _make_right_button(overlay, "BRAKE", "move_back", 0.82, Vector2(control_width, 68))
	vehicle_accelerate_button.visible = false
	vehicle_brake_button.visible = false
	joystick_label = Label.new()
	joystick_label.position = Vector2(_get_default_center().x - 58.0, _get_default_center().y - radius - 32.0)
	joystick_label.size = Vector2(116, 28)
	joystick_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	joystick_label.text = "MOVE"
	joystick_label.add_theme_font_size_override("font_size", 15)
	joystick_label.modulate = Color(0.92, 0.95, 0.98, 0.86)
	overlay.add_child(joystick_label)
	vehicle_accelerate_button.modulate = Color(0.74, 1.0, 0.78, 0.96)
	vehicle_brake_button.modulate = Color(1.0, 0.74, 0.72, 0.96)
	sprint_button.modulate = Color(0.86, 0.91, 1.0, 0.96)
	overlay.queue_redraw()
	visibility_changed.connect(_on_visibility_changed)

func _process(_delta: float) -> void:
	var chosen := float(GameState.settings.get("control_size", 1.0))
	if not is_equal_approx(chosen, _size):
		apply_size(chosen)
	var vehicle := get_tree().get_first_node_in_group("owned_player_vehicle")
	var driving := is_instance_valid(vehicle) and is_instance_valid(vehicle.get("driver"))
	if driving != _driving_mode:
		release_all() # GAS and BRAKE vanish without ever being "lifted".
	_driving_mode = driving
	joystick_label.text = "STEER" if driving else "MOVE"
	horn_button.visible = driving
	vehicle_accelerate_button.visible = driving
	vehicle_brake_button.visible = driving
	jump_button.visible = not driving
	sprint_button.visible = not driving
	var has_weapon := not GameState.equipped_weapon_id.is_empty() and int(GameState.weapon_inventory.get(GameState.equipped_weapon_id, 0)) > 0
	if is_instance_valid(combat_button):
		combat_button.visible = not driving
		combat_button.text = "SHOOT" if has_weapon and Arsenal.is_gun(GameState.equipped_weapon_id) else "MELEE"
	var combat := get_tree().get_first_node_in_group("combat_director")
	if combat == null or not is_instance_valid(GameState.player):
		return
	var owns := false
	for id in GameState.weapon_inventory:
		owns = owns or int(GameState.weapon_inventory[id]) > 0
	var engaged: bool = is_instance_valid(combat.city.aimed_target) or combat.in_danger()
	for action in combat_extras:
		var show: bool = not driving and engaged
		if action == "switch_weapon":
			show = not driving and owns and not GameState.is_in_prison
		elif action == "reload":
			show = not driving and Arsenal.is_gun(combat.weapon())
		if not show and combat_extras[action].visible:
			Input.action_release(action)
		combat_extras[action].visible = show
	var swap: Button = combat_extras.switch_weapon
	if swap.visible:
		# The button names what is in your hand, with rounds loaded and spare.
		var id: String = combat.weapon()
		var caption: String = str(Arsenal.stats(id).name)
		if Arsenal.is_gun(id):
			caption += "\n%d / %d" % [combat.loaded(id), combat.reserve(id)]
		swap.text = caption + "  ⇄"
		swap.add_theme_font_size_override("font_size", 13)


func _on_visibility_changed() -> void:
	if not visible:
		release_all()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_release_stick()
		for action in ["jump", "sprint", "shoot", "horn", "move_forward", "move_back", "kick", "block", "dodge", "switch_weapon", "reload"]:
			Input.action_release(action)

func _get_default_center() -> Vector2:
	var size := get_viewport().get_visible_rect().size
	return Vector2(radius + 46.0, size.y - radius - 46.0)

## A thumb may land anywhere in the lower left corner, not only on the circle.
func _in_stick_zone(at: Vector2) -> bool:
	var size := get_viewport().get_visible_rect().size
	# Stops short of the SIT button, whose taps the stick would otherwise swallow.
	return at.x <= minf(size.x * 0.25, 320.0) and at.y >= size.y * 0.45

func _draw_joystick(draw_layer: Control) -> void:
	if not _active:
		_stick_center = _get_default_center()
	var base_color := Color(0.06, 0.10, 0.15, 0.48)
	var rim_color := Color(0.78, 0.84, 0.9, 0.72)
	var knob_color := Color(0.93, 0.72, 0.32, 0.94)
	draw_layer.draw_circle(_stick_center, radius, base_color)
	draw_layer.draw_arc(_stick_center, radius, 0.0, TAU, 64, rim_color, 3.0, true)
	if _driving_mode:
		draw_layer.draw_line(_stick_center + Vector2(-72, 0), _stick_center + Vector2(72, 0), Color(0.95, 0.82, 0.42, 0.7), 3.0)
		draw_layer.draw_string(ThemeDB.fallback_font, _stick_center + Vector2(-63, -radius - 10), "◀", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, rim_color)
		draw_layer.draw_string(ThemeDB.fallback_font, _stick_center + Vector2(48, -radius - 10), "▶", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, rim_color)
	draw_layer.draw_circle(_stick_center + _stick_vector * radius, KNOB_RADIUS * _size, knob_color)
	draw_layer.draw_arc(_stick_center + _stick_vector * radius, KNOB_RADIUS * _size, 0.0, TAU, 48, Color(1, 1, 1, 0.9), 2.0, true)

func get_move_vector() -> Vector2:
	return _stick_vector if _active else Vector2.ZERO

func release_all() -> void:
	_release_stick()
	for action in ["jump", "sprint", "shoot", "horn", "move_forward", "move_back", "kick", "block", "dodge", "switch_weapon", "reload"]:
		Input.action_release(action)

# Buttons only hear the first finger. These let a second one fight while the
# first is still steering.
func _second_finger(event: InputEventScreenTouch) -> void:
	if not event.pressed:
		if _finger_actions.has(event.index):
			Input.action_release(_finger_actions[event.index])
			_finger_actions.erase(event.index)
		return
	if event.index == 0 or not visible:
		return
	var buttons := {"shoot": combat_button, "jump": jump_button, "sprint": sprint_button}
	buttons.merge(combat_extras)
	for action in buttons:
		var button: Button = buttons[action]
		if is_instance_valid(button) and button.is_visible_in_tree() and button.get_global_rect().has_point(event.position):
			_finger_actions[event.index] = action
			Input.action_press(action)
			return

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_second_finger(event)
	# A hidden joystick must not swallow taps meant for the map or phone.
	if not visible:
		# Lifting a finger still counts.
		if event is InputEventScreenTouch and not event.pressed and event.index == _touch_index:
			_release_stick()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _touch_index == -1 and _in_stick_zone(event.position):
				_touch_index = event.index
				_active = true
				# The stick starts under your thumb, so touching it moves nothing.
				_stick_center = event.position
				_update_stick(event.position)
				get_viewport().set_input_as_handled()
		elif event.index == _touch_index:
			_release_stick()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_update_stick(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _touch_index == -1 and _in_stick_zone(event.position):
			_mouse_active = true
			_active = true
			_stick_center = event.position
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
	var stick_offset := position - _stick_center
	var distance := stick_offset.length()
	if distance > radius:
		stick_offset = stick_offset.normalized() * radius
	var raw_vector := stick_offset / radius
	if _driving_mode:
		raw_vector.y = 0.0
	# Counted from the edge of the dead zone, so movement starts gently.
	var push := clampf((raw_vector.length() - DEAD_ZONE) / (1.0 - DEAD_ZONE), 0.0, 1.0)
	_stick_vector = raw_vector.normalized() * push
	var overlay_control := get_child(0) as Control
	if is_instance_valid(overlay_control):
		overlay_control.queue_redraw()

func _release_stick() -> void:
	_touch_index = -1
	_mouse_active = false
	_active = false
	_stick_vector = Vector2.ZERO
	var overlay_control := get_child(0) as Control
	if is_instance_valid(overlay_control):
		overlay_control.queue_redraw()

func _make_right_button(parent: Control, caption: String, action: String, y_anchor: float, custom_size: Vector2) -> Button:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = custom_size
	# Anchor to the right edge so the controls remain on-screen on narrow phones.
	button.anchor_left = 1.0
	button.anchor_right = 1.0
	button.anchor_top = y_anchor
	button.anchor_bottom = y_anchor
	button.offset_left = -custom_size.x - 14.0
	button.offset_right = -14.0
	button.offset_top = 0.0
	button.offset_bottom = custom_size.y
	button.add_theme_font_size_override("font_size", 16)
	button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, 60.0)
	button.modulate = Color(1, 1, 1, 0.9)
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	parent.add_child(button)
	_sized_buttons.append([button, button.custom_minimum_size, 0])
	return button

func apply_size(chosen: float) -> void:
	_size = clampf(chosen, 0.8, 1.2)
	radius = JOYSTICK_RADIUS * _size
	for entry in _sized_buttons:
		var button: Button = entry[0]
		var plain: Vector2 = entry[1] * _size
		var right := -14.0 - int(entry[2]) * (plain.x + 12.0)
		button.custom_minimum_size = plain
		button.offset_left = right - plain.x
		button.offset_right = right
		button.offset_top = 0.0
		button.offset_bottom = plain.y
		button.add_theme_font_size_override("font_size", roundi(16.0 * _size))
	release_all()
	var centre := _get_default_center()
	joystick_label.position = Vector2(centre.x - 58.0, centre.y - radius - 32.0)
	_overlay.queue_redraw()
