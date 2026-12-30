class_name SceneryBatcher
extends RefCounted

# A phone struggles with thousands of separate draws. Once the city is built,
# fixed shapes that share a look and stand in the same patch of ground are joined
# into one mesh. Small things also stop casting shadows and drop out of sight.

const CELL := 32.0
## Scripts that only build scenery: what they put down never moves by itself.
const BUILDERS := ["city.gd", "world_builder.gd", "district_expansion.gd", "world_places.gd", "prison_complex.gd"]


## containers are nodes that are shown and hidden as a whole, so nothing is
## merged out of them.
static func bake_scenery(root: Node3D, containers: Array) -> Dictionary:
	_cull_labels_and_lights(root)
	var groups := {}
	var stack: Array = [[root, root]]
	while not stack.is_empty():
		await Breather.rest(root)
		var entry: Array = stack.pop_back()
		var node: Node = entry[0]
		var home: Node3D = entry[1]
		for child in node.get_children():
			if child.is_in_group("no_batch") or child is CharacterBody3D or child is RigidBody3D or child is AnimatableBody3D:
				continue
			if child is Node3D and not (child as Node3D).visible and not containers.has(child):
				continue
			var script: Script = child.get_script()
			if script != null and not BUILDERS.has(script.resource_path.get_file()):
				continue
			var next_home: Node3D = child as Node3D if containers.has(child) else home
			if child.get_child_count() == 0 and str(child.name).begins_with("@"):
				_collect(child, next_home, groups, true)
			stack.append([child, next_home])
	var gone := {}
	for group in groups.values():
		await Breather.rest(root)
		_join(group, gone)
	return _finish(groups, gone)


