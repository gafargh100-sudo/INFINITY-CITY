extends CharacterBody3D

const WARDROBE_SCRIPT = preload("res://scripts/character_wardrobe.gd")
const HUMANOID_ANIMATION = preload("res://scripts/humanoid_animation.gd")
const CONVERSATION_PERFORMANCE = preload("res://scripts/conversation_performance.gd")
const BODY_ANIMATOR = preload("res://scripts/body_animator.gd")

@export var move_speed: float = 5.5
@export var acceleration: float = 18.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.003

var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
var camera_pivot: Node3D
var visual_root: Node3D
var loaded_model_signature: String = ""
var loaded_model_from_asset_cache: bool = false
var animation_player: AnimationPlayer
var idle_animation := ""
var walk_animation := ""
var run_animation := ""
var combat_stance := ""
var combat_target: Node3D
var combat_attack_timer := 0.0
var combat_model: Node3D
var vehicle_camera_mode: bool = false
# Where the player has swiped the on-foot camera to (pitch, yaw).
var look_rotation: Vector3 = Vector3.ZERO
var cinematic_time_remaining: float = 0.0
var cinematic_focus_position: Vector3 = Vector3.ZERO
var cinematic_fov: float = 62.0
var cinematic_shot_side: float = 1.0
var cinematic_camera_world_position: Vector3 = Vector3.ZERO
var cinematic_camera_override: bool = false
var dialogue_emotion: String = "neutral"
var dialogue_gesture: String = "talking"
var dialogue_performance_active: bool = false
var story_performance_active: bool = false
var story_cinematic_active: bool = false
# Seconds since the camera was last swiped, used to recentre behind the car.
var _look_idle: float = 0.0
var body_animator: Node
var sitting: bool = false
var lying := false
var rest_spot: Node3D
var _posed_on_spot := false
var _visual_home := Vector3.ZERO
var _rest_timer := 0.0
var activity_pose: String = ""
var activity_time: float = 0.0
var seat: Node3D
var _combat_hold: float = 0.0


func set_vehicle_camera_mode(enabled: bool) -> void:
	vehicle_camera_mode = enabled
	look_rotation = Vector3.ZERO
	if not is_instance_valid(camera_pivot):
		camera_pivot = get_node_or_null("CameraPivot") as Node3D
	if not is_instance_valid(camera_pivot):
		return
	var spring := camera_pivot.get_node_or_null("SpringArm3D") as SpringArm3D
	var camera := camera_pivot.get_node_or_null("SpringArm3D/Camera3D") as Camera3D
	if enabled:
		# Third-person chase view: keep the whole car and the road ahead visible.
		# The spring arm also shortens automatically when a wall is behind the car.
		camera_pivot.position = Vector3(0.0, 1.9, 0.0) - position
		camera_pivot.rotation = Vector3(-0.2, PI, 0.0)
		if is_instance_valid(spring):
			spring.spring_length = 6.6
			spring.margin = 0.18
			var vehicle_parent := get_parent() as CollisionObject3D
			if is_instance_valid(vehicle_parent):
				spring.add_excluded_object(vehicle_parent.get_rid())
		if is_instance_valid(camera):
			camera.position = Vector3.ZERO
			camera.rotation = Vector3.ZERO
			camera.fov = 74.0
			camera.current = true
	else:
		camera_pivot.position = Vector3(0.0, 1.55, 0.0)
		camera_pivot.rotation = Vector3.ZERO
		if is_instance_valid(spring):
			spring.clear_excluded_objects()
			spring.spring_length = 5.2
		if is_instance_valid(camera):
			camera.position = Vector3.ZERO
			camera.rotation = Vector3.ZERO
			camera.fov = 70.0
		look_rotation = Vector3(-0.12, 0.0, 0.0)

