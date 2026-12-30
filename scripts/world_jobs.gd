extends Node3D
class_name WorldJobs

# Paid work in the places beyond the first city. Take a job at its board, pick up
# each load from the stack, carry it to a glowing marker and put it down. The pay
# arrives with the last one. Once a day each.
#
# Only jobs with a "load" are offered. The others stay hidden until what their
# name promises can actually be done.

const REACH := 2.0
const ENERGY_COST := 15
const JOBS := {
	"job_docks": {"prompt": "UNLOAD THE SHIP", "thing": "crates delivered", "load": "Crate", "shape": "crate", "pay": 110,
		"board": [430, 345], "points": [[440, 362], [466, 350], [482, 372], [455, 388], [484, 342]]},
	"job_weather": {"prompt": "READ THE WEATHER STATIONS", "thing": "stations read", "pay": 90,
		"board": [-405, -275], "points": [[-428, -270], [-432, -292], [-412, -308], [-404, -290]]},
	"job_harvest": {"prompt": "HARVEST THE FIELDS", "thing": "bundles gathered", "pay": 85,
		"board": [-390, 30], "points": [[-430, 40], [-448, 48], [-398, 40], [-382, 36], [-290, 48], [-278, 38]]},
	"job_water": {"prompt": "CARRY WATER FROM THE WELL", "thing": "homes served", "load": "Water Bucket", "shape": "water", "pay": 45,
		"board": [-165, 353], "points": [[-140, 365], [-190, 365], [-235, 365], [-280, 365]]},
	"job_bread": {"prompt": "DELIVER BREAD", "thing": "baskets delivered", "load": "Bread Basket", "shape": "bread", "pay": 60,
		"board": [325, -333], "points": [[306, -345], [340, -358], [374, -345], [362, -327]]},
	"job_factory": {"prompt": "WORK A FACTORY SHIFT", "thing": "machines serviced", "pay": 120,
		"board": [372, -60], "points": [[348, -60], [348, -120], [372, -120], [400, -99], [320, -81]]},
	"job_stadium": {"prompt": "RUN TRAINING DRILLS", "thing": "drills done", "pay": 70,
		"board": [128, -252], "points": [[125, -243], [120, -227], [107, -225], [99, -234], [105, -250]]},
	"job_solar": {"prompt": "CLEAN THE SOLAR PANELS", "thing": "panels cleaned", "pay": 95,
		"board": [89, -396], "points": [[94, -404], [104, -417], [117, -415], [122, -403], [111, -390]]},
	"job_camp": {"prompt": "GATHER FIREWOOD", "thing": "bundles gathered", "pay": 65,
		"board": [-199, -380], "points": [[-206, -386], [-218, -398], [-213, -410], [-201, -414], [-190, -401]]},
	"job_lake": {"prompt": "CAST THE FISHING LINES", "thing": "lines checked", "pay": 60,
		"board": [-111, -244], "points": [[-118, -238], [-131, -226], [-143, -231], [-146, -243], [-132, -254]]},
	"job_orchard": {"prompt": "PICK THE FRUIT", "thing": "baskets filled", "pay": 75,
		"board": [324, -196], "points": [[317, -202], [304, -214], [308, -226], [320, -230], [332, -217]]},
	"job_sports": {"prompt": "SET UP THE PITCH", "thing": "cones placed", "pay": 55,
		"board": [383, 60], "points": [[383, 70], [383, 87], [371, 92], [360, 85], [362, 68]]},
	"job_market": {"prompt": "SUPPLY THE STALLS", "thing": "stalls stocked", "load": "Stall Supplies", "shape": "sack", "pay": 80,
		"board": [-166, 236], "points": [[-157, 238], [-140, 240], [-136, 253], [-145, 263], [-161, 259]]},
	"job_scrap": {"prompt": "SALVAGE PARTS", "thing": "parts salvaged", "pay": 90,
		"board": [-214, 61], "points": [[-211, 70], [-205, 86], [-214, 95], [-226, 93], [-231, 77]]},
	"job_wind": {"prompt": "INSPECT THE TURBINES", "thing": "turbines checked", "pay": 100,
		"board": [15, 413], "points": [[5, 411], [-11, 406], [-13, 394], [-4, 385], [12, 391]]},
	"job_ranch": {"prompt": "FEED THE ANIMALS", "thing": "troughs filled", "pay": 80,
		"board": [531, -335], "points": [[540, -339], [556, -345], [565, -337], [563, -324], [547, -319]]},
	"job_ruins": {"prompt": "SURVEY THE RUINS", "thing": "stones recorded", "pay": 85,
		"board": [546, 37], "points": [[552, 44], [564, 57], [559, 69], [547, 72], [536, 58]]},
	"job_quarry": {"prompt": "MARK THE BLASTED STONE", "thing": "stones marked", "pay": 105,
		"board": [-251, 546], "points": [[-259, 551], [-274, 560], [-284, 553], [-284, 540], [-269, 532]]},
	"job_cove": {"prompt": "MEND THE NETS", "thing": "nets mended", "pay": 70,
		"board": [164, 526], "points": [[173, 529], [190, 534], [191, 547], [181, 556], [166, 549]]},
	"job_shrine": {"prompt": "CLEAR THE LOOKOUT TRAIL", "thing": "markers cleared", "pay": 75,
		"board": [-506, -267], "points": [[-509, -258], [-514, -242], [-527, -241], [-536, -251], [-529, -266]]},
	"job_timber": {"prompt": "STACK THE TIMBER", "thing": "logs stacked", "load": "Log", "shape": "log", "pay": 95,
		"board": [-510, 208], "points": [[-514, 216], [-522, 231], [-535, 230], [-542, 219], [-532, 205]]},
	"job_lodge": {"prompt": "CHECK THE TRAIL POSTS", "thing": "posts checked", "pay": 65,
		"board": [27, -540], "points": [[32, -548], [42, -561], [55, -559], [60, -547], [49, -534]]},
}

