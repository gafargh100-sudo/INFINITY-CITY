extends Node

signal hud_updated

const SAVE_PATH := "user://infinity_city_save.cfg"
var player: Node3D
var wallet: int = 250
var mission_stage: int = 0
var mission_contact: Node3D
var objective_position: Vector3 = Vector3(37.0, 0.0, 25.0)
var notice: String = "Explore Central District. Meet people and discover opportunities."
var relationships: Dictionary = {"maya": 0, "stranger_1": 0, "stranger_2": 0, "stranger_3": 0}
var completed_jobs: int = 0
var player_level: int = 1
var experience: int = 0

func _ready() -> void:
	load_game()

func _process(_delta: float) -> void:
	if mission_stage == 1 and is_instance_valid(player):
		if player.global_position.distance_to(objective_position) < 3.0:
			mission_stage = 2
			notice = "You found the missing parcel. Return to Maya."
			save_game()
			hud_updated.emit()

func set_player(value: Node3D) -> void:
	player = value

func talk_to_npc(npc: Node3D) -> void:
	if not is_instance_valid(npc):
		return
	var npc_id := str(npc.get("npc_id"))
	var npc_name := str(npc.get("npc_name"))
	relationships[npc_id] = int(relationships.get(npc_id, 0)) + 1
	if npc_id == "maya":
		if mission_stage == 0:
			mission_contact = npc
			mission_stage = 1
			notice = "Maya: I lost a parcel near the eastern plaza. Could you help me?"
		elif mission_stage == 1:
			notice = "Maya: Please look for the parcel near the eastern plaza."
		elif mission_stage == 2:
			mission_stage = 3
			wallet += 150
			experience += 50
			notice = "Maya: You found it! $150 received. We're friends now."
			_check_level_up()
		else:
			notice = "Maya: It's good to see you again. Thanks for helping me."
	else:
		var friendship := int(relationships[npc_id])
		notice = "%s: %s" % [npc_name, "It's good to see you again!" if friendship > 1 else "Nice to meet you. Maybe we can become friends."]
	save_game()
	hud_updated.emit()

func accept_delivery_job() -> bool:
	if completed_jobs > 0:
		notice = "No new delivery jobs are available right now."
		hud_updated.emit()
		return false
	completed_jobs += 1
	wallet += 75
	experience += 25
	notice = "Delivery completed. You earned $75."
	_check_level_up()
	save_game()
	hud_updated.emit()
	return true

func _check_level_up() -> void:
	while experience >= player_level * 100:
		experience -= player_level * 100
		player_level += 1
		notice += " Level up! You are now level %d." % player_level

func get_mission_text() -> String:
	match mission_stage:
		0: return "MISSION: Meet someone in the city"
		1: return "MISSION: Find Maya's parcel — follow the marker"
		2: return "MISSION: Return the parcel to Maya"
		3: return "MISSION COMPLETE: Stranger in Need (+$150)"
		_: return "MISSION: Explore the city"

func set_notice(value: String) -> void:
	notice = value
	hud_updated.emit()

func save_game() -> void:
	var config := ConfigFile.new()
	config.set_value("player", "wallet", wallet)
	config.set_value("player", "mission_stage", mission_stage)
	config.set_value("player", "player_level", player_level)
	config.set_value("player", "experience", experience)
	config.set_value("player", "completed_jobs", completed_jobs)
	config.set_value("social", "relationships", relationships)
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_warning("Could not save game. Error code: %d" % error)

func load_game() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	wallet = int(config.get_value("player", "wallet", wallet))
	mission_stage = int(config.get_value("player", "mission_stage", mission_stage))
	player_level = int(config.get_value("player", "player_level", player_level))
	experience = int(config.get_value("player", "experience", experience))
	completed_jobs = int(config.get_value("player", "completed_jobs", completed_jobs))
	relationships = config.get_value("social", "relationships", relationships)