func _ready() -> void:
	process_priority = 100
	# People are not moving platforms: standing on one must not fling you.
	platform_floor_layers = 0
	platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING
	camera_pivot = get_node("CameraPivot")
	look_rotation = camera_pivot.rotation
	visual_root = Node3D.new()
	visual_root.name = "HumanVisual"
	add_child(visual_root)
	CharacterAssets.assets_updated.connect(_load_player_model)
	_load_player_model()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

var _dressed_for_prison := false


func _load_player_model() -> void:
	refresh_character_model()

func refresh_character_model() -> void:
	var asset_id := GameState.get_active_character_asset_id()
	# Build the replacement first. If an optional character asset is unavailable,
	# keep the currently visible model instead of deleting it and leaving the player invisible.
	var model_asset_id := "brad" if GameState.active_protagonist_id == "brad" else asset_id
	var model_signature := "%s|%s|%s|%s" % [model_asset_id, GameState.active_protagonist_id, asset_id, GameState.is_in_prison]
	_dressed_for_prison = GameState.is_in_prison
	if loaded_model_signature == model_signature and is_instance_valid(visual_root) and not visual_root.get_children().is_empty() and (loaded_model_from_asset_cache or not CharacterAssets.has_character(model_asset_id)):
		return
	# Ensure the selected protagonist's model is actually requested; without this,
	# Brad could remain on Musty's fallback model indefinitely on a fresh install.
	CharacterAssets.request_character_model(model_asset_id)
	var model: Node3D = CharacterAssets.get_character_model(model_asset_id)
	var loaded_from_asset_cache := model != null
	if model == null:
		for model_path in ["res://assets/characters/" + asset_id + ".glb", "res://assets/characters/young_black_man.glb"]:
			if ResourceLoader.exists(model_path):
				var packed := load(model_path) as PackedScene
				if packed != null:
					var fallback_model := packed.instantiate() as Node3D
					if fallback_model != null:
						model = fallback_model
						break
	if model == null:
		push_warning("Character model unavailable for %s; keeping the current player model." % GameState.active_protagonist_id)
		# Nothing to keep on a first start without a connection: a plain figure
		# stands in until the real one arrives.
		if visual_root.get_children().is_empty() or loaded_model_signature != model_signature:
			for old_child in visual_root.get_children():
				visual_root.remove_child(old_child)
				old_child.queue_free()
			var figure := LightFigure.make(asset_id)
			if GameState.is_in_prison:
				WARDROBE_SCRIPT.dress(figure, "prisoner", WARDROBE_SCRIPT.prison_number("prisoner_player"))
			visual_root.add_child(figure)
			loaded_model_signature = model_signature
			combat_model = figure
			body_animator = null
		return
	for child in visual_root.get_children():
		visual_root.remove_child(child)
		child.queue_free()
	animation_player = null
	idle_animation = ""
	walk_animation = ""
	run_animation = ""
	combat_model = null
	body_animator = null
	model.name = "PlayerHuman"
	model.scale = Vector3.ONE * 0.94
	# The downloaded rig faces +Z; Godot character movement faces -Z.
	# Turn the rig around so its chest and feet point in the travel direction.
	model.rotation.y = PI
	_apply_character_material_quality(model)
	var wearer := "brad" if GameState.active_protagonist_id == "brad" else "franklin"
	WARDROBE_SCRIPT.apply(model, "prisoner_player" if GameState.is_in_prison else wearer, asset_id)
	visual_root.add_child(model)
	loaded_model_signature = model_signature
	loaded_model_from_asset_cache = loaded_from_asset_cache
	combat_model = model
	_find_model_animations(model)
	body_animator = BODY_ANIMATOR.attach(model)
func set_combat_stance(stance: String, target: Node3D = null) -> void:
	combat_stance = stance
	combat_target = target
	if combat_stance != "" and is_instance_valid(combat_target):
		var facing := combat_target.global_position - global_position
		facing.y = 0.0
		if facing.length_squared() > 0.01:
			var angle := atan2(-facing.x, -facing.z)
			visual_root.rotation.y = lerp_angle(visual_root.rotation.y, angle, 0.45)