var city: Node
var active := ""
var remaining: Array[Vector2] = []
var total := 0
var _markers: Array[Node3D] = []
var _placed: Array[Node3D] = []
var _stack: Node3D


func _ready() -> void:
	for id in JOBS:
		if not is_ready(id):
			continue
		var at := board_of(id)
		var post := _beam(at, Color(0.3, 0.75, 1.0), 0.18, 2.6)
		_label(post, "WORK\n%s  •  $%d" % [JOBS[id].prompt, JOBS[id].pay], 2.0, 45.0)


static func is_ready(id: String) -> bool:
	return JOBS[id].has("load")


# Where the loads wait: a few steps from the board.
static func stack_of(id: String) -> Vector2:
	return board_of(id) + Vector2(2.4, 0.0)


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
	var actions: Array = []
	if not active.is_empty():
		var load_name: String = str(JOBS[active].load).to_upper()
		if _carrying():
			for index in remaining.size():
				if here.distance_to(remaining[index]) <= REACH:
					actions.append({"id": "put_down", "label": "PUT DOWN THE " + load_name, "run": put_down})
					break
		elif here.distance_to(stack_of(active)) <= REACH:
			actions.append({"id": "pick_up", "label": "PICK UP " + load_name, "run": pick_up})
	for id in JOBS:
		if not is_ready(id) or here.distance_to(board_of(id)) > 3.0:
			continue
		if active == id:
			actions.append({"id": "quit_job", "label": "STOP WORKING", "run": cancel})
		elif active.is_empty():
			actions.append({"id": id, "label": "WORK: %s ($%d)" % [JOBS[id].prompt, JOBS[id].pay], "run": start.bind(id)})
	return actions


func _carrying() -> bool:
	return not active.is_empty() and str(GameState.held_item.get("name", "")) == str(JOBS[active].load)


func pick_up() -> bool:
	if active.is_empty() or _carrying():
		return false
	var job: Dictionary = JOBS[active]
	return GameState.hold({"name": job.load, "kind": "cargo", "shape": job.shape})


func put_down() -> bool:
	if not _carrying():
		return false
	var here := Vector2(GameState.player.global_position.x, GameState.player.global_position.z)
	for index in remaining.size():
		if here.distance_to(remaining[index]) > REACH:
			continue
		# The load stays where it was put until the job is over.
		var prop := HeldProp.make(GameState.held_item)
		prop.position = Vector3(remaining[index].x, 0.2, remaining[index].y)
		add_child(prop)
		_placed.append(prop)
		GameState.drop_held()
		remaining.remove_at(index)
		_markers[index].queue_free()
		_markers.remove_at(index)
		if remaining.is_empty():
			_pay()
			_clear()
		else:
			GameState.set_notice("%d of %d %s. Fetch the next one." % [total - remaining.size(), total, JOBS[active].thing])
		return true
	return false


func start(id: String) -> bool:
	if not active.is_empty() or not JOBS.has(id) or not is_ready(id):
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
	_stack = Node3D.new()
	var from := stack_of(id)
	_stack.position = Vector3(from.x, 0.0, from.y)
	add_child(_stack)
	for index in 3:
		var prop := HeldProp.make({"name": JOBS[id].load, "kind": "cargo", "shape": JOBS[id].shape})
		prop.position = Vector3(0.0, 0.2 + index * 0.38, 0.0)
		_stack.add_child(prop)
	GameState.set_notice("%s: pick up each load from the stack and put it down at a gold marker. 0 of %d." % [str(JOBS[id].prompt).capitalize(), total])
	return true


func cancel() -> void:
	if _carrying():
		GameState.drop_held()
	_clear()


func _clear() -> void:
	for node in _markers + _placed + ([_stack] if is_instance_valid(_stack) else []):
		node.queue_free()
	_markers.clear()
	_placed.clear()
	remaining.clear()
	_stack = null
	active = ""


func _physics_process(_delta: float) -> void:
	if not active.is_empty() and GameState.is_in_prison:
		cancel()


func _pay() -> void:
	var job: Dictionary = JOBS[active]
	GameState.jobs_done[active] = GameState.world_day
	GameState.wallet += int(job.pay)
	GameState.energy = maxi(0, GameState.energy - ENERGY_COST)
	GameState.hunger = maxi(0, GameState.hunger - 8)
	GameState.experience += 15
	GameState.save_game()
	GameState.set_notice("Job done. You earned $%d." % int(job.pay))
