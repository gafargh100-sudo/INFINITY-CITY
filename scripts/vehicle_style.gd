extends RefCounted
class_name VehicleStyle

# Every road vehicle gets its own body from the car pack, so streets look varied.

const TRAFFIC_STYLES := ["sedan-01", "suv-01", "hatchback-01", "sports-car-01", "pickup-truck-01", "delivery-van-01", "rally-car-01", "race-car-01", "black-suv-cab", "box-truck-01", "crossover-taxi", "city-bus-01"]
const TAXI_STYLES := ["yellow-city-cab", "cream-saloon-taxi", "hybrid-taxi", "electric-taxi", "crossover-taxi", "black-suv-cab"]
const LENGTHS := {"sedan-01": 4.4, "suv-01": 4.5, "hatchback-01": 3.8, "sports-car-01": 4.2, "pickup-truck-01": 4.9, "delivery-van-01": 4.9, "rally-car-01": 4.0, "race-car-01": 4.2, "box-truck-01": 6.0, "city-bus-01": 8.0, "police-car-01": 4.5}
const DEFAULT_LENGTH := 4.4

# Showroom id keyword to body, checked in order.
const OWNED_STYLES := [["super", "race-car-01"], ["hyper", "race-car-01"], ["tourer", "sports-car-01"], ["sport", "sports-car-01"], ["coupe", "sports-car-01"], ["gt", "sports-car-01"], ["convertible", "sports-car-01"], ["rally", "rally-car-01"], ["wagon", "rally-car-01"], ["micro", "hatchback-01"], ["hatch", "hatchback-01"], ["pickup", "pickup-truck-01"], ["truck", "pickup-truck-01"], ["van", "delivery-van-01"], ["suv", "suv-01"], ["crossover", "suv-01"], ["4x4", "suv-01"]]


# How each body drives: top speed (m/s), pull, braking and steering.
const HANDLING := {
	"race-car-01": [29.0, 12.0, 19.0, 1.4],
	"sports-car-01": [27.0, 11.0, 18.0, 1.35],
	"rally-car-01": [25.0, 10.0, 17.0, 1.45],
	"sedan-01": [22.0, 8.0, 16.0, 1.25],
	"suv-01": [21.0, 7.0, 15.0, 1.1],
	"hatchback-01": [20.0, 8.5, 16.0, 1.4],
	"pickup-truck-01": [20.0, 6.5, 13.0, 1.05],
	"delivery-van-01": [18.0, 5.5, 12.0, 0.95],
}


static func handling_of(vehicle_id: String) -> Array:
	return HANDLING.get(owned_style(vehicle_id), HANDLING["sedan-01"])


static func length_of(model_id: String) -> float:
	return float(LENGTHS.get(model_id, DEFAULT_LENGTH))


static func owned_style(vehicle_id: String) -> String:
	for entry in OWNED_STYLES:
		if vehicle_id.contains(entry[0]):
			return entry[1]
	return "sedan-01"


static func create(model_id: String) -> Node3D:
	var model := GameZoneAssets.get_style_model(model_id)
	if model == null:
		return null
	var holder := Node3D.new()
	holder.name = "StyledVehicle"
	holder.add_child(model)
	_fit(model, length_of(model_id))
	return holder


# Normalises authoring scale, heading and origin: nose along Z, wheels on the road.
static func _fit(model: Node3D, target_length: float) -> void:
	var bounds := _bounds(model, Transform3D.IDENTITY)
	if bounds.size.length() < 0.01:
		return
	if bounds.size.x > bounds.size.z:
		model.rotate_y(PI * 0.5)
		bounds = _bounds(model, Transform3D.IDENTITY)
	var factor := target_length / maxf(bounds.size.z, 0.01)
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


# Replaces a vehicle's visual children with the chosen body. Returns false while
# the model is still downloading so the caller keeps its fallback body.
static func apply(visual_root: Node3D, model_id: String) -> bool:
	if not is_instance_valid(visual_root):
		return false
	var model := create(model_id)
	if model == null:
		return false
	for child in visual_root.get_children():
		visual_root.remove_child(child)
		child.queue_free()
	visual_root.add_child(model)
	return true
