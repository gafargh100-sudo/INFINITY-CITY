extends StaticBody3D

@export var npc_id: String = "stranger"
@export var npc_name: String = "Stranger"
@export var wander_radius: float = 2.5
@export var wander_speed: float = 0.8

var home_position: Vector3
var destination: Vector3
var wait_time: float = 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	add_to_group("talkable_npcs")
	home_position = global_position
	destination = home_position
	rng.randomize()
	wait_time = rng.randf_range(0.5, 3.0)

func _physics_process(delta: float) -> void:
	if wait_time > 0.0:
		wait_time -= delta
		return
	var offset := destination - global_position
	offset.y = 0.0
	if offset.length() < 0.18:
		destination = home_position + Vector3(rng.randf_range(-wander_radius, wander_radius), 0.0, rng.randf_range(-wander_radius, wander_radius))
		wait_time = rng.randf_range(1.0, 4.0)
		return
	var direction := offset.normalized()
	global_position += direction * wander_speed * delta