func trigger_combat_attack(stance: String, target: Node3D = null) -> void:
	stand_up()
	set_combat_stance(stance, target)
	combat_attack_timer = 0.34
	_combat_hold = 2.2
	if stance == "melee" and is_instance_valid(body_animator):
		body_animator.call("punch")
	elif stance == "kick" and is_instance_valid(body_animator):
		body_animator.call("kick")


var _dodge_velocity := Vector3.ZERO
var _dodge_time := 0.0

func dodge_step(speed: Vector3, seconds: float) -> void:
	stand_up()
	_dodge_velocity = speed
	_dodge_time = seconds


func flinch() -> void:
	stand_up()
	if is_instance_valid(body_animator):
		body_animator.call("flinch")


# Play an activity (exercise, meal, rest) for a few seconds; moving cancels it.
func perform_activity(pose: String, seconds: float = 6.0) -> void:
	sitting = false
	activity_pose = pose
	activity_time = seconds


var _held_prop: Node3D
var _held_name := ""

# Shows what is in the player's hands: a tray, a cup, a bag or a crate.
func _show_held_item() -> void:
	var item: Dictionary = GameState.held_item
	var key := str(item.get("name", ""))
	if key != _held_name:
		_held_name = key
		if is_instance_valid(_held_prop):
			_held_prop.queue_free()
			_held_prop = null
		if key != "":
			_held_prop = HeldProp.make(item)
			visual_root.add_child(_held_prop)
	if is_instance_valid(body_animator):
		body_animator.set("carrying", key != "")
	if is_instance_valid(_held_prop):
		var seated := activity_time > 0.0 and activity_pose == "sit_eat"
		_held_prop.position = Vector3(0, 0.86, -0.62) if seated else Vector3(0, 1.02, -0.4)


func toggle_sit() -> void:
	if sitting:
		stand_up()
		return
	var spot := Seating.nearest(get_tree(), global_position, false, self)
	if spot == null:
		return
	stand_up()
	rest_spot = spot
	sitting = true


func toggle_lie() -> void:
	if lying:
		stand_up()
		return
	var spot := Seating.nearest(get_tree(), global_position, true, self)
	if spot == null:
		return
	stand_up()
	rest_spot = spot
	lying = true
	GameState.set_notice("You lie down. Rest brings your energy back.")


func stand_up() -> void:
	sitting = false
	lying = false
	activity_time = 0.0
	_leave_spot()


# Puts the body on the furniture while the collision stays on the floor beside it.
func _settle_on_spot() -> void:
	if not is_instance_valid(visual_root):
		return
	if not _posed_on_spot:
		_visual_home = visual_root.position
		_posed_on_spot = true
	var placed := Seating.lying(rest_spot, global_position, self) if lying else Seating.sitting(rest_spot, global_position, self)
	var at: Vector3 = placed[0]
	var forward: Vector3 = placed[1]
	if lying:
		# On the back, head along the bed.
		visual_root.global_basis = Basis(Vector3.UP, atan2(forward.x, forward.z)) * Basis(Vector3.RIGHT, PI * 0.5)
		visual_root.global_position = at + Vector3(0, 0.15, 0)
	else:
		visual_root.global_basis = Basis(Vector3.UP, atan2(-forward.x, -forward.z))
		# A plain figure cannot bend its legs, so it is set lower instead.
		var rigged := is_instance_valid(body_animator) and is_instance_valid(body_animator.get("skeleton"))
		visual_root.global_position = at - Vector3(0, 0.46 if rigged else 0.79, 0)


func _leave_spot() -> void:
	Seating.release(rest_spot, self)
	rest_spot = null
	if _posed_on_spot and is_instance_valid(visual_root):
		var yaw := visual_root.global_basis.get_euler().y
		visual_root.position = _visual_home
		visual_root.rotation = Vector3(0.0, yaw, 0.0)
	_posed_on_spot = false


