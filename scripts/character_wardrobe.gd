extends RefCounted
class_name CharacterWardrobe

const CITIZEN_TINTS := [
	Color(0.95, 0.95, 0.95), Color(0.9, 0.55, 0.5), Color(0.55, 0.7, 0.95), Color(0.6, 0.85, 0.6),
	Color(0.95, 0.85, 0.5), Color(0.75, 0.6, 0.9), Color(0.5, 0.8, 0.82), Color(0.95, 0.7, 0.45),
	Color(0.55, 0.55, 0.62), Color(0.85, 0.65, 0.75), Color(0.65, 0.55, 0.45), Color(0.45, 0.6, 0.55),
]

const ORANGE := Color(0.93, 0.42, 0.06)
const NAVY := Color(0.07, 0.11, 0.27)

static func uniform_of(identity_id: String) -> String:
	if identity_id.begins_with("inmate_") or identity_id == "prisoner_player":
		return "prisoner"
	if identity_id.begins_with("guard_") or identity_id == "attendant_prison":
		return "officer"
	return ""

static func apply(model: Node3D, identity_id: String, asset_id: String) -> void:
	var uniform := uniform_of(identity_id)
	if uniform != "":
		dress(model, uniform)
		return
	var palette := _palette(identity_id, asset_id)
	_tint_clothing(model, palette)
	_add_role_accessory(model, asset_id, identity_id)


static func _palette(identity_id: String, _asset_id: String) -> Color:
	var palettes := {
		"franklin": Color(0.78, 0.84, 0.96),
		"maya": Color(0.88, 0.72, 0.82),
		"brad": Color(0.82, 0.88, 0.98),
		"stranger_1": Color(0.78, 0.84, 0.92),
		"stranger_2": Color(0.94, 0.78, 0.52),
		"stranger_3": Color(0.92, 0.58, 0.24),
		"stranger_4": Color(0.88, 0.72, 0.92),
		"stranger_5": Color(0.62, 0.78, 0.88),
		"stranger_6": Color(0.72, 0.9, 0.76),
		"stranger_7": Color(0.68, 0.74, 0.82),
		"attendant_bank": Color(0.78, 0.84, 0.98),
		"attendant_hospital": Color(0.82, 0.96, 0.94),
		"attendant_market": Color(0.96, 0.76, 0.52),
		"attendant_cafe": Color(0.92, 0.72, 0.62),
		"attendant_dealership": Color(0.74, 0.82, 0.94),
		"attendant_university": Color(0.82, 0.78, 0.96),
		"attendant_prison": Color(0.28, 0.34, 0.42),
		"inmate_01": Color(0.92, 0.62, 0.28),
		"inmate_02": Color(0.92, 0.62, 0.28),
		"inmate_03": Color(0.92, 0.62, 0.28),
		"inmate_04": Color(0.92, 0.62, 0.28)
	}
	if identity_id.begins_with("citizen_"):
		return CITIZEN_TINTS[absi((identity_id + ":clothes").hash()) % CITIZEN_TINTS.size()]
	return palettes.get(identity_id, Color(0.9, 0.9, 0.9))


static func _tint_clothing(node: Node, tint: Color) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			for surface_index in range(mesh_instance.mesh.get_surface_count()):
				var source := mesh_instance.get_active_material(surface_index)
				if source is StandardMaterial3D:
					var material := source.duplicate() as StandardMaterial3D
					var label := (material.resource_name + " " + str(mesh_instance.name)).to_lower()
					if label.contains("cloth") or label.contains("shirt") or label.contains("pants") or label.contains("jacket") or label.contains("dress") or label.contains("uniform") or label.contains("coat") or label.contains("fabric") or label.contains("suit"):
						material.albedo_color = material.albedo_color * tint
						mesh_instance.set_surface_override_material(surface_index, material)
	for child in node.get_children():
		_tint_clothing(child, tint)