## One vehicle body: everything but the wheels becomes a mesh per material.
static func bake_body(visual_root: Node3D) -> void:
	var groups := {}
	var stack: Array = [visual_root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			var label := str(child.name).to_lower()
			if label.contains("wheel") or label.contains("steer") or child.get_script() != null or child.is_queued_for_deletion():
				continue
			if child is Node3D and not (child as Node3D).visible:
				continue
			if child.get_child_count() == 0:
				_collect(child, visual_root, groups, false)
			stack.append(child)
	var gone := {}
	for group in groups.values():
		_join(group, gone)
	_finish(groups, gone)


static func _collect(node: Node, home: Node3D, groups: Dictionary, scenery: bool) -> void:
	var mesh: Mesh
	var places: Array[Transform3D] = []
	var at := _relative(node as Node3D, home) if node is Node3D else Transform3D.IDENTITY
	if node is MeshInstance3D:
		mesh = node.mesh
		_simplify(mesh)
		places.append(at)
	elif node is MultiMeshInstance3D:
		var multi: MultiMesh = node.multimesh
		if multi == null or multi.use_colors or multi.use_custom_data:
			return
		mesh = multi.mesh
		_simplify(mesh)
		# Copies of a detailed shape are cheaper left as they are.
		if not mesh is BoxMesh and not mesh is PrismMesh and multi.instance_count > 1:
			return
		for index in multi.instance_count:
			places.append(at * multi.get_instance_transform(index))
	else:
		return
	if mesh == null or places.is_empty() or mesh.get_surface_count() != 1:
		return
	if mesh is ArrayMesh and (mesh.surface_get_primitive_type(0) != Mesh.PRIMITIVE_TRIANGLES or mesh.get_blend_shape_count() > 0):
		return
	var geometry := node as GeometryInstance3D
	var material: Material = geometry.material_override
	if material == null:
		material = node.get_active_material(0) if node is MeshInstance3D else mesh.surface_get_material(0)
	if not material is StandardMaterial3D or material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return
	if material.uv1_triplanar and not material.uv1_world_triplanar:
		return
	var size: Vector3 = mesh.get_aabb().size * places[0].basis.get_scale()
	var largest := maxf(absf(size.x), maxf(absf(size.y), absf(size.z)))
	var shadow := geometry.cast_shadow
	var reach := geometry.visibility_range_end
	if scenery:
		# A shadow from something smaller than a person is not missed.
		if largest < 1.6 or absf(size.y) < 0.2:
			shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if largest < 0.6:
			reach = 55.0 if reach <= 0.0 else minf(reach, 55.0)
		elif largest < 2.0:
			reach = 100.0 if reach <= 0.0 else minf(reach, 100.0)
	var look: Variant = _look(material)
	for place in places:
		var cell := Vector2i.ZERO
		# Long walls and roads keep their own cell, however far they reach.
		if scenery:
			cell = Vector2i(floori(place.origin.x / CELL), floori(place.origin.z / CELL))
		var key := [home, look, cell, shadow, reach]
		if not groups.has(key):
			groups[key] = {"home": home, "material": material, "cell": cell, "shadow": shadow, "reach": reach, "scenery": scenery, "parts": [], "nodes": {}}
		groups[key].parts.append([mesh, place])
		groups[key].nodes[node] = true


## Round shapes start with thousands of triangles. A bush or a wheel on a phone
## screen needs a few dozen.
static func _simplify(mesh: Mesh) -> void:
	if mesh is SphereMesh:
		var big: bool = mesh.radius > 3.0
		mesh.radial_segments = mini(mesh.radial_segments, 24 if big else 10)
		mesh.rings = mini(mesh.rings, 12 if big else 5)
	elif mesh is CylinderMesh:
		var wide: bool = maxf(mesh.top_radius, mesh.bottom_radius) > 3.0
		mesh.radial_segments = mini(mesh.radial_segments, 32 if wide else 10)
		mesh.rings = 0
	elif mesh is TorusMesh:
		var large: bool = mesh.outer_radius > 3.0
		mesh.rings = mini(mesh.rings, 48 if large else 14)
		mesh.ring_segments = mini(mesh.ring_segments, 8 if large else 6)


static func _relative(node: Node3D, home: Node3D) -> Transform3D:
	var result := node.transform
	var parent := node.get_parent()
	while parent != home and parent != null:
		if parent is Node3D:
			result = (parent as Node3D).transform * result
		parent = parent.get_parent()
	return result


## Plain paints made twice with the same settings are the same paint. Glowing
## ones are kept apart, because lamps and windows are switched on one by one.
static func _look(material: StandardMaterial3D) -> Variant:
	if material.emission_enabled or material.normal_enabled:
		return material
	return "%s|%s|%s|%s|%s|%s|%s|%s|%s" % [material.albedo_color.to_html(), material.roughness, material.metallic, material.albedo_texture, material.uv1_scale, material.uv1_triplanar, material.shading_mode, material.cull_mode, material.texture_filter]


## Makes one mesh of a group, noting which nodes it replaces.
static func _join(group: Dictionary, gone: Dictionary) -> void:
	var parts: Array = group.parts
	if parts.size() < 2:
		return
	var centre := Vector3.ZERO
	if group.scenery:
		centre = Vector3((group.cell.x + 0.5) * CELL, 0.0, (group.cell.y + 0.5) * CELL)
	var tool := SurfaceTool.new()
	for part in parts:
		var place: Transform3D = part[1]
		place.origin -= centre
		tool.append_from(part[0], 0, place)
	var instance := MeshInstance3D.new()
	instance.mesh = tool.commit()
	instance.material_override = group.material
	instance.cast_shadow = group.shadow
	if group.reach > 0.0:
		# Measured from the middle of the cell, so nothing vanishes early.
		instance.visibility_range_end = group.reach + CELL * 0.75
	instance.position = centre
	(group.home as Node3D).add_child(instance)
	for node in group.nodes:
		gone[node] = true


# A node with several instances leaves only if every one of them was taken.
static func _finish(groups: Dictionary, gone: Dictionary) -> Dictionary:
	# Anything whose other copies were left as a single part has to stay.
	for group in groups.values():
		if group.parts.size() < 2:
			for node in group.nodes:
				if node is MultiMeshInstance3D and gone.has(node):
					var single: Array = group.parts[0]
					var instance := MeshInstance3D.new()
					instance.mesh = single[0]
					instance.material_override = group.material
					instance.cast_shadow = group.shadow
					instance.transform = single[1]
					(group.home as Node3D).add_child(instance)
	for node in gone:
		node.get_parent().remove_child(node)
		node.queue_free()
	return {"removed": gone.size()}


static func _cull_labels_and_lights(root: Node) -> void:
	for label in root.find_children("*", "Label3D", true, false):
		if label.visibility_range_end <= 0.0 and not label.is_in_group("no_batch") and not label.get_parent().is_in_group("no_batch"):
			label.visibility_range_end = 70.0
	for light in root.find_children("*", "OmniLight3D", true, false):
		light.distance_fade_enabled = true
		light.distance_fade_begin = 40.0
		light.distance_fade_length = 12.0
