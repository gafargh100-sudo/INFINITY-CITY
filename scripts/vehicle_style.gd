extends RefCounted
class_name VehicleStyle

# One body style for every road vehicle: the car Zara (the hospital nurse) drives.
# Change STYLE_MODEL_ID here to restyle the whole city.

const STYLE_MODEL_ID := "rally-car-01"
const TARGET_LENGTH := 4.2


static func create() -> Node3D:
	var model := GameZoneAssets.get_style_model(STYLE_MODEL_ID)
	if model == null:
		return null
	var holder := Node3D.new()
	holder.name = "NurseStyleVehicle"
	holder.add_child(model)
	_fit(model)
	return holder


# Normalises authoring scale, heading and origin: nose along Z, wheels on the road.
static func _fit(model: Node3D) -> void:
	var bounds := _bounds(model, Transform3D.IDENTITY)
	if bounds.size.length() < 0.01:
		return
	if bounds.size.x > bounds.size.z:
		model.rotate_y(PI * 0.5)
		bounds = _bounds(model, Transform3D.IDENTITY)
	var factor := TARGET_LENGTH / maxf(bounds.size.z, 0.01)
	model.scale *= factor
	model.position *= factor
	bounds = _bounds(model, Transform3D.IDENTITY)
	var centre := bounds.get_center()
	model.position -= Vector3(centre.x, bounds.position.y, centre.z)


static func _bounds(node: Node, parent: Transform3D) -> AABB:
	var here := parent
	if node is Node3D:
		here = parent * (node as Node3D).transform
	var result := AABB()
	var found := false
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		result = here * (node as MeshInstance3D).mesh.get_aabb()
		found = true
	for child in node.get_children():
		var inner := _bounds(child, here)
		if inner.size != Vector3.ZERO:
			result = result.merge(inner) if found else inner
			found = true
	return result


# Replaces a vehicle's visual children with the shared style. Returns false while
# the model is still downloading so the caller keeps its fallback body.
static func apply(visual_root: Node3D) -> bool:
	if not is_instance_valid(visual_root):
		return false
	var model := create()
	if model == null:
		return false
	for child in visual_root.get_children():
		visual_root.remove_child(child)
		child.queue_free()
	visual_root.add_child(model)
	return true