# Put the camera and body back under control after a teleport or cutscene.
func face_direction(direction: Vector3) -> void:
	stand_up()
	_end_combat()
	cinematic_time_remaining = 0.0
	cinematic_camera_override = false
	story_cinematic_active = false
	velocity = Vector3.ZERO
	var yaw := atan2(-direction.x, -direction.z)
	look_rotation = Vector3(-0.12, yaw, 0.0)
	if is_instance_valid(camera_pivot):
		camera_pivot.position = Vector3(0.0, 1.55, 0.0)
		camera_pivot.rotation = look_rotation
	if is_instance_valid(visual_root):
		visual_root.rotation.y = yaw


func _end_combat() -> void:
	combat_stance = ""
	combat_target = null
	_combat_hold = 0.0


func _update_pose(delta: float) -> void:
	_combat_hold = maxf(0.0, _combat_hold - delta)
	if combat_stance != "" and (_combat_hold <= 0.0 or not is_instance_valid(combat_target)):
		_end_combat()
	activity_time = maxf(0.0, activity_time - delta)
	var pose := ""
	var moving := Vector2(velocity.x, velocity.z).length() > 0.3
	if moving:
		stand_up()
	elif combat_stance != "":
		pose = "shoot" if combat_stance == "shoot" else "fight"
	elif GameState.dialogue_active:
		pose = "sit_talk" if sitting else ("talk" if not GameState.dialogue_player_text.is_empty() and fposmod(Time.get_ticks_msec() * 0.001, 6.0) > 3.5 else "listen")
	elif activity_time > 0.0:
		pose = activity_pose
	elif lying:
		pose = "lie"
	elif sitting:
		pose = "sit"
	if is_instance_valid(body_animator):
		body_animator.set("blocking", Input.is_action_pressed("block") if InputMap.has_action("block") else false)
		body_animator.call("set_pose", pose)
	var seated: bool = pose in BODY_ANIMATOR.SEATED
	# The furniture may be gone (left the room), or the player moved elsewhere.
	if (sitting or lying) and (not is_instance_valid(rest_spot) or rest_spot.global_position.distance_to(global_position) > 4.5):
		stand_up()
	# Activities that sit you down use a real seat when one is in reach.
	elif seated and activity_time > 0.0 and not is_instance_valid(rest_spot):
		rest_spot = Seating.nearest(get_tree(), global_position, false, self)
	elif not seated and not lying and _posed_on_spot:
		_leave_spot()
	if is_instance_valid(rest_spot) and (seated or lying):
		_settle_on_spot()
		if lying:
			_rest_timer += delta
			if _rest_timer >= 3.0:
				_rest_timer = 0.0
				GameState.energy = mini(100, GameState.energy + 1)
				GameState.hud_updated.emit()
		seated = false
	if seated and not is_instance_valid(seat):
		seat = BODY_ANIMATOR.make_seat()
		visual_root.add_child(seat)
	if is_instance_valid(seat):
		seat.visible = seated


func _process(delta: float) -> void:
	# Arrest and release change your clothes.
	if GameState.is_in_prison != _dressed_for_prison:
		refresh_character_model()
	if is_instance_valid(visual_root) and (GameState.dialogue_active or dialogue_performance_active or story_performance_active):
		var use_performance := GameState.dialogue_active or story_performance_active
		CONVERSATION_PERFORMANCE.apply(visual_root, dialogue_emotion if use_performance else "neutral", dialogue_gesture if use_performance else "neutral", delta)
	dialogue_performance_active = GameState.dialogue_active
	combat_attack_timer = maxf(0.0, combat_attack_timer - delta)
	_update_pose(delta)
	_show_held_item()
	_update_cinematic_camera(delta)


