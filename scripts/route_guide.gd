extends Node3D

# Glowing chevrons on the ground that lead along the GPS route.

const COUNT := 18
const SPACING := 3.2

var _arrows: MultiMesh
var _phase := 0.0


func _ready() -> void:
	name = "RouteGuide"
	var mesh := PrismMesh.new()
	mesh.size = Vector3(1.0, 0.9, 0.08)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.76, 0.18)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	_arrows = MultiMesh.new()
	_arrows.transform_format = MultiMesh.TRANSFORM_3D
	_arrows.mesh = mesh
	_arrows.instance_count = COUNT
	_arrows.visible_instance_count = 0
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = _arrows
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Instances move every frame, so give the renderer fixed city-wide bounds.
	instance.custom_aabb = AABB(Vector3(-190, -1, -190), Vector3(380, 3, 380))
	add_child(instance)


func visible_arrows() -> int:
	return _arrows.visible_instance_count


func clear() -> void:
	_arrows.visible_instance_count = 0


func show_route(route: PackedVector2Array, delta: float) -> void:
	_phase = fmod(_phase + delta * 3.0, SPACING)
	var used := 0
	var travelled := 0.0
	var next_at := 3.0 + _phase
	for index in range(route.size() - 1):
		var from := route[index]
		var to := route[index + 1]
		var span := from.distance_to(to)
		if span < 0.01:
			continue
		var direction := (to - from) / span
		while next_at <= travelled + span and used < COUNT:
			var point := from + direction * (next_at - travelled)
			# The prism's tip is +Y: lay it flat and aim it along the route.
			var forward := Vector3(direction.x, 0.0, direction.y)
			var basis := Basis(forward.cross(Vector3.UP).normalized(), forward, Vector3.UP)
			_arrows.set_instance_transform(used, Transform3D(basis, Vector3(point.x, 0.16, point.y)))
			used += 1
			next_at += SPACING
		travelled += span
		if used >= COUNT:
			break
	_arrows.visible_instance_count = used
