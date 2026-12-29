extends Node

# Tap a person to aim at them, tap them again to let go, tap someone else to
# switch, tap empty space to clear. Only a short, still tap counts, so swiping
# the camera or using the joystick and buttons never changes the target.

const TAP_SLOP := 22.0
const TAP_SECONDS := 0.45
const FINGER_PIXELS := 42.0
const GUN_RANGE := 40.0
const MELEE_RANGE := 14.0
const PROMPT := "COMBAT  •  Tap a person to aim"

var city: Node3D
var _touches: Dictionary = {}
var _marker: Node3D


func max_range() -> float:
	return GUN_RANGE if city._has_equipped_weapon() and not GameState.is_in_prison else MELEE_RANGE


func is_available(person: Node) -> bool:
	if not is_instance_valid(person) or not person.is_inside_tree() or person.is_queued_for_deletion():
		return false
	if not person.is_in_group("talkable_npcs") or not (person as Node3D).is_visible_in_tree():
		return false
	return not bool(person.get("defeated")) and int(person.get("health")) > 0


func _unhandled_input(event: InputEvent) -> void:
	var index := 0
	var position := Vector2.ZERO
	var pressed := false
	if event is InputEventScreenTouch:
		index = event.index
		position = event.position
		pressed = event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		index = -1
		position = event.position
		pressed = event.pressed
	elif event is InputEventScreenDrag:
		if _touches.has(event.index) and event.position.distance_to(_touches[event.index].at) > TAP_SLOP:
			_touches.erase(event.index)
		return
	else:
		return
	if pressed:
		if not _on_controls(position):
			_touches[index] = {"at": position, "time": Time.get_ticks_msec()}
		return
	if not _touches.has(index):
		return
	var start: Dictionary = _touches[index]
	_touches.erase(index)
	if position.distance_to(start.at) <= TAP_SLOP and Time.get_ticks_msec() - int(start.time) <= int(TAP_SECONDS * 1000.0):
		tap(position)


## Joystick, buttons, panels: a finger there is not a tap on the world.
func _on_controls(at: Vector2) -> bool:
	var roots: Array = [city.get("hud_layer"), city.get("mobile_controls")]
	while not roots.is_empty():
		var node: Node = roots.pop_back()
		if not is_instance_valid(node):
			continue
		if node is CanvasLayer and not node.visible:
			continue
		if node is Control:
			var control := node as Control
			if not control.visible:
				continue
			if (control is BaseButton or control is Panel or control is PanelContainer) and control.get_global_rect().has_point(at):
				return true
		roots.append_array(node.get_children())
	var controls: Node = city.get("mobile_controls")
	if is_instance_valid(controls) and controls.visible:
		if at.distance_to(controls.call("_get_default_center")) <= 130.0:
			return true
	return false


func tap(at: Vector2) -> void:
	if GameState.dialogue_active or not is_instance_valid(GameState.player):
		return
	var person := person_at(at)
	if person == null or person == city.aimed_target:
		clear()
		return
	if GameState.player.global_position.distance_to(person.global_position) > max_range():
		clear()
		_say("TOO FAR TO TARGET %s" % str(person.get("npc_name")).to_upper())
		return
	city.aimed_target = person
	_describe()


## The nearest visible person under the finger, not hidden behind a wall.
func person_at(at: Vector2) -> Node3D:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null
	var best: Node3D
	var best_depth := INF
	var space := city.get_world_3d().direct_space_state
	for candidate in get_tree().get_nodes_in_group("talkable_npcs"):
		if not candidate is Node3D or not is_available(candidate):
			continue
		var person := candidate as Node3D
		var feet := person.global_position + Vector3(0, 0.1, 0)
		var head := person.global_position + Vector3(0, 1.8, 0)
		if camera.is_position_behind(feet) or camera.is_position_behind(head):
			continue
		var low := camera.unproject_position(feet)
		var high := camera.unproject_position(head)
		var reach := maxf(FINGER_PIXELS, low.distance_to(high) * 0.32)
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at, low, high)) > reach:
			continue
		var depth := camera.global_position.distance_to(person.global_position)
		if depth >= best_depth:
			continue
		var sight := PhysicsRayQueryParameters3D.create(camera.global_position, person.global_position + Vector3(0, 1.2, 0))
		sight.collision_mask = 0xffffffff & ~BuildingBlocks.LAYER
		var excluded: Array[RID] = []
		if GameState.player is CollisionObject3D:
			excluded.append((GameState.player as CollisionObject3D).get_rid())
		sight.exclude = excluded
		var hit := space.intersect_ray(sight)
		if not hit.is_empty() and hit.collider != person and not (hit.collider as Node).is_in_group("talkable_npcs"):
			continue
		best = person
		best_depth = depth
	return best


func clear() -> void:
	city.aimed_target = null
	if is_instance_valid(GameState.player) and GameState.player.has_method("set_combat_stance"):
		GameState.player.call("set_combat_stance", "")
	if is_instance_valid(_marker):
		_marker.visible = false
	_say(PROMPT)


func _say(words: String) -> void:
	var label: Label = city.get("combat_status_label")
	if is_instance_valid(label):
		label.text = words


func _describe() -> void:
	var person: Node = city.aimed_target
	var attack := "SHOOT" if city._has_equipped_weapon() and not GameState.is_in_prison else "MELEE"
	_say("AIMING  •  %s  •  TAP %s\nTap them again to stop aiming" % [str(person.get("npc_name")), attack])


func _process(_delta: float) -> void:
	var target: Variant = city.aimed_target
	if typeof(target) == TYPE_NIL:
		if is_instance_valid(_marker):
			_marker.visible = false
		return
	if not is_instance_valid(target) or not is_available(target) or not is_instance_valid(GameState.player) \
			or GameState.player.global_position.distance_to(target.global_position) > max_range() * 1.15:
		clear()
		return
	if not is_instance_valid(_marker):
		_marker = _make_marker()
		city.add_child(_marker)
	_marker.visible = true
	_marker.global_position = target.global_position


# A ring at the feet and an arrow over the head.
func _make_marker() -> Node3D:
	var marker := Node3D.new()
	marker.name = "AimMarker"
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.18, 0.12)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.48
	torus.outer_radius = 0.6
	ring.mesh = torus
	ring.position.y = 0.08
	ring.material_override = material
	marker.add_child(ring)
	var arrow := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.2
	cone.bottom_radius = 0.0
	cone.height = 0.32
	arrow.mesh = cone
	arrow.position.y = 2.5
	arrow.material_override = material
	marker.add_child(arrow)
	return marker
