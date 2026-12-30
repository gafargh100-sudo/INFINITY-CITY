class_name Shapes
extends RefCounted

# Boxes of one size are one mesh. A phone takes a long time to hand each new mesh
# to its graphics chip, and the city asks for thousands of the same few.
# Shared, so never change a box after asking for it.

static var _boxes: Dictionary = {}


static func box(size: Vector3) -> BoxMesh:
	var key := size.snapped(Vector3.ONE * 0.001)
	if not _boxes.has(key):
		var mesh := BoxMesh.new()
		mesh.size = size
		_boxes[key] = mesh
	return _boxes[key]
