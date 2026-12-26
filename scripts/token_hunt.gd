extends Node3D

# Twenty gold Infinity Tokens hidden around the city.

const MATERIALS = preload("res://scripts/material_library.gd")
const SPOTS := [Vector2(9, 24), Vector2(-42, 9), Vector2(45, -9), Vector2(-9, -52), Vector2(52, 68), Vector2(-52, 68), Vector2(68, -68), Vector2(-68, -9), Vector2(20, -108), Vector2(-75, -148), Vector2(75, -131), Vector2(148, -75), Vector2(131, 9), Vector2(148, 108), Vector2(9, 148), Vector2(-48, 131), Vector2(-148, 75), Vector2(-131, -9), Vector2(-148, -108), Vector2(108, 148)]

var _tokens: Dictionary = {}


func _ready() -> void:
	name = "TokenHunt"
	for index in range(SPOTS.size()):
		if index in GameState.collected_tokens:
			continue
		var token := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 0.28
		ring.outer_radius = 0.48
		token.mesh = ring
		token.material_override = MATERIALS.glow(Color(1.0, 0.76, 0.18), 1.8)
		token.position = Vector3(SPOTS[index].x, 1.1, SPOTS[index].y)
		token.rotation.x = PI * 0.5
		token.visibility_range_end = 80.0
		add_child(token)
		_tokens[index] = token


func _process(delta: float) -> void:
	for index in _tokens.keys():
		var token: MeshInstance3D = _tokens[index]
		token.rotate_y(delta * 2.2)
		if not is_instance_valid(GameState.player) or GameState.is_in_prison:
			continue
		var at := GameState.player.global_position
		if Vector2(at.x, at.z).distance_to(SPOTS[index]) < 1.8:
			GameState.collect_token(index, SPOTS.size())
			token.queue_free()
			_tokens.erase(index)
