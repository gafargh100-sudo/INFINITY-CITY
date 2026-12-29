extends Node3D
class_name WorldJobs

# Paid work in the places beyond the first city. Take a job at its board, walk to
# each glowing marker, and the pay arrives with the last one. Once a day each.

const REACH := 2.0
const ENERGY_COST := 15
const JOBS := {
	"job_docks": {"prompt": "UNLOAD THE SHIP", "thing": "crates checked", "pay": 110,
		"board": [430, 345], "points": [[440, 362], [466, 350], [482, 372], [455, 388], [484, 342]]},
	"job_weather": {"prompt": "READ THE WEATHER STATIONS", "thing": "stations read", "pay": 90,
		"board": [-405, -275], "points": [[-428, -270], [-432, -292], [-412, -308], [-404, -290]]},
	"job_harvest": {"prompt": "HARVEST THE FIELDS", "thing": "bundles gathered", "pay": 85,
		"board": [-390, 30], "points": [[-430, 40], [-448, 48], [-398, 40], [-382, 36], [-290, 48], [-278, 38]]},
	"job_water": {"prompt": "CARRY WATER FROM THE WELL", "thing": "homes served", "pay": 45,
		"board": [-165, 353], "points": [[-140, 365], [-190, 365], [-235, 365], [-280, 365]]},
	"job_bread": {"prompt": "DELIVER BREAD", "thing": "loaves delivered", "pay": 60,
		"board": [325, -333], "points": [[306, -345], [340, -358], [374, -345], [362, -327]]},
	"job_factory": {"prompt": "WORK A FACTORY SHIFT", "thing": "machines serviced", "pay": 120,
		"board": [372, -60], "points": [[348, -60], [348, -120], [372, -120], [400, -99], [320, -81]]},
}

var city: Node
var active := ""
var remaining: Array[Vector2] = []
var total := 0
var _markers: Array[Node3D] = []


func _ready() -> void:
	for id in JOBS:
		var at := board_of(id)
		var post := _beam(at, Color(0.3, 0.75, 1.0), 0.18, 2.6)
		_label(post, "WORK\n%s  •  $%d" % [JOBS[id].prompt, JOBS[id].pay], 2.0, 45.0)


static func board_of(id: String) -> Vector2:
	var pair: Array = JOBS[id].board
	return Vector2(pair[0], pair[1])


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color * 0.7
	return material


func _beam(at: Vector2, color: Color, radius: float, height: float) -> Node3D:
	var holder := Node3D.new()
	holder.position = Vector3(at.x, 0, at.y)
	add_child(holder)
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _material(color)
	instance.position.y = height * 0.5
	instance.visibility_range_end = 150.0
	holder.add_child(instance)
	return holder


func _label(parent: Node3D, text: String, height: float, range_end: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 34
	label.outline_size = 10
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = height + 1.0
	label.visibility_range_end = range_end
	parent.add_child(label)


## Choices to offer where the player is standing.
func actions_for(player: Node3D) -> Array:
	var here := Vector2(player.global_position.x, player.global_position.z)
	for id in JOBS:
		if here.distance_to(board_of(id)) > 3.0:
			continue
		if active == id:
			return [{"id": "quit_job", "label": "STOP WORKING", "run": cancel}]
		if active.is_empty():
			return [{"id": id, "label": "WORK: %s ($%d)" % [JOBS[id].prompt, JOBS[id].pay], "run": start.bind(id)}]
	return []


func start(id: String) -> bool:
	if not active.is_empty() or not JOBS.has(id):
		return false
	if int(GameState.jobs_done.get(id, -1)) == GameState.world_day:
		GameState.set_notice("That work is finished for today. Come back tomorrow.")
		return false
	if GameState.energy < ENERGY_COST:
		GameState.set_notice("You are too tired to work. Eat or rest first.")
		return false
	active = id
	for pair in JOBS[id].points:
		var at := Vector2(pair[0], pair[1])
		remaining.append(at)
		var marker := _beam(at, Color(1.0, 0.78, 0.2), 0.3, 1.4)
		_label(marker, "HERE", 1.2, 60.0)
		_markers.append(marker)
	total = remaining.size()
	GameState.set_notice("%s: walk to each gold marker. 0 of %d %s." % [str(JOBS[id].prompt).capitalize(), total, JOBS[id].thing])
	return true


func cancel() -> void:
	for marker in _markers:
		marker.queue_free()
	_markers.clear()
	remaining.clear()
	active = ""


func _physics_process(_delta: float) -> void:
	if active.is_empty() or not is_instance_valid(GameState.player):
		return
	if GameState.is_in_prison:
		cancel()
		return
	var player := GameState.player
	# Work is done on foot: driving over a marker does not count.
	if not player.is_physics_processing():
		return
	var here := Vector2(player.global_position.x, player.global_position.z)
	for index in remaining.size():
		if here.distance_to(remaining[index]) > REACH:
			continue
		remaining.remove_at(index)
		_markers[index].queue_free()
		_markers.remove_at(index)
		if remaining.is_empty():
			_pay()
		else:
			GameState.set_notice("%d of %d %s." % [total - remaining.size(), total, JOBS[active].thing])
		return


func _pay() -> void:
	var job: Dictionary = JOBS[active]
	GameState.jobs_done[active] = GameState.world_day
	GameState.wallet += int(job.pay)
	GameState.energy = maxi(0, GameState.energy - ENERGY_COST)
	GameState.hunger = maxi(0, GameState.hunger - 8)
	GameState.experience += 15
	active = ""
	GameState.save_game()
	GameState.set_notice("Job done. You earned $%d." % int(job.pay))
