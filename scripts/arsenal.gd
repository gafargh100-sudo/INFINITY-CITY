extends RefCounted
class_name Arsenal

# Every weapon's numbers, and how one looks in a hand.
# A gun not listed here behaves like the basic pistol.

const FISTS := {"name": "Fists", "kind": "fists", "power": 25, "reach": 2.65, "cooldown": 0.45, "windup": 0.14}
const MELEE := {
	"baseball_bat": {"name": "Baseball Bat", "kind": "melee", "power": 66, "reach": 2.9, "cooldown": 0.85, "windup": 0.24},
	"police_baton": {"name": "Police Baton", "kind": "melee", "power": 52, "reach": 2.7, "cooldown": 0.55, "windup": 0.17},
}
const KICK := {"name": "Kick", "kind": "fists", "power": 45, "reach": 2.8, "cooldown": 0.9, "windup": 0.28}
# damage, rounds per magazine, seconds to reload, seconds between shots, range
const GUNS := {
	"basic_pistol": [22, 8, 1.5, 0.45, 26.0, "pistol"],
	"compact_pistol": [20, 12, 1.3, 0.3, 24.0, "pistol"],
	"service_pistol": [28, 12, 1.4, 0.38, 30.0, "pistol"],
	"premium_pistol": [34, 15, 1.2, 0.32, 32.0, "pistol"],
	"collector_handgun": [55, 6, 2.0, 0.6, 30.0, "pistol"],
	"elite_custom_weapon": [45, 20, 1.2, 0.22, 36.0, "pistol"],
	"sport_rifle": [30, 20, 2.0, 0.24, 40.0, "rifle"],
	"hunting_rifle": [60, 5, 2.4, 1.0, 55.0, "rifle"],
	"precision_rifle": [75, 5, 2.5, 1.1, 70.0, "rifle"],
	"luxury_sport_rifle": [38, 30, 1.8, 0.16, 45.0, "rifle"],
}
const AMMO_PACK := {"pistol": [24, 40], "rifle": [30, 75]}


static func stats(id: String) -> Dictionary:
	if id.is_empty():
		return FISTS
	if MELEE.has(id):
		return MELEE[id]
	var row: Array = GUNS.get(id, GUNS.basic_pistol)
	return {"name": str(GameState.WEAPON_CATALOG.get(id, {}).get("name", "Pistol")), "kind": "gun", "damage": row[0], "magazine": row[1], "reload": row[2], "cooldown": row[3], "range": row[4], "ammo": row[5]}


static func is_gun(id: String) -> bool:
	return stats(id).kind == "gun"


static func _part(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> void:
	var piece := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	piece.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.5
	material.roughness = 0.4
	piece.material_override = material
	piece.position = at
	parent.add_child(piece)


## A simple model whose grip sits at the origin and whose business end faces +Y,
## which is along the fingers when it hangs from a hand bone.
static func model(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "HeldWeapon"
	var steel := Color(0.12, 0.13, 0.15)
	match id:
		"baseball_bat":
			_part(root, Vector3(0.04, 0.35, 0.04), Vector3(0, 0.12, 0), Color(0.3, 0.18, 0.08))
			_part(root, Vector3(0.075, 0.45, 0.075), Vector3(0, 0.5, 0), Color(0.62, 0.44, 0.22))
		"police_baton":
			_part(root, Vector3(0.04, 0.55, 0.04), Vector3(0, 0.22, 0), steel)
		_:
			var long := str(stats(id).get("ammo", "")) == "rifle"
			var finish := Color(0.75, 0.6, 0.2) if id in ["collector_handgun", "elite_custom_weapon", "luxury_sport_rifle"] else steel
			_part(root, Vector3(0.045, 0.62 if long else 0.2, 0.07), Vector3(0, 0.28 if long else 0.1, 0.02), finish)
			_part(root, Vector3(0.04, 0.05, 0.11), Vector3(0, 0.02, -0.02), Color(0.2, 0.12, 0.07))
			if long:
				_part(root, Vector3(0.05, 0.22, 0.1), Vector3(0, -0.12, 0.0), Color(0.35, 0.22, 0.12))
	return root


## Put a weapon in the right hand of a character (or at their side without a rig).
## Returns the node to free when they put it away.
static func put_in_hand(holder: Node3D, id: String) -> Node3D:
	if id.is_empty():
		return null
	var skeleton := _skeleton(holder)
	if skeleton != null:
		for index in skeleton.get_bone_count():
			var bone := str(skeleton.get_bone_name(index)).to_lower().replace("mixamorig:", "").replace("mixamorig_", "").replace("_", "").replace(".", "")
			if bone in ["handr", "righthand"]:
				var attach := BoneAttachment3D.new()
				attach.bone_name = skeleton.get_bone_name(index)
				skeleton.add_child(attach)
				var held := model(id)
				attach.add_child(held)
				# Cancel whatever scale the rig was exported with.
				var scale := skeleton.global_transform.basis.get_scale().y * skeleton.get_bone_global_rest(index).basis.get_scale().y
				if scale > 0.0001:
					held.scale = Vector3.ONE / scale
				return attach
	var loose := model(id)
	loose.position = Vector3(0.28, 0.95, -0.22)
	loose.rotation.x = -PI / 2.0
	holder.add_child(loose)
	return loose


static func _skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for child in node.get_children():
		var found := _skeleton(child)
		if found != null:
			return found
	return null


static func flash(world: Node, at: Vector3, color: Color, size: float, seconds: float) -> void:
	var spark := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = size
	sphere.height = size * 2.0
	spark.mesh = sphere
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	spark.material_override = material
	world.add_child(spark)
	spark.global_position = at
	world.get_tree().create_timer(seconds).timeout.connect(spark.queue_free)


static func tracer(world: Node, from: Vector3, to: Vector3) -> void:
	if from.distance_to(to) < 0.2:
		return
	var line := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.025, 0.025, from.distance_to(to))
	line.mesh = box
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.82, 0.35)
	line.material_override = material
	world.add_child(line)
	line.global_position = (from + to) * 0.5
	var direction := (to - from).normalized()
	line.look_at(to, Vector3.RIGHT if absf(direction.y) > 0.99 else Vector3.UP)
	world.get_tree().create_timer(0.07).timeout.connect(line.queue_free)


## What a straight shot from one chest to another meets first: {} or a ray hit.
static func sight(from: Node3D, to: Node3D) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from.global_position + Vector3(0, 1.25, 0), to.global_position + Vector3(0, 1.1, 0))
	query.exclude = [(from as CollisionObject3D).get_rid()]
	query.collision_mask = 0xffffffff & ~BuildingBlocks.LAYER
	var hit := from.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit.collider == to:
		return {}
	return hit