static func _add_role_accessory(model: Node3D, asset_id: String, _identity_id: String) -> void:
	var skeleton := _find_skeleton(model)
	if not is_instance_valid(skeleton):
		return
	var bone_name := ""
	var accessory_name := ""
	match asset_id:
		"construction-worker":
			bone_name = _find_bone(skeleton, ["head"])
			accessory_name = "hard_hat"
		"doctor":
			bone_name = _find_bone(skeleton, ["spine2", "chest", "spine"])
			accessory_name = "medical_badge"
		"soldier":
			bone_name = _find_bone(skeleton, ["spine2", "chest", "spine"])
			accessory_name = "field_vest"
		"business-man", "business-woman":
			bone_name = _find_bone(skeleton, ["spine2", "chest", "spine"])
			accessory_name = "lapel_pin"
		"runner-woman":
			bone_name = _find_bone(skeleton, ["spine2", "chest", "spine"])
			accessory_name = "sport_badge"
	if bone_name.is_empty():
		return
	var attachment := BoneAttachment3D.new()
	attachment.name = "Wardrobe_" + accessory_name
	attachment.bone_name = bone_name
	skeleton.add_child(attachment)
	var item := MeshInstance3D.new()
	item.name = accessory_name
	var material := StandardMaterial3D.new()
	material.roughness = 0.58
	match accessory_name:
		"hard_hat":
			var helmet := SphereMesh.new()
			helmet.radius = 0.22
			helmet.height = 0.16
			item.mesh = helmet
			material.albedo_color = Color(1.0, 0.48, 0.08)
			item.position = Vector3(0, 0.12, 0)
		"medical_badge":
			var badge := Shapes.box(Vector3(0.12, 0.16, 0.025))
			item.mesh = badge
			material.albedo_color = Color(0.08, 0.58, 0.64)
			item.position = Vector3(0.16, 0.0, 0.12)
		"field_vest":
			var vest := Shapes.box(Vector3(0.34, 0.32, 0.12))
			item.mesh = vest
			material.albedo_color = Color(0.16, 0.22, 0.18)
			item.position = Vector3(0, -0.02, 0.12)
		"lapel_pin":
			var pin := SphereMesh.new()
			pin.radius = 0.035
			pin.height = 0.07
			item.mesh = pin
			material.albedo_color = Color(0.82, 0.65, 0.22)
			item.position = Vector3(0.13, 0.05, 0.13)
		"sport_badge":
			var band := Shapes.box(Vector3(0.24, 0.08, 0.16))
			item.mesh = band
			material.albedo_color = Color(0.18, 0.62, 0.42)
			item.position = Vector3(0, -0.08, 0.12)
	item.material_override = material
	attachment.add_child(item)


static func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var result := _find_skeleton(child)
		if is_instance_valid(result):
			return result
	return null


static func _find_bone(skeleton: Skeleton3D, candidates: Array[String]) -> String:
	for index in range(skeleton.get_bone_count()):
		var name := skeleton.get_bone_name(index).to_lower()
		for candidate in candidates:
			if name.contains(candidate):
				return skeleton.get_bone_name(index)
	return ""


# Prisoners wear orange with a number patch; officers wear navy with a peaked
# cap, black belt and gold badge. The garments hang on the skeleton, so any of
# the character models can wear them.
static func dress(model: Node3D, role: String) -> void:
	var cloth := _cloth(ORANGE if role == "prisoner" else NAVY)
	var skeleton := _find_skeleton(model)
	if not is_instance_valid(skeleton):
		_dress_figure(model, role, cloth)
		return
	var lookup: Dictionary = {}
	for index in skeleton.get_bone_count():
		lookup[str(skeleton.get_bone_name(index)).to_lower().replace("mixamorig:", "").replace("mixamorig_", "").replace("_", "").replace(".", "")] = index
	var names: Dictionary = preload("res://scripts/body_animator.gd").BONE_NAMES.duplicate()
	names["neck"] = ["neck", "head"]
	names["hand_l"] = ["handl", "lefthand", "wristl"]
	names["hand_r"] = ["handr", "righthand", "wristr"]
	names["foot_l"] = ["footl", "leftfoot"]
	names["foot_r"] = ["footr", "rightfoot"]
	var bones: Dictionary = {}
	for part in names:
		for candidate in names[part]:
			if lookup.has(candidate):
				bones[part] = lookup[candidate]
				break
	if not bones.has("hips") or not bones.has("neck"):
		return
	var trunk := skeleton.get_bone_global_rest(bones.hips).origin.distance_to(skeleton.get_bone_global_rest(bones.neck).origin)
	# [from, to, thickness as a share of the trunk, depth squash]
	for piece in [["hips", "neck", 0.31, 0.68], ["arm_l", "fore_l", 0.13, 1.0], ["fore_l", "hand_l", 0.105, 1.0], ["arm_r", "fore_r", 0.13, 1.0], ["fore_r", "hand_r", 0.105, 1.0], ["leg_l", "shin_l", 0.17, 1.0], ["shin_l", "foot_l", 0.13, 1.0], ["leg_r", "shin_r", 0.17, 1.0], ["shin_r", "foot_r", 0.13, 1.0]]:
		if bones.has(piece[0]) and bones.has(piece[1]):
			_garment(skeleton, bones[piece[0]], bones[piece[1]], trunk * float(piece[2]), float(piece[3]), cloth)
	var chest: int = bones.get("chest", bones.get("spine", bones.hips))
	if role == "prisoner":
		_pin(skeleton, chest, Vector3(0.1, 0.0, 0.25) * trunk, Vector3(0.22, 0.12, 0.02) * trunk, _cloth(Color(0.95, 0.95, 0.9)))
	else:
		_pin(skeleton, chest, Vector3(0.12, 0.06, 0.25) * trunk, Vector3(0.11, 0.13, 0.03) * trunk, _cloth(Color(0.95, 0.76, 0.2)))
		_pin(skeleton, bones.hips, Vector3.ZERO, Vector3(0.66, 0.09, 0.48) * trunk, _cloth(Color(0.03, 0.03, 0.04)))
		if bones.has("head"):
			_pin(skeleton, bones.head, Vector3(0, 0.34, 0.02) * trunk, Vector3(0.36, 0.12, 0.36) * trunk, cloth)
			_pin(skeleton, bones.head, Vector3(0, 0.29, 0.21) * trunk, Vector3(0.28, 0.03, 0.16) * trunk, _cloth(Color(0.03, 0.03, 0.04)))