func play_mission_cinematic(focus_position: Vector3, duration: float = 3.2, target_fov: float = 62.0, shot_side: float = 1.0) -> void:
	cinematic_camera_override = false
	cinematic_focus_position = focus_position
	cinematic_time_remaining = maxf(0.8, duration)
	cinematic_fov = clampf(target_fov, 52.0, 72.0)
	cinematic_shot_side = -1.0 if shot_side < 0.0 else 1.0


func set_story_cinematic_active(active: bool) -> void:
	story_cinematic_active = active
	if active:
		velocity = Vector3.ZERO

func set_story_performance_active(active: bool) -> void:
	story_performance_active = active
	if not active and is_instance_valid(visual_root):
		CONVERSATION_PERFORMANCE.apply(visual_root, "neutral", "neutral", 0.15)

func set_story_look_target(target: Vector3) -> void:
	if not is_instance_valid(visual_root):
		return
	var direction := target - global_position
	direction.y = 0.0
	if direction.length_squared() > 0.01:
		visual_root.rotation.y = atan2(-direction.x, -direction.z)

func set_conversation_performance(emotion: String, gesture: String) -> void:
	dialogue_emotion = emotion
	dialogue_gesture = gesture

func play_dialogue_cutscene(camera_position: Vector3, focus_position: Vector3, duration: float, shot_side: float = 1.0) -> void:
	cinematic_focus_position = focus_position
	cinematic_camera_world_position = camera_position
	cinematic_camera_override = true
	cinematic_time_remaining = maxf(0.8, duration)
	cinematic_fov = 56.0
	cinematic_shot_side = -1.0 if shot_side < 0.0 else 1.0

func _update_cinematic_camera(delta: float) -> void:
	if not is_instance_valid(camera_pivot):
		return
	var spring := camera_pivot.get_node_or_null("SpringArm3D") as SpringArm3D
	var camera := camera_pivot.get_node_or_null("SpringArm3D/Camera3D") as Camera3D
	if not is_instance_valid(spring):
		return
	if cinematic_time_remaining > 0.0:
		cinematic_time_remaining = maxf(0.0, cinematic_time_remaining - delta)
		var actor_basis := global_transform.basis
		var camera_offset := actor_basis.x * (4.2 if vehicle_camera_mode else 3.0) * cinematic_shot_side + actor_basis.z * (5.8 if vehicle_camera_mode else 4.2)
		var desired_position := cinematic_camera_world_position if cinematic_camera_override else global_position + camera_offset + Vector3(0.0, 2.4 if vehicle_camera_mode else 2.0, 0.0)
		camera_pivot.global_position = camera_pivot.global_position.lerp(desired_position, minf(1.0, delta * (3.8 if cinematic_camera_override else 2.8)))
		var look_target := cinematic_focus_position
		if look_target.distance_squared_to(camera_pivot.global_position) > 0.2:
			camera_pivot.look_at(look_target, Vector3.UP)
		spring.spring_length = lerpf(spring.spring_length, 0.0, minf(1.0, delta * 4.0))
		if is_instance_valid(camera):
			camera.fov = lerpf(camera.fov, cinematic_fov, minf(1.0, delta * 2.8))
		if cinematic_time_remaining <= 0.0:
			cinematic_camera_override = false
		return
	if vehicle_camera_mode:
		var vehicle := get_parent() as CharacterBody3D
		var speed_ratio := 0.0
		var lateral_motion := 0.0
		var reversing := false
		var moving := false
		if is_instance_valid(vehicle):
			var right_speed := vehicle.velocity.dot(vehicle.global_transform.basis.x)
			var planar_speed := Vector2(vehicle.velocity.x, vehicle.velocity.z).length()
			speed_ratio = clampf(planar_speed / 34.0, 0.0, 1.0)
			lateral_motion = clampf(right_speed / 18.0, -1.0, 1.0)
			reversing = vehicle.velocity.dot(vehicle.global_transform.basis.z) < -0.5
			moving = planar_speed > 1.0
		# Ease a swiped view back behind the car once it is under way again.
		_look_idle += delta
		if moving and _look_idle > 1.6:
			var ease_back := minf(1.0, delta * 2.5)
			look_rotation = Vector3(lerp_angle(look_rotation.x, 0.0, ease_back), lerp_angle(look_rotation.y, 0.0, ease_back), 0.0)
		var target_length := 8.0 if reversing else lerpf(6.6, 7.8, speed_ratio)
		spring.spring_length = lerpf(spring.spring_length, target_length, minf(1.0, delta * 2.4))
		# The seat is off-centre; cancel that offset so the camera sits on the car's axis.
		var anchor := Vector3(0.0, lerpf(1.9, 2.05, speed_ratio), 0.0) - position
		camera_pivot.position = camera_pivot.position.lerp(anchor, minf(1.0, delta * 8.0))
		# The car's nose is +Z, so a yaw of PI puts the camera behind it looking forward.
		var turn := minf(1.0, delta * 9.0)
		camera_pivot.rotation = Vector3(lerp_angle(camera_pivot.rotation.x, -0.2 + look_rotation.x, turn), lerp_angle(camera_pivot.rotation.y, PI + look_rotation.y, turn), lerpf(camera_pivot.rotation.z, -lateral_motion * 0.025, minf(1.0, delta * 2.5)))
	else:
		spring.spring_length = lerpf(spring.spring_length, 5.2, minf(1.0, delta * 3.0))
		camera_pivot.position = camera_pivot.position.lerp(Vector3(0.0, 1.55, 0.0), minf(1.0, delta * 3.0))
		# Keep the swiped view; ease back to it after a cinematic moves the camera.
		var blend := minf(1.0, delta * 12.0)
		camera_pivot.rotation = Vector3(lerp_angle(camera_pivot.rotation.x, look_rotation.x, blend), lerp_angle(camera_pivot.rotation.y, look_rotation.y, blend), lerp_angle(camera_pivot.rotation.z, 0.0, blend))
		# Vehicles animate their own field of view, so only restore it on foot.
		if is_instance_valid(camera):
			camera.fov = lerpf(camera.fov, 70.0, minf(1.0, delta * 2.2))


