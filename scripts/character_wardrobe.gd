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

## The number a prisoner wears, the same every time for the same person.
static func prison_number(identity_id: String) -> String:
	if identity_id == "prisoner_player":
		return "IC-7001"
	return "IC-%04d" % (2000 + int(identity_id.trim_prefix("inmate_")))

static func apply(model: Node3D, identity_id: String, asset_id: String) -> void:
	var uniform := uniform_of(identity_id)
	if uniform != "":
		dress(model, uniform, prison_number(identity_id) if uniform == "prisoner" else "")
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


# Prisoners wear orange with a number on chest and back; officers wear navy with
# a peaked cap, black belt and gold badge. The model's own clothing is what gets
# coloured, so no shirt underneath can show through; head and hands keep theirs.
static var _uniform_cache: Dictionary = {}

static func dress(model: Node3D, role: String, number: String = "") -> void:
	var cloth := _cloth(ORANGE if role == "prisoner" else NAVY)
	var skeleton := _find_skeleton(model)
	if not is_instance_valid(skeleton):
		_dress_figure(model, role, cloth, number)
		return
	if skeleton.has_meta("uniform"):
		return
	skeleton.set_meta("uniform", role)
	var bones := _named_bones(skeleton)
	if not bones.has("hips") or not bones.has("neck"):
		return
	var hips := skeleton.get_bone_global_rest(bones.hips).origin
	var neck := skeleton.get_bone_global_rest(bones.neck).origin
	var trunk := hips.distance_to(neck)
	var up := (neck - hips).normalized()
	var across := Vector3.RIGHT
	if bones.has("arm_l") and bones.has("arm_r"):
		across = skeleton.get_bone_global_rest(bones.arm_l).origin - skeleton.get_bone_global_rest(bones.arm_r).origin
	across = (across - up * across.dot(up)).normalized()
	var forward := across.cross(up).normalized()

	# Colour the clothes, and note where their surface lies for the details.
	var points := PackedVector3Array()
	var head_points := PackedVector3Array()
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null or part.skin == null:
			continue
		var made := _uniform_mesh(part, skeleton, role, cloth)
		if made.is_empty():
			continue
		# One uniformed mesh is shared by everyone wearing that model.
		var kept: Dictionary = {}
		for pair in made.skin_surfaces:
			kept[pair[0]] = part.get_active_material(pair[1])
		part.material_override = null
		part.mesh = made.mesh
		for index in part.get_surface_override_material_count():
			part.set_surface_override_material(index, kept.get(index))
		points.append_array(made.cloth_points)
		head_points.append_array(made.head_points)

	var chest_height := trunk * 0.7
	var chest := _extent(points, hips, across, up, forward, chest_height, trunk * 0.12, trunk * 0.32)
	var chest_bone: int = bones.get("chest", bones.get("spine", bones.hips))
	var middle := hips + up * chest_height
	var front := Basis(across, up, forward)
	var back := Basis(-across, up, -forward)
	var white := _cloth(Color(0.96, 0.96, 0.92))
	var gold := _cloth(Color(0.95, 0.76, 0.2))
	var black := _cloth(Color(0.03, 0.03, 0.04))
	if role == "prisoner":
		var face := middle + forward * (chest.y + trunk * 0.06) + across * trunk * 0.04
		_place(skeleton, chest_bone, Transform3D(front, face), Vector3(0.34, 0.14, 0.012) * trunk, white)
		_print(skeleton, chest_bone, Transform3D(front, face + forward * trunk * 0.012), number, trunk * 0.1, Color(0.04, 0.04, 0.05))
		var behind := middle + forward * (chest.x - trunk * 0.035)
		_place(skeleton, chest_bone, Transform3D(back, behind), Vector3(0.56, 0.22, 0.012) * trunk, white)
		_print(skeleton, chest_bone, Transform3D(back, behind - forward * trunk * 0.012), number, trunk * 0.17, Color(0.04, 0.04, 0.05))
	else:
		_place(skeleton, chest_bone, Transform3D(front, middle + forward * (chest.y + trunk * 0.02) + across * trunk * 0.14), Vector3(0.11, 0.13, 0.02) * trunk, gold)
		var waist := _extent(points, hips, across, up, forward, trunk * 0.1, trunk * 0.08, trunk * 0.4)
		var deep := waist.y - waist.x + trunk * 0.04
		var wide := waist.w - waist.z + trunk * 0.04
		var centre := hips + up * trunk * 0.1 + forward * (waist.y + waist.x) * 0.5 + across * (waist.w + waist.z) * 0.5
		_place(skeleton, bones.hips, Transform3D(front, centre), Vector3(wide, trunk * 0.08, deep), black)
		if bones.has("head") and not head_points.is_empty():
			var head: Vector3 = skeleton.get_bone_global_rest(bones.head).origin
			var top := 0.0
			var reach := 0.0
			for point in head_points:
				top = maxf(top, (point - head).dot(up))
			for point in head_points:
				if (point - head).dot(up) > top - trunk * 0.18:
					reach = maxf(reach, absf((point - head).dot(across)))
			var crown := head + up * (top - trunk * 0.07)
			_place(skeleton, bones.head, Transform3D(front, crown), Vector3(reach * 2.2, trunk * 0.12, reach * 2.3), cloth)
			_place(skeleton, bones.head, Transform3D(front, crown - up * trunk * 0.05 + forward * reach * 1.3), Vector3(reach * 1.7, trunk * 0.025, reach * 0.9), black)

