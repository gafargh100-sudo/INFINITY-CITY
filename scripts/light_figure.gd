class_name LightFigure
extends RefCounted

# A plain person made of three shapes, for the light start: nothing to download
# and almost nothing to hold in memory.

static var _meshes: Array = []
static var _materials: Dictionary = {}


static func make(id: String) -> Node3D:
	if _meshes.is_empty():
		var legs := BoxMesh.new()
		legs.size = Vector3(0.34, 0.85, 0.2)
		var body := CapsuleMesh.new()
		body.radius = 0.26
		body.height = 0.78
		body.radial_segments = 8
		body.rings = 3
		var head := SphereMesh.new()
		head.radius = 0.17
		head.height = 0.36
		head.radial_segments = 8
		head.rings = 4
		_meshes = [legs, body, head]
	var pick := absi(id.hash())
	var shirt := Color.from_hsv(float(pick % 12) / 12.0, 0.6, 0.75)
	var skin: Color = [Color(0.36, 0.22, 0.15), Color(0.55, 0.36, 0.24), Color(0.76, 0.56, 0.42)][pick % 3]
	var root := Node3D.new()
	_add(root, 0, 0.43, Color(0.14, 0.16, 0.22))
	_add(root, 1, 1.18, shirt)
	_add(root, 2, 1.72, skin)
	return root


static func _add(root: Node3D, mesh: int, height: float, color: Color) -> void:
	var key := color.to_html()
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		_materials[key] = material
	var part := MeshInstance3D.new()
	part.mesh = _meshes[mesh]
	part.material_override = _materials[key]
	part.position.y = height
	part.visibility_range_end = 75.0
	root.add_child(part)