func _find_model_animations(node: Node) -> void:
	if node is AnimationPlayer:
		animation_player = node as AnimationPlayer
		for animation_name in animation_player.get_animation_list():
			var lower := str(animation_name).to_lower()
			if idle_animation == "" and (lower.contains("idle") or lower.contains("stand")):
				idle_animation = str(animation_name)
			if walk_animation == "" and lower.contains("walk"):
				walk_animation = str(animation_name)
			if run_animation == "" and (lower.contains("run") or lower.contains("jog")):
				run_animation = str(animation_name)
	for child in node.get_children():
		_find_model_animations(child)

func _update_model_animation(speed_ratio: float) -> void:
	HUMANOID_ANIMATION.play_locomotion(animation_player, idle_animation, walk_animation, run_animation, speed_ratio, 0.72, 0.18)

func _unhandled_input(event: InputEvent) -> void:
	if story_cinematic_active:
		return
	# Touches also arrive as emulated mouse events; ignore those so a swipe counts once.
	if event is InputEventMouseButton and event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_camera(event.relative)
	elif event is InputEventScreenDrag:
		_rotate_camera(event.relative)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

var _stick_running := false

## Where the stick counts as being: running begins near the edge and is only
## lost on easing well back.
func steady_push(push: float) -> float:
	_stick_running = push >= (0.82 if _stick_running else 0.94)
	return 1.0 if _stick_running else minf(push, 0.92)


## A gentle push walks, a further one jogs, and all the way runs.
static func stick_speed(push: float, top: float) -> float:
	if push <= 0.0:
		return 0.0
	if push < 0.55:
		return lerpf(1.1, 2.0, push / 0.55)
	if push < 0.75:
		return lerpf(2.0, 3.4, (push - 0.55) / 0.2)
	if push < 0.92:
		return lerpf(3.4, 3.9, (push - 0.75) / 0.17)
	return lerpf(3.9, top, (push - 0.92) / 0.08)


