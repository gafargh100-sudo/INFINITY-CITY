extends RefCounted
## Runtime facial blend-shape and upper-body performance for dialogue scenes.

const DIALOGUE_UPDATE_INTERVAL := 0.1

static func apply(root: Node, emotion: String, gesture: String, delta: float) -> void:
	if not is_instance_valid(root):
		return

	# Facial rigs can contain many blend shapes and bones. Updating the entire
	# hierarchy every rendered frame stalls mobile gameplay during conversations.
	# Accumulate frame time and update dialogue posing at 10 Hz instead.
	var elapsed := float(root.get_meta("dialogue_performance_elapsed", 0.0)) + maxf(delta, 0.0)
	if elapsed < DIALOGUE_UPDATE_INTERVAL:
		root.set_meta("dialogue_performance_elapsed", elapsed)
		return
	root.set_meta("dialogue_performance_elapsed", 0.0)

	_apply_face_recursive(root, emotion, gesture)
	_apply_gesture_recursive(root, emotion, gesture, elapsed)

static func _apply_face_recursive(node: Node, emotion: String, gesture: String) -> void:
	var phase := float(Time.get_ticks_msec()) * 0.001
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		var mesh := mesh_instance.mesh
		if mesh is ArrayMesh:
			for index: int in range(int(mesh.get_blend_shape_count())):
				var shape_name := str(mesh.get_blend_shape_name(index)).to_lower().replace("_", "").replace("-", "")
				mesh_instance.set_blend_shape_value(index, _expression_weight(shape_name, emotion, gesture, phase))
	for child in node.get_children():
		_apply_face_recursive(child, emotion, gesture)

static func _expression_weight(shape_name: String, emotion: String, gesture: String = "neutral", phase: float = 0.0) -> float:
	shape_name = shape_name.to_lower().replace("_", "").replace("-", "")
	if shape_name.contains("blink"):
		var blink_phase := fposmod(phase, 3.7)
		return 1.0 if blink_phase > 3.58 and blink_phase < 3.70 else 0.0
	if shape_name.contains("mouthopen") or shape_name.contains("jawopen"):
		if emotion == "surprised":
			return 0.62
		if gesture == "talking" or gesture == "explaining":
			return maxf(0.0, sin(phase * 4.2)) * 0.20
		return 0.0
	var is_smile := shape_name.contains("smile") or shape_name.contains("happy")
	var is_frown := shape_name.contains("frown") or shape_name.contains("sad")
	var is_angry := shape_name.contains("angry") or shape_name.contains("browdown")
	var is_surprised := shape_name.contains("surprise") or shape_name.contains("jawopen")
	match emotion:
		"happy":
			return 0.72 if is_smile else 0.0
		"sad":
			return 0.62 if is_frown else (0.20 if shape_name.contains("browinner") else 0.0)
		"angry":
			return 0.58 if is_angry else (0.18 if shape_name.contains("tight") else 0.0)
		"surprised":
			return 0.62 if is_surprised else (0.22 if shape_name.contains("brow") else 0.0)
		"concerned":
			return 0.34 if is_frown or shape_name.contains("browinner") else 0.0
		_:
			return 0.0

static func _apply_gesture_recursive(node: Node, emotion: String, gesture: String, delta: float) -> void:
	if node is Skeleton3D and not node.has_meta("body_animator"):
		var skeleton := node as Skeleton3D
		var base_pose: Dictionary = skeleton.get_meta("dialogue_base_pose", {})
		if base_pose.is_empty():
			for bone_index in range(skeleton.get_bone_count()):
				base_pose[bone_index] = skeleton.get_bone_pose_rotation(bone_index)
			skeleton.set_meta("dialogue_base_pose", base_pose)
		for bone_index in range(skeleton.get_bone_count()):
			var base_rotation: Quaternion = base_pose.get(bone_index, Quaternion.IDENTITY)
			var bone_name := str(skeleton.get_bone_name(bone_index)).to_lower().replace("mixamorig:", "").replace("_", "")
			var offset := _gesture_offset(bone_name, gesture)
			var phase := float(Time.get_ticks_msec()) * 0.001
			var target := base_rotation * _face_bone_offset(bone_name, emotion, gesture, phase) * offset
			var current := skeleton.get_bone_pose_rotation(bone_index)
			skeleton.set_bone_pose_rotation(bone_index, current.slerp(target, minf(1.0, delta * 7.5)))
	for child in node.get_children():
		_apply_gesture_recursive(child, emotion, gesture, delta)

