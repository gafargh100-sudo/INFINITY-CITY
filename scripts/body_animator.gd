extends Node

# Procedural poses for the humanoid rigs (sitting, fighting, working, chatting).
# Walking and idling stay with the model's own clips; while a pose is active the
# clips are paused and this node drives the bones. Angles are in model space:
# +Z is the direction the rig faces and +X is its left.

const SEATED := ["sit", "sit_talk", "sit_eat", "sit_read"]
const BONE_NAMES := {
	"hips": ["hips", "pelvis"], "spine": ["spine"], "chest": ["chest", "spine2", "spine1"], "head": ["head"],
	"arm_l": ["upperarml", "leftarm"], "fore_l": ["lowerarml", "leftforearm", "forearml"],
	"arm_r": ["upperarmr", "rightarm"], "fore_r": ["lowerarmr", "rightforearm", "forearmr"],
	"leg_l": ["upperlegl", "leftupleg", "thighl"], "shin_l": ["lowerlegl", "leftleg", "shinl", "calfl"],
	"leg_r": ["upperlegr", "rightupleg", "thighr"], "shin_r": ["lowerlegr", "rightleg", "shinr", "calfr"],
}

var pose: String = ""
var skeleton: Skeleton3D
var animation_player: AnimationPlayer
var bones: Dictionary = {}
var _arm_down := {"l": 0.0, "r": 0.0}
var _time := 0.0
var _punch := 0.0
var _punch_side := "r"
var _flinch := 0.0
var _kick := 0.0
var blocking := false
# Holds both arms forward, over the walking clip, while something is carried.
var carrying := false
var _carried := false
var _driving_bones := false
var _skip := 0


static func attach(model: Node3D) -> Node:
	var existing := model.get_node_or_null("BodyAnimator")
	if existing != null:
		return existing
	var animator: Node = load("res://scripts/body_animator.gd").new()
	animator.name = "BodyAnimator"
	model.add_child(animator)
	animator.call("bind", model)
	return animator


# A small bench so nobody sits on thin air. Faces -Z like the characters.
static func make_seat() -> Node3D:
	var bench := Node3D.new()
	bench.name = "Seat"
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.23, 0.13)
	wood.roughness = 0.8
	for piece in [[Vector3(0.62, 0.07, 0.44), Vector3(0.0, 0.40, 0.08)], [Vector3(0.62, 0.34, 0.06), Vector3(0.0, 0.68, 0.33)], [Vector3(0.07, 0.40, 0.36), Vector3(-0.26, 0.2, 0.1)], [Vector3(0.07, 0.40, 0.36), Vector3(0.26, 0.2, 0.1)]]:
		var part := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = piece[0]
		part.mesh = box
		part.material_override = wood
		part.position = piece[1]
		part.visibility_range_end = 40.0
		bench.add_child(part)
	return bench


func bind(model: Node) -> void:
	process_priority = 50
	_time = randf() * 10.0
	_find(model)
	if not is_instance_valid(skeleton):
		return
	var lookup: Dictionary = {}
	for index in skeleton.get_bone_count():
		var key := str(skeleton.get_bone_name(index)).to_lower().replace("mixamorig:", "").replace("mixamorig_", "").replace("_", "").replace(".", "")
		lookup[key] = index
	for part in BONE_NAMES:
		for candidate in BONE_NAMES[part]:
			if lookup.has(candidate):
				bones[part] = lookup[candidate]
				break
	for side in ["l", "r"]:
		if bones.has("arm_" + side) and bones.has("fore_" + side):
			var from: Vector3 = skeleton.get_bone_global_rest(bones["arm_" + side]).origin
			var to: Vector3 = skeleton.get_bone_global_rest(bones["fore_" + side]).origin
			var direction := to - from
			_arm_down[side] = rad_to_deg(atan2(absf(direction.x), -direction.y))
	skeleton.set_meta("body_animator", true)


func _find(node: Node) -> void:
	if node is Skeleton3D and skeleton == null:
		skeleton = node as Skeleton3D
	if node is AnimationPlayer and animation_player == null:
		animation_player = node as AnimationPlayer
	for child in node.get_children():
		_find(child)


func set_pose(next: String) -> void:
	pose = next


func punch(side: String = "") -> void:
	_punch_side = side if side != "" else ("l" if _punch_side == "r" else "r")
	_punch = 0.34


func kick() -> void:
	_kick = 0.5


func flinch() -> void:
	_flinch = 0.35


func is_busy() -> bool:
	return _punch > 0.0 or _flinch > 0.0 or _kick > 0.0 or blocking


