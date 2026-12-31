class_name Seating
extends RefCounted
## The places a person can really sit or lie down: chairs, benches, sofas and
## beds. A spot is a marker on the furniture's top surface. For a seat its +Z is
## the way the sitter faces; for a bed it is the way the head lies.

const GROUP := "rest_spots"
const REACH := 0.9


## `open` is the side of a bed you can sit on (parent space), zero for either.
static func add(parent: Node3D, top: Vector3, forward: Vector3, width: float, depth: float, bed: bool = false, open: Vector3 = Vector3.ZERO) -> Node3D:
	var spot := Marker3D.new()
	spot.position = top
	spot.rotation.y = atan2(forward.x, forward.z)
	spot.set_meta("half", Vector2(width, depth) * 0.5)
	spot.set_meta("bed", bed)
	spot.set_meta("open", open)
	spot.add_to_group(GROUP)
	parent.add_child(spot)
	return spot


## The closest spot within arm's reach, or null. `beds_only` for lying down.
static func nearest(tree: SceneTree, at: Vector3, beds_only: bool = false) -> Node3D:
	var best: Node3D = null
	var closest := REACH
	for spot: Node3D in tree.get_nodes_in_group(GROUP):
		if absf(at.y - spot.global_position.y) > 1.3 or (beds_only and not spot.get_meta("bed")):
			continue
		if absf(at.x - spot.global_position.x) > 6.0 or absf(at.z - spot.global_position.z) > 6.0:
			continue
		var local := spot.to_local(at)
		var half: Vector2 = spot.get_meta("half")
		var gap := Vector2(maxf(absf(local.x) - half.x, 0.0), maxf(absf(local.z) - half.y, 0.0)).length()
		if gap < closest:
			closest = gap
			best = spot
	return best


static func _side(spot: Node3D, from: Vector3) -> float:
	var open: Vector3 = spot.get_meta("open")
	if open != Vector3.ZERO:
		return 1.0 if (spot.basis.x).dot(open) >= 0.0 else -1.0
	return 1.0 if spot.to_local(from).x >= 0.0 else -1.0


## [where the sitter's hips go, at surface height, and the way they face]
static func sitting(spot: Node3D, from: Vector3) -> Array:
	var half: Vector2 = spot.get_meta("half")
	var local := spot.to_local(from)
	if spot.get_meta("bed"):
		# On the edge of the mattress, feet on the floor.
		var side := _side(spot, from)
		var along := clampf(local.z, -maxf(half.y - 0.4, 0.0), maxf(half.y - 0.4, 0.0))
		return [spot.to_global(Vector3(side * (half.x - 0.22), 0.0, along)), spot.global_basis.x * side]
	var across := clampf(local.x, -maxf(half.x - 0.3, 0.0), maxf(half.x - 0.3, 0.0))
	return [spot.to_global(Vector3(across, 0.0, 0.0)), spot.global_basis.z]


## [where the sleeper's feet go, and the way the head lies]
static func lying(spot: Node3D, from: Vector3) -> Array:
	var half: Vector2 = spot.get_meta("half")
	var across := _side(spot, from) * minf(maxf(half.x - 0.6, 0.0), 0.8)
	return [spot.to_global(Vector3(across, 0.0, -0.9)), spot.global_basis.z]