static func _face_bone_offset(bone_name: String, emotion: String, gesture: String = "neutral", phase: float = 0.0) -> Quaternion:
	var angle := 0.0
	if bone_name.contains("jaw"):
		angle = 0.18 if emotion == "surprised" else (-0.06 if emotion == "angry" else (sin(phase * 4.2) * 0.045 if gesture == "talking" or gesture == "explaining" else 0.0))
	elif bone_name.contains("eyelid") or bone_name.contains("upperlid") or bone_name.contains("lowerlid"):
		var blink_phase := fposmod(phase, 3.7)
		if blink_phase > 3.58 and blink_phase < 3.70:
			angle = -0.28 if bone_name.contains("upper") else 0.28
	elif bone_name.contains("brow") or bone_name.contains("eyebrow"):
		if emotion == "angry":
			angle = -0.10
		elif emotion == "sad" or emotion == "concerned":
			angle = 0.09
		elif emotion == "surprised":
			angle = 0.14
	if is_zero_approx(angle):
		return Quaternion.IDENTITY
	return Quaternion(Vector3.RIGHT, angle)

static func _gesture_offset(bone_name: String, gesture: String) -> Quaternion:
	var angle := 0.0
	var axis := Vector3.RIGHT
	var left := bone_name.contains("left") or bone_name.ends_with("l")
	var forearm := bone_name.contains("forearm") or bone_name.contains("lowerarm")
	var arm := (bone_name.contains("upperarm") or bone_name.contains("arm")) and not forearm
	var hand := bone_name.contains("hand")
	var spine := bone_name.contains("spine") or bone_name.contains("chest")
	var head := bone_name.contains("head") or bone_name.contains("neck")
	var gesture_phase := float(Time.get_ticks_msec()) * 0.003
	if gesture == "listening":
		if head:
			angle = 0.035 + sin(gesture_phase * 0.55) * 0.006
		elif spine:
			angle = 0.012 + sin(gesture_phase * 0.55) * 0.002
	elif gesture == "talking":
		if arm:
			angle = -0.24 if left else 0.28
		elif forearm or hand:
			angle = -0.18 if left else 0.34
	elif gesture == "explaining":
		if arm:
			angle = -0.62 if left else 0.68
		elif forearm:
			angle = -0.48 if left else 0.42
		elif hand:
			angle = -0.20
		elif spine:
			angle = -0.05
	elif gesture == "apologetic":
		if arm:
			angle = 0.18 if left else -0.18
		elif spine:
			angle = 0.10
	elif gesture == "angry":
		if arm:
			angle = -0.42 if left else 0.46
		elif forearm:
			angle = -0.28
	elif gesture == "welcoming":
		if arm:
			angle = -0.76 if left else 0.72
		elif forearm:
			angle = -0.24
	if angle == 0.0:
		return Quaternion.IDENTITY
	if gesture == "talking" or gesture == "explaining" or gesture == "welcoming":
		angle *= 0.78 + 0.22 * sin(gesture_phase)
	if arm or forearm or hand:
		axis = Vector3.FORWARD
	elif spine:
		axis = Vector3.UP
	return Quaternion(axis, angle)

static func get_facial_rig_report(root: Node) -> Dictionary:
	var report := {"blend_shapes": 0, "facial_bones": [], "skeletons": 0, "has_facial_controls": false}
	_collect_facial_rig_report(root, report)
	report["has_facial_controls"] = int(report["blend_shapes"]) > 0 or not (report["facial_bones"] as Array).is_empty()
	return report


static func _collect_facial_rig_report(node: Node, report: Dictionary) -> void:
	if node is MeshInstance3D:
		var mesh := (node as MeshInstance3D).mesh
		if mesh is ArrayMesh:
			for index: int in range(int(mesh.get_blend_shape_count())):
				report["blend_shapes"] = int(report["blend_shapes"]) + 1
	if node is Skeleton3D:
		report["skeletons"] = int(report["skeletons"]) + 1
		var skeleton := node as Skeleton3D
		for index in range(skeleton.get_bone_count()):
			var bone_name := str(skeleton.get_bone_name(index)).to_lower().replace("_", "").replace("-", "")
			if bone_name.contains("jaw") or bone_name.contains("eyebrow") or bone_name.contains("brow") or bone_name.contains("eyelid") or bone_name.contains("upperlid") or bone_name.contains("lowerlid"):
				var facial_bones: Array = report["facial_bones"]
				if not facial_bones.has(bone_name):
					facial_bones.append(bone_name)
				report["facial_bones"] = facial_bones
	for child in node.get_children():
		_collect_facial_rig_report(child, report)