func _process(delta: float) -> void:
	if not is_instance_valid(skeleton):
		return
	_time += delta
	_punch = maxf(0.0, _punch - delta)
	_flinch = maxf(0.0, _flinch - delta)
	_kick = maxf(0.0, _kick - delta)
	var active := pose != "" or is_busy()
	if not active and carrying:
		if _driving_bones:
			_release()
		_hold_arms()
		_carried = true
		return
	if _carried:
		_carried = false
		skeleton.reset_bone_poses()
	if not active:
		if _driving_bones:
			_release()
		return
	if not _driving_bones:
		_driving_bones = true
		if is_instance_valid(animation_player):
			animation_player.set_meta("posing", true)
			animation_player.pause()
	_skip += 1
	var model := get_parent() as Node3D
	var camera := get_viewport().get_camera_3d()
	if camera != null and model != null and not is_busy():
		var distance := camera.global_position.distance_to(model.global_position)
		if distance > 45.0 or (distance > 18.0 and _skip % 3 != 0):
			return
	_apply(minf(1.0, delta * (22.0 if is_busy() else 8.0)))


func _hold_arms() -> void:
	for side in ["l", "r"]:
		var mirror := 1.0 if side == "l" else -1.0
		var side_turn := Quaternion(Vector3.BACK, deg_to_rad(mirror * (6.0 - float(_arm_down[side]))))
		_set_bone("arm_" + side, Quaternion(Vector3.RIGHT, deg_to_rad(-25.0)) * side_turn, 1.0)
		var rest_side := Quaternion(Vector3.BACK, deg_to_rad(mirror * -float(_arm_down[side])))
		_set_bone("fore_" + side, rest_side.inverse() * Quaternion(Vector3.RIGHT, deg_to_rad(-70.0)) * rest_side, 1.0)


func _release() -> void:
	_driving_bones = false
	skeleton.reset_bone_poses()
	if is_instance_valid(animation_player):
		animation_player.set_meta("posing", false)


