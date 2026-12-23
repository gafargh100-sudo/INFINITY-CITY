extends Node

signal hud_updated

var player: Node3D
var wallet: int = 250
var mission_stage: int = 0
var mission_contact: Node3D
var objective_position: Vector3 = Vector3(25.0, 0.0, 25.0)
var notice: String = "Explore Central District. Approach someone and press TALK."

func _process(_delta: float) -> void:
	if mission_stage == 1 and is_instance_valid(player):
		if player.global_position.distance_to(objective_position) < 3.0:
			mission_stage = 2
			notice = "You found the missing parcel. Return to Maya."
			hud_updated.emit()

func set_player(value: Node3D) -> void:
	player = value

func talk_to_npc(npc: Node3D) -> void:
	if not is_instance_valid(npc):
		return
	var npc_id: String = str(npc.get("npc_id"))
	var npc_name: String = str(npc.get("npc_name"))
	if npc_id == "maya":
		if mission_stage == 0:
			mission_contact = npc
			mission_stage = 1
			notice = "Maya: I lost a parcel near the eastern plaza. Can you find it?"
		elif mission_stage == 1:
			notice = "Maya: Please look near the glowing marker in the eastern plaza."
		elif mission_stage == 2:
			mission_stage = 3
			wallet += 150
			notice = "Maya: You found it! Thank you. You received $150."
		else:
			notice = "Maya: Thanks again for helping me. See you around!"
	else:
		notice = "%s: Hey! Nice to meet you. Maybe we'll run into each other again." % npc_name
	hud_updated.emit()

func get_mission_text() -> String:
	match mission_stage:
		0:
			return "MISSION: Find someone to talk to"
		1:
			return "MISSION: Find Maya's parcel — follow the glowing marker"
		2:
			return "MISSION: Return to Maya"
		3:
			return "MISSION COMPLETE: Stranger in Need (+$150)"
		_:
			return "MISSION: Explore the city"

func set_notice(value: String) -> void:
	notice = value
	hud_updated.emit()
