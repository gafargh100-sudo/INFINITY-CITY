extends StaticBody3D

@export var npc_id: String = "stranger"
@export var npc_name: String = "Stranger"

func _ready() -> void:
	add_to_group("talkable_npcs")
