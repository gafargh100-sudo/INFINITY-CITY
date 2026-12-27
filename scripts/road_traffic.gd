extends RefCounted
class_name RoadTraffic

# Keeps road vehicles apart: they queue behind each other instead of sticking.

const LANE_OFFSET := 1.8


static func register(vehicle: PhysicsBody3D, half_length: float) -> void:
	vehicle.set_meta("half_length", half_length)
	if not vehicle.is_in_group("road_vehicles"):
		# Spacing is handled by braking, so bodies never wedge into one another.
		for other in vehicle.get_tree().get_nodes_in_group("road_vehicles"):
			vehicle.add_collision_exception_with(other)
			(other as PhysicsBody3D).add_collision_exception_with(vehicle)
		vehicle.add_to_group("road_vehicles")


# 1 = clear road, 0 = stop.
static func speed_factor(vehicle: Node3D, direction: Vector3) -> float:
	var factor := 1.0
	var mine := float(vehicle.get_meta("half_length", 2.2))
	var obstacles: Array = vehicle.get_tree().get_nodes_in_group("road_vehicles")
	obstacles.append_array(vehicle.get_tree().get_nodes_in_group("owned_player_vehicle"))
	var player := GameState.player
	if is_instance_valid(player) and player.get_parent() is Node3D and not player.get_parent() is CharacterBody3D:
		obstacles.append(player)
	for other in obstacles:
		if other == vehicle or not (other is Node3D):
			continue
		var offset: Vector3 = (other as Node3D).global_position - vehicle.global_position
		offset.y = 0.0
		var along := offset.dot(direction)
		if along <= 0.0 or along > 14.0 or (offset - direction * along).length() > 2.0:
			continue
		# If each is in front of the other, one of them has to go first.
		if other.is_in_group("road_vehicles"):
			var theirs: Vector3 = (other as Node3D).global_transform.basis.z
			if theirs.dot(-offset.normalized()) > 0.7 and vehicle.get_instance_id() < other.get_instance_id():
				continue
		var gap := along - mine - float(other.get_meta("half_length", 0.4 if other == player else 2.2))
		factor = minf(factor, clampf((gap - 1.2) / 5.0, 0.0, 1.0))
	return factor


# Shifts a street route to the right-hand lane. The two end points stay put.
static func keep_right(points: PackedVector2Array) -> PackedVector2Array:
	var result := points.duplicate()
	for i in range(1, points.size() - 1):
		var incoming := (points[i] - points[i - 1]).normalized()
		var outgoing := (points[i + 1] - points[i]).normalized()
		var right_in := Vector2(-incoming.y, incoming.x)
		var right_out := Vector2(-outgoing.y, outgoing.x)
		var shift := right_in
		if right_in.dot(right_out) > -0.5:
			shift = (right_in + right_out) / (1.0 + right_in.dot(right_out))
		result[i] = points[i] + shift * LANE_OFFSET
	return result