func _target() -> Dictionary:
	var t := _time
	# arm: [raise forward, lift away from body, elbow bend]; leg: [hip forward, knee bend, spread]
	var p := {"drop": 0.0, "lean": 0.0, "twist": 0.0, "head": 0.0, "look": 0.0, "arm_l": [2.0, 6.0, 8.0], "arm_r": [2.0, 6.0, 8.0], "leg_l": [0.0, 0.0, 0.0], "leg_r": [0.0, 0.0, 0.0]}
	if pose in SEATED:
		p.drop = 0.44
		p.leg_l = [88.0, 88.0, 4.0]
		p.leg_r = [88.0, 88.0, 4.0]
		p.arm_l = [28.0, 4.0, 55.0]
		p.arm_r = [28.0, 4.0, 55.0]
		p.lean = -3.0 + sin(t * 1.3) * 1.5
		p.look = sin(t * 0.4) * 22.0
	match pose:
		"sit_talk":
			p.arm_r = [35.0 + sin(t * 2.6) * 12.0, 12.0, 75.0 + sin(t * 3.4) * 20.0]
		"sit_eat":
			var bite := maxf(0.0, sin(t * 2.2))
			p.arm_r = [40.0 + bite * 15.0, 6.0, 70.0 + bite * 65.0]
			p.lean = 8.0
			p.head = 8.0 + bite * 8.0
			p.look = 0.0
		"sit_read":
			p.arm_l = [30.0, 2.0, 85.0]
			p.arm_r = [30.0, 2.0, 85.0]
			p.head = 20.0
			p.look = sin(t * 0.9) * 5.0
		"talk":
			p.arm_l = [12.0 + sin(t * 1.9) * 10.0, 10.0, 45.0 + sin(t * 2.3) * 25.0]
			p.arm_r = [22.0 + sin(t * 2.7) * 16.0, 14.0, 70.0 + sin(t * 3.1) * 30.0]
			p.head = sin(t * 2.1) * 5.0
			p.twist = sin(t * 0.8) * 5.0
		"listen":
			p.arm_l = [14.0, 2.0, 70.0]
			p.arm_r = [18.0, 2.0, 80.0]
			p.head = 3.0 + maxf(0.0, sin(t * 2.4)) * 7.0
		"wave":
			p.arm_r = [20.0, 105.0, 45.0 + sin(t * 9.0) * 28.0]
		"phone":
			p.arm_r = [30.0, 18.0, 142.0]
			p.head = -3.0
			p.look = -12.0 + sin(t * 0.7) * 8.0
			p.arm_l = [sin(t * 1.4) * 10.0, 8.0, 20.0]
		"text":
			p.arm_l = [24.0, 0.0, 95.0 + sin(t * 8.0) * 3.0]
			p.arm_r = [24.0, 0.0, 95.0 + sin(t * 9.0) * 3.0]
			p.head = 24.0
		"type", "serve":
			p.arm_l = [32.0, 6.0, 62.0 + sin(t * 7.0) * 7.0]
			p.arm_r = [32.0, 6.0, 62.0 + sin(t * 8.3 + 1.0) * 7.0]
			p.head = 14.0
			if pose == "serve":
				p.twist = sin(t * 0.9) * 18.0
				p.look = sin(t * 0.9) * 10.0
		"sweep":
			p.lean = 24.0
			p.twist = sin(t * 2.6) * 24.0
			p.arm_l = [48.0, 4.0, 30.0]
			p.arm_r = [32.0, 4.0, 55.0]
			p.head = 10.0
		"fold_arms":
			p.arm_l = [22.0, -4.0, 100.0]
			p.arm_r = [30.0, -4.0, 105.0]
			p.look = sin(t * 0.55) * 35.0
		"stretch":
			var reach := 0.5 + 0.5 * sin(t * 1.6)
			p.arm_l = [5.0, 30.0 + reach * 130.0, 10.0]
			p.arm_r = [5.0, 30.0 + reach * 130.0, 10.0]
			p.lean = sin(t * 0.8) * 8.0
		"curls":
			p.arm_l = [6.0, 6.0, 15.0 + (0.5 + 0.5 * sin(t * 3.0)) * 120.0]
			p.arm_r = [6.0, 6.0, 15.0 + (0.5 - 0.5 * sin(t * 3.0)) * 120.0]
			p.leg_l = [0.0, 6.0, 7.0]
			p.leg_r = [0.0, 6.0, 7.0]
		"squats":
			var down := 0.5 + 0.5 * sin(t * 2.6)
			p.drop = down * 0.34
			p.leg_l = [down * 78.0, down * 112.0, 8.0]
			p.leg_r = [down * 78.0, down * 112.0, 8.0]
			p.lean = down * 28.0
			p.arm_l = [30.0 + down * 60.0, 4.0, 10.0]
			p.arm_r = [30.0 + down * 60.0, 4.0, 10.0]
		"jacks":
			var open := 0.5 + 0.5 * sin(t * 6.0)
			p.arm_l = [0.0, 10.0 + open * 140.0, 8.0]
			p.arm_r = [0.0, 10.0 + open * 140.0, 8.0]
			p.leg_l = [0.0, 0.0, open * 22.0]
			p.leg_r = [0.0, 0.0, open * 22.0]
			p.drop = 0.03 - open * 0.03
		"hoops":
			var cycle := fposmod(t * 0.8, 1.0)
			var crouch := maxf(0.0, sin(minf(cycle * 2.0, 1.0) * PI))
			var shoot := clampf((cycle - 0.45) * 4.0, 0.0, 1.0) * clampf((1.0 - cycle) * 5.0, 0.0, 1.0)
			p.drop = crouch * 0.14
			p.leg_l = [crouch * 34.0, crouch * 62.0, 5.0]
			p.leg_r = [crouch * 34.0, crouch * 62.0, 5.0]
			p.arm_l = [55.0 + shoot * 105.0, 6.0, 95.0 - shoot * 80.0]
			p.arm_r = [55.0 + shoot * 105.0, 6.0, 95.0 - shoot * 80.0]
			p.head = -shoot * 14.0
		"dance":
			var beat := sin(t * 6.0)
			p.drop = absf(beat) * 0.07
			p.leg_l = [maxf(0.0, beat) * 22.0, maxf(0.0, beat) * 40.0 + 6.0, 8.0]
			p.leg_r = [maxf(0.0, -beat) * 22.0, maxf(0.0, -beat) * 40.0 + 6.0, 8.0]
			p.twist = sin(t * 3.0) * 22.0
			p.arm_l = [25.0 + beat * 30.0, 45.0 + sin(t * 3.0) * 40.0, 70.0]
			p.arm_r = [25.0 - beat * 30.0, 45.0 - sin(t * 3.0) * 40.0, 70.0]
		"fight", "shoot":
			var bob := sin(t * 7.0)
			p.drop = 0.07 + bob * 0.012
			p.leg_l = [22.0, 24.0, 8.0]
			p.leg_r = [-16.0, 22.0, 8.0]
			p.lean = 9.0
			p.twist = -14.0
			p.arm_l = [52.0, 6.0, 108.0 + bob * 6.0]
			p.arm_r = [38.0, 6.0, 122.0 - bob * 6.0]
			if pose == "shoot":
				p.arm_r = [90.0, 0.0, 2.0]
				p.arm_l = [78.0, -8.0, 28.0]
				p.twist = 0.0
	if _punch > 0.0:
		var reach := sin((1.0 - _punch / 0.34) * PI)
		p["arm_" + _punch_side] = [40.0 + reach * 55.0, 4.0, 115.0 - reach * 112.0]
		p.twist = (-1.0 if _punch_side == "l" else 1.0) * reach * 30.0
		p.lean = 10.0 + reach * 10.0
	if blocking:
		p.arm_l = [75.0, 4.0, 130.0]
		p.arm_r = [75.0, 4.0, 130.0]
		p.head = 14.0
		p.drop = 0.08
	if _kick > 0.0:
		var swing := sin((1.0 - _kick / 0.5) * PI)
		p.leg_r = [swing * 95.0, (1.0 - swing) * 50.0, 4.0]
		p.lean = -swing * 16.0
		p.arm_l = [30.0, 30.0, 60.0]
		p.arm_r = [-20.0, 25.0, 40.0]
	if _flinch > 0.0:
		var jolt := _flinch / 0.35
		p.lean = -20.0 * jolt
		p.head = -18.0 * jolt
		p.arm_l = [30.0, 25.0 + 25.0 * jolt, 80.0]
		p.arm_r = [30.0, 25.0 + 25.0 * jolt, 80.0]
	return p


