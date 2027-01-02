extends RefCounted
class_name HeldProp

# The things people pick up, built from a few simple shapes.

static func make(item: Dictionary) -> Node3D:
	var prop := Node3D.new()
	prop.name = "Held"
	var name := str(item.get("name", ""))
	if name == "Meal Tray":
		_box(prop, Vector3(0.5, 0.03, 0.34), Vector3.ZERO, Color(0.55, 0.57, 0.6))
		_box(prop, Vector3(0.18, 0.06, 0.16), Vector3(-0.12, 0.045, 0), Color(0.93, 0.9, 0.8))
		_box(prop, Vector3(0.14, 0.05, 0.12), Vector3(0.09, 0.04, -0.06), Color(0.55, 0.25, 0.12))
		_box(prop, Vector3(0.07, 0.11, 0.07), Vector3(0.17, 0.07, 0.09), Color(0.25, 0.5, 0.85))
	elif name == "Coffee":
		_box(prop, Vector3(0.1, 0.15, 0.1), Vector3.ZERO, Color(0.95, 0.93, 0.88))
		_box(prop, Vector3(0.11, 0.05, 0.11), Vector3(0, 0.02, 0), Color(0.5, 0.3, 0.16))
	elif item.get("kind") == "parcel":
		var medical: bool = item.get("for") == "hospital"
		_box(prop, Vector3(0.38, 0.24, 0.3), Vector3.ZERO, Color(0.95, 0.95, 0.94) if medical else Color(0.66, 0.5, 0.28))
		var mark := Color(0.82, 0.08, 0.08) if medical else Color(0.86, 0.76, 0.5)
		_box(prop, Vector3(0.2 if medical else 0.39, 0.02, 0.06), Vector3(0, 0.125, 0), mark)
		_box(prop, Vector3(0.06, 0.022, 0.2 if medical else 0.31), Vector3(0, 0.125, 0), mark)
	elif item.get("kind") == "cargo":
		match str(item.get("shape", "crate")):
			"bread":
				_box(prop, Vector3(0.45, 0.14, 0.3), Vector3.ZERO, Color(0.6, 0.42, 0.2))
				for loaf in 3:
					_box(prop, Vector3(0.11, 0.1, 0.24), Vector3(-0.13 + loaf * 0.13, 0.1, 0), Color(0.86, 0.62, 0.3))
			"water":
				_box(prop, Vector3(0.3, 0.34, 0.3), Vector3.ZERO, Color(0.45, 0.47, 0.5))
				_box(prop, Vector3(0.26, 0.02, 0.26), Vector3(0, 0.18, 0), Color(0.25, 0.55, 0.85))
			"log":
				_box(prop, Vector3(1.1, 0.2, 0.2), Vector3.ZERO, Color(0.5, 0.33, 0.17))
			"sack":
				_box(prop, Vector3(0.42, 0.34, 0.3), Vector3.ZERO, Color(0.72, 0.62, 0.42))
			_:
				_box(prop, Vector3(0.46, 0.36, 0.4), Vector3.ZERO, Color(0.66, 0.46, 0.22))
				_box(prop, Vector3(0.48, 0.06, 0.42), Vector3.ZERO, Color(0.45, 0.3, 0.14))
	else:
		_box(prop, Vector3(0.32, 0.03, 0.32), Vector3.ZERO, Color(0.95, 0.95, 0.93))
		_box(prop, Vector3(0.18, 0.08, 0.18), Vector3(0, 0.05, 0), Color(0.82, 0.55, 0.22))
	return prop


static func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> void:
	var mesh := Shapes.box(size)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)