func _physics_process(delta: float) -> void:
	if story_cinematic_active:
		velocity = Vector3.ZERO
		_update_model_animation(0.0)
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var joystick := get_tree().get_first_node_in_group("mobile_movement_joystick")
	if is_instance_valid(joystick) and joystick.has_method("get_move_vector"):
		var analog_vector: Vector2 = joystick.get_move_vector()
		if analog_vector.length() > 0.01:
			input_vector = analog_vector.normalized() * steady_push(analog_vector.length())
		else:
			_stick_running = false
	var move_amount := clampf(input_vector.length(), 0.0, 1.0)
	# Pushing the stick gets you up, even with furniture in the way.
	if move_amount > 0.2 and (sitting or lying):
		stand_up()
	var camera_basis := camera_pivot.global_transform.basis
	var direction := camera_basis.x * input_vector.x + camera_basis.z * input_vector.y
	direction.y = 0.0
	direction = direction.normalized()
	var sprinting := Input.is_action_pressed("sprint")
	var walk_limit := maxf(move_speed, 0.1) if not sprinting else maxf(move_speed * 1.3, 0.1)
	var analog_speed := stick_speed(move_amount, walk_limit)
	var target_velocity := direction * analog_speed
	var move_acceleration := acceleration * (1.0 if not sprinting else 1.18)
	velocity.x = move_toward(velocity.x, target_velocity.x, move_acceleration * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, move_acceleration * delta)
	if combat_stance != "" and is_instance_valid(combat_target):
		var combat_direction := combat_target.global_position - global_position
		combat_direction.y = 0.0
		if combat_direction.length_squared() > 0.01:
			var combat_angle := atan2(-combat_direction.x, -combat_direction.z)
			visual_root.rotation.y = lerp_angle(visual_root.rotation.y, combat_angle, 12.0 * delta)
	elif direction.length() > 0.05:
		var target_angle := atan2(-direction.x, -direction.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_angle, 10.0 * delta)
	if _dodge_time > 0.0:
		_dodge_time -= delta
		velocity.x = _dodge_velocity.x
		velocity.z = _dodge_velocity.z
	move_and_slide()
	var actual_speed := Vector2(velocity.x, velocity.z).length()
	var animation_speed_limit := maxf(move_speed * (1.3 if Input.is_action_pressed("sprint") else 1.0), 0.1)
	_update_model_animation(actual_speed / animation_speed_limit)

func _rotate_camera(delta_motion: Vector2) -> void:
	look_rotation.y = wrapf(look_rotation.y - delta_motion.x * mouse_sensitivity * float(GameState.settings.look_sensitivity), -PI, PI)
	look_rotation.x = clampf(look_rotation.x - delta_motion.y * mouse_sensitivity * float(GameState.settings.look_sensitivity), deg_to_rad(-50.0), 0.2 if vehicle_camera_mode else deg_to_rad(35.0))
	_look_idle = 0.0
	if not vehicle_camera_mode and cinematic_time_remaining <= 0.0:
		camera_pivot.rotation = look_rotation

func _apply_character_material_quality(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			for surface_index in range(mesh_instance.mesh.get_surface_count()):
				var source := mesh_instance.get_active_material(surface_index)
				if source is StandardMaterial3D:
					var material := source.duplicate() as StandardMaterial3D
					# Keep skin and fabric matte under the city sun, with a subtle
					# per-pixel rim response so silhouettes read cleanly in motion.
					material.roughness = clampf(material.roughness, 0.48, 0.92)
					material.metallic = minf(material.metallic, 0.08)
					material.rim_enabled = true
					material.rim = 0.10
					material.rim_tint = 0.16
					mesh_instance.set_surface_override_material(surface_index, material)
	for child in node.get_children():
		_apply_character_material_quality(child)