static func _named_bones(skeleton: Skeleton3D) -> Dictionary:
	var lookup: Dictionary = {}
	for index in skeleton.get_bone_count():
		lookup[_plain(skeleton.get_bone_name(index))] = index
	var names: Dictionary = preload("res://scripts/body_animator.gd").BONE_NAMES.duplicate()
	names["neck"] = ["neck", "head"]
	var bones: Dictionary = {}
	for part in names:
		for candidate in names[part]:
			if lookup.has(candidate):
				bones[part] = lookup[candidate]
				break
	return bones

static func _plain(bone: String) -> String:
	return bone.to_lower().replace("mixamorig:", "").replace("mixamorig_", "").replace("mixamorig", "").replace("_", "").replace(".", "")

# Which bones carry skin or shoes: these keep the model's own look.
static func _bare(bone: String) -> int:
	var name := _plain(bone)
	for word in ["head", "neck", "eye", "jaw", "hair", "teeth", "tongue"]:
		if name.contains(word):
			return 2
	for word in ["hand", "thumb", "index", "middle", "ring", "pinky", "finger", "wrist", "foot", "toe"]:
		if name.contains(word):
			return 1
	return 0

## A copy of the mesh with the clothed triangles in the uniform colour.
static func _uniform_mesh(part: MeshInstance3D, skeleton: Skeleton3D, role: String, cloth: Material) -> Dictionary:
	var source := part.mesh as ArrayMesh
	if source == null:
		return {}
	var key := "%d:%s" % [source.get_instance_id(), role]
	if _uniform_cache.has(key):
		return _uniform_cache[key]
	var skin := part.skin
	var bone_of: Array[int] = []
	var bare: Array[int] = []
	var to_rest: Array[Transform3D] = []
	for bind in skin.get_bind_count():
		var bone := skin.get_bind_bone(bind)
		if bone < 0:
			bone = skeleton.find_bone(skin.get_bind_name(bind))
		bone_of.append(bone)
		bare.append(0 if bone < 0 else _bare(skeleton.get_bone_name(bone)))
		to_rest.append(Transform3D() if bone < 0 else skeleton.get_bone_global_rest(bone) * skin.get_bind_pose(bind))
	var mesh := ArrayMesh.new()
	for shape in source.get_blend_shape_count():
		mesh.add_blend_shape(source.get_blend_shape_name(shape))
	mesh.blend_shape_mode = source.blend_shape_mode
	var skin_surfaces: Array = []
	var cloth_points := PackedVector3Array()
	var head_points := PackedVector3Array()
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null or arrays[Mesh.ARRAY_BONES] == null:
			return {}
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / vertices.size()
		var open := PackedByteArray()
		open.resize(vertices.size())
		for vertex in vertices.size():
			var share := 0.0
			var head_share := 0.0
			var main := 0
			var best := -1.0
			for slot in per:
				var weight := weights[vertex * per + slot]
				var bind := bones[vertex * per + slot]
				if weight > best:
					best = weight
					main = bind
				if bare[bind] > 0:
					share += weight
				if bare[bind] == 2:
					head_share += weight
			var point := to_rest[main] * vertices[vertex]
			if share > 0.55:
				open[vertex] = 1
				if head_share > 0.55:
					head_points.append(point)
			else:
				cloth_points.append(point)
		var indices := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] != null:
			indices = arrays[Mesh.ARRAY_INDEX]
		else:
			indices.resize(vertices.size())
			for vertex in vertices.size():
				indices[vertex] = vertex
		var covered := PackedInt32Array()
		var shown := PackedInt32Array()
		for corner in range(0, indices.size() - 2, 3):
			var count := open[indices[corner]] + open[indices[corner + 1]] + open[indices[corner + 2]]
			for step in 3:
				if count >= 2:
					shown.append(indices[corner + step])
				else:
					covered.append(indices[corner + step])
		# Extra data channels need their formats repeated, or the surface is refused.
		var custom := ((1 << (Mesh.ARRAY_FORMAT_CUSTOM_BITS * 4)) - 1) << Mesh.ARRAY_FORMAT_CUSTOM_BASE
		var flags := source.surface_get_format(surface) & (custom | Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		var shapes := source.surface_get_blend_shape_arrays(surface)
		for group in [[covered, true], [shown, false]]:
			if group[0].is_empty():
				continue
			arrays[Mesh.ARRAY_INDEX] = group[0]
			var before := mesh.get_surface_count()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, shapes, {}, flags)
			if mesh.get_surface_count() == before:
				return {} # Leave the model as it was rather than lose part of it.
			if group[1]:
				mesh.surface_set_material(mesh.get_surface_count() - 1, cloth)
			else:
				skin_surfaces.append([mesh.get_surface_count() - 1, surface])
	if mesh.get_surface_count() == 0:
		return {}
	var made := {"mesh": mesh, "skin_surfaces": skin_surfaces, "cloth_points": cloth_points, "head_points": head_points}
	_uniform_cache[key] = made
	return made