func _apply(weight: float) -> void:
	var p := _target()
	var body := Quaternion(Vector3.RIGHT, deg_to_rad(p.lean * 0.5))
	var turn := Quaternion(Vector3.UP, deg_to_rad(p.twist * 0.5))
	_set_bone("spine", turn * body, weight)
	_set_bone("chest", turn * body, weight)
	_set_bone("head", Quaternion(Vector3.UP, deg_to_rad(p.look)) * Quaternion(Vector3.RIGHT, deg_to_rad(p.head)), weight)
	for side in ["l", "r"]:
		var mirror := 1.0 if side == "l" else -1.0
		var arm: Array = p["arm_" + side]
		# Bring the rest-pose arm down to the side, then lift it as asked.
		var side_turn := Quaternion(Vector3.BACK, deg_to_rad(mirror * (float(arm[1]) - float(_arm_down[side]))))
		var raise := Quaternion(Vector3.RIGHT, deg_to_rad(-float(arm[0])))
		_set_bone("arm_" + side, raise * side_turn, weight)
		var rest_side := Quaternion(Vector3.BACK, deg_to_rad(mirror * -float(_arm_down[side])))
		_set_bone("fore_" + side, rest_side.inverse() * Quaternion(Vector3.RIGHT, deg_to_rad(-float(arm[2]))) * rest_side, weight)
		var leg: Array = p["leg_" + side]
		_set_bone("leg_" + side, Quaternion(Vector3.RIGHT, deg_to_rad(-float(leg[0]))) * Quaternion(Vector3.BACK, deg_to_rad(mirror * float(leg[2]))), weight)
		_set_bone("shin_" + side, Quaternion(Vector3.RIGHT, deg_to_rad(float(leg[1]))), weight)
	if bones.has("hips"):
		var index: int = bones.hips
		var rest := skeleton.get_bone_rest(index).origin
		var scale_y := 1.0
		var parent := skeleton.get_bone_parent(index)
		if parent >= 0:
			scale_y = maxf(0.001, skeleton.get_bone_global_rest(parent).basis.get_scale().y)
		var height := maxf(0.2, skeleton.get_bone_global_rest(index).origin.y)
		var target := rest + Vector3(0.0, -float(p.drop) * (height / 0.966) / scale_y, 0.0)
		skeleton.set_bone_pose_position(index, skeleton.get_bone_pose_position(index).lerp(target, weight))


# `delta_rotation` is how the bone turns in model space, relative to its parent.
func _set_bone(part: String, delta_rotation: Quaternion, weight: float) -> void:
	if not bones.has(part):
		return
	var index: int = bones[part]
	var parent := skeleton.get_bone_parent(index)
	var parent_rest := Quaternion.IDENTITY
	if parent >= 0:
		parent_rest = skeleton.get_bone_global_rest(parent).basis.orthonormalized().get_rotation_quaternion()
	var rest := skeleton.get_bone_global_rest(index).basis.orthonormalized().get_rotation_quaternion()
	var target := (parent_rest.inverse() * delta_rotation * rest).normalized()
	skeleton.set_bone_pose_rotation(index, skeleton.get_bone_pose_rotation(index).slerp(target, weight))