static func _cloth(tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.85
	return material

static func _attach(skeleton: Skeleton3D, bone: int) -> BoneAttachment3D:
	var holder := BoneAttachment3D.new()
	holder.name = "Uniform_%d_%d" % [bone, skeleton.get_child_count()]
	skeleton.add_child(holder)
	holder.bone_name = skeleton.get_bone_name(bone)
	return holder

static func _garment(skeleton: Skeleton3D, from: int, to: int, radius: float, squash: float, cloth: Material) -> void:
	var rest := skeleton.get_bone_global_rest(from)
	var end := rest.affine_inverse() * skeleton.get_bone_global_rest(to).origin
	var length := skeleton.get_bone_global_rest(to).origin.distance_to(rest.origin)
	if length < 0.0001 or end.length() < 0.0001:
		return
	var scale := end.length() / length
	var along := end.normalized()
	var side := (rest.basis.inverse() * Vector3.RIGHT).normalized()
	if absf(side.dot(along)) > 0.9:
		side = (rest.basis.inverse() * Vector3.UP).normalized()
	side = (side - along * side.dot(along)).normalized()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * scale * 0.9
	mesh.bottom_radius = radius * scale
	mesh.height = end.length() * 1.08
	mesh.radial_segments = 8
	mesh.rings = 1
	var part := MeshInstance3D.new()
	part.name = "UniformCloth"
	part.mesh = mesh
	part.material_override = cloth
	part.transform = Transform3D(Basis(side, along, side.cross(along) * squash), end * 0.5)
	part.visibility_range_end = 75.0
	_attach(skeleton, from).add_child(part)

# A small block placed in model directions (up is up), measured from a bone.
static func _pin(skeleton: Skeleton3D, bone: int, offset: Vector3, size: Vector3, material: Material) -> void:
	var rest := skeleton.get_bone_global_rest(bone)
	var wanted := Transform3D(Basis.IDENTITY, rest.origin + offset)
	var part := MeshInstance3D.new()
	part.name = "UniformDetail"
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.material_override = material
	part.transform = rest.affine_inverse() * wanted
	part.visibility_range_end = 40.0
	_attach(skeleton, bone).add_child(part)

# The plain stand-in figure: legs, body, head.
static func _dress_figure(model: Node3D, role: String, cloth: Material) -> void:
	var parts := model.find_children("*", "MeshInstance3D", true, false)
	if parts.size() < 3:
		return
	(parts[0] as MeshInstance3D).material_override = cloth
	(parts[1] as MeshInstance3D).material_override = cloth
	var extras: Array = []
	if role == "prisoner":
		extras = [[Vector3(0.18, 0.1, 0.02), Vector3(0.08, 1.3, 0.26), Color(0.95, 0.95, 0.9)]]
	else:
		extras = [[Vector3(0.38, 0.12, 0.38), Vector3(0, 1.9, 0), NAVY], [Vector3(0.26, 0.03, 0.16), Vector3(0, 1.84, 0.22), Color(0.03, 0.03, 0.04)],
			[Vector3(0.1, 0.12, 0.02), Vector3(0.1, 1.32, 0.26), Color(0.95, 0.76, 0.2)], [Vector3(0.54, 0.08, 0.54), Vector3(0, 0.88, 0), Color(0.03, 0.03, 0.04)]]
	for extra in extras:
		var part := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = extra[0]
		part.mesh = mesh
		part.material_override = _cloth(extra[2])
		part.position = extra[1]
		part.visibility_range_end = 40.0
		model.add_child(part)