## How far the clothing reaches at a height: (back, front, one side, other side).
static func _extent(points: PackedVector3Array, origin: Vector3, across: Vector3, up: Vector3, forward: Vector3, height: float, band: float, half: float) -> Vector4:
	var reach := Vector4(INF, -INF, INF, -INF)
	for point in points:
		var from := point - origin
		var side := from.dot(across)
		if absf(from.dot(up) - height) > band or absf(side) > half:
			continue
		var depth := from.dot(forward)
		reach = Vector4(minf(reach.x, depth), maxf(reach.y, depth), minf(reach.z, side), maxf(reach.w, side))
	if not is_finite(reach.x):
		return Vector4(-half, half, -half, half) * 0.7
	return reach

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

# A small block at a place given in the skeleton's rest pose, moving with a bone.
static func _place(skeleton: Skeleton3D, bone: int, wanted: Transform3D, size: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	part.name = "UniformDetail"
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.material_override = material
	part.transform = skeleton.get_bone_global_rest(bone).affine_inverse() * wanted
	part.visibility_range_end = 40.0
	_attach(skeleton, bone).add_child(part)

static func _print(skeleton: Skeleton3D, bone: int, wanted: Transform3D, text: String, height: float, ink: Color) -> void:
	if text.is_empty():
		return
	var label := _number_label(text, height, ink)
	label.transform = skeleton.get_bone_global_rest(bone).affine_inverse() * wanted
	_attach(skeleton, bone).add_child(label)

static func _number_label(text: String, height: float, ink: Color) -> Label3D:
	var label := Label3D.new()
	label.name = "UniformNumber"
	label.text = text
	label.font_size = 64
	label.pixel_size = height / 64.0
	label.modulate = ink
	label.outline_size = 0
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.visibility_range_end = 30.0
	return label

# The plain stand-in figure: legs, body, head.
static func _dress_figure(model: Node3D, role: String, cloth: Material, number: String = "") -> void:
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
	if role == "prisoner" and not number.is_empty():
		var label := _number_label(number, 0.07, Color(0.04, 0.04, 0.05))
		label.position = Vector3(0.08, 1.3, 0.275)
		model.add_child(label)
	for extra in extras:
		var part := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = extra[0]
		part.mesh = mesh
		part.material_override = _cloth(extra[2])
		part.position = extra[1]
		part.visibility_range_end = 40.0
		model.add_child(part)
