extends RefCounted
class_name CharacterWardrobe

const CITIZEN_TINTS := [
	Color(0.95, 0.95, 0.95), Color(0.9, 0.55, 0.5), Color(0.55, 0.7, 0.95), Color(0.6, 0.85, 0.6),
	Color(0.95, 0.85, 0.5), Color(0.75, 0.6, 0.9), Color(0.5, 0.8, 0.82), Color(0.95, 0.7, 0.45),
	Color(0.55, 0.55, 0.62), Color(0.85, 0.65, 0.75), Color(0.65, 0.55, 0.45), Color(0.45, 0.6, 0.55),
]

static func apply(model: Node3D, identity_id: String, asset_id: String) -> void:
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
			var badge := BoxMesh.new()
			badge.size = Vector3(0.12, 0.16, 0.025)
			item.mesh = badge
			material.albedo_color = Color(0.08, 0.58, 0.64)
			item.position = Vector3(0.16, 0.0, 0.12)
		"field_vest":
			var vest := BoxMesh.new()
			vest.size = Vector3(0.34, 0.32, 0.12)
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
			var band := BoxMesh.new()
			band.size = Vector3(0.24, 0.08, 0.16)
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
