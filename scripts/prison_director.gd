extends Node3D

# Runs the prison: fills it, moves everyone by the timetable, has officers give
# orders, and only animates people close to the player. Outside, it sleeps.

const NPC_SCRIPT = preload("res://scripts/prison_npc.gd")
const DATA = preload("res://scripts/prison_data.gd")
const PEOPLE = preload("res://scripts/people.gd")

const SHOW_RADIUS := 55.0
const MAX_SHOWN := 36
## Where a released man walks to, out of the gate.
const WAY_OUT := Vector3(0.0, 0.0, -34.0)
const ORDERS := {
	"breakfast": "Wake up! Breakfast in the dining hall. Move.",
	"showers": "Shower block, now. Everybody.",
	"work": "Work detail to the workshop. The rest of you, yard.",
	"lunch": "Lunch is served. Dining hall.",
	"recreation": "Free time. Yard, hall or workshop — behave yourselves.",
	"dinner": "Evening meal. Last food before lock-up.",
	"lockup": "Lock-up! Everyone to their cells. Doors close in forty-five seconds.",
}

var city: Node3D
var complex: PrisonComplex
var prisoners: Array = []
var guards: Array = []
var phase_id := ""
var awake := false
var _refresh := 0.0
var _reminder := 0.0
var _fight_time := 0.0
var _provoke: Dictionary = {}
var _provoke_cooldown := 45.0
var _quarrel: Dictionary = {}
var _quarrel_wait := 30.0
## Released men still walking to the gate, by index.
var _leaving: Dictionary = {}
const PUNISHMENT_MS := 90000


func _ready() -> void:
	name = "PrisonDirector"
	for index in DATA.PRISONERS.size():
		var record: Array = DATA.PRISONERS[index]
		var person := _spawn(DATA.prisoner_id(index), str(record[0]), PEOPLE.model_for(str(record[0]), index))
		person.set("is_inmate", true)
		person.set("story", record[1])
		person.set("aggressive", record[2])
		prisoners.append(person)
	for index in DATA.GUARDS.size():
		var record: Array = DATA.GUARDS[index]
		var officer := _spawn("guard_%02d" % (index + 1), str(record[0]), PEOPLE.model_for(str(record[0]), index * 3))
		officer.set("is_guard", true)
		officer.set("guard_post", record[1])
		officer.set("guard_shift", record[2])
		officer.set("greeting", record[3])
		guards.append(officer)
	PrisonManager.inmate_released.connect(_on_released)
	PrisonManager.intake_assigned.connect(_on_intake)
	PrisonManager.player_cell_changed.connect(_on_player_cell)
	PrisonManager.cell_transfer_changed.connect(_on_transfer)
	for cell in PrisonManager.cells:
		if cell.transfer_left > 0.0:
			_on_transfer(cell.index, true)
	_refresh_people()
	_set_awake(false)


## In the building: serving a sentence, or on the way out of it.
func is_present(index: int) -> bool:
	return PrisonManager.inmates[index].cell >= 0 or _leaving.has(index)


func is_cellmate(index: int) -> bool:
	var cell := PrisonManager.inmates[index].cell
	return cell >= 0 and cell == PrisonManager.player_cell


# Name tags and greetings follow who is inside and who shares your cell.
func _refresh_people() -> void:
	for index in prisoners.size():
		var person: Node = prisoners[index]
		var inmate := PrisonManager.inmates[index]
		person.set("greeting", _greeting(index))
		var tag: Label3D = person.get_meta("tag")
		var extra := "  •  CELLMATE" if is_cellmate(index) else ("  •  LIFE" if inmate.is_lifer else "")
		tag.text = str(person.get("npc_name")) + extra


func _on_transfer(cell: int, open: bool) -> void:
	if is_instance_valid(complex):
		complex.set_transfer(cell, open)


func _on_player_cell(_cell: int) -> void:
	if is_instance_valid(complex):
		complex.mark_player_cell()
	_refresh_people()
	if GameState.is_in_prison and not PrisonManager.activity_log.is_empty():
		GameState.set_notice(PrisonManager.activity_log[0])


func _on_released(inmate: InmateData, cell: int) -> void:
	var person: Node = prisoners[inmate.index]
	_drop_quarrel(person)
	if awake:
		_leaving[inmate.index] = true
		person.set("phase_pose", "cell")
		person.set("punished_until", 0)
		var out: Array[Vector3] = [PrisonComplex.HUB, PrisonComplex.ORIGIN + WAY_OUT]
		person.call("go", out)
	else:
		_stand_down(person)
	_refresh_people()
	if cell == PrisonManager.player_cell and GameState.is_in_prison:
		GameState.set_notice(PrisonManager.activity_log[0])


func _on_intake(inmate: InmateData, cell: int) -> void:
	var person: Node = prisoners[inmate.index]
	_leaving.erase(inmate.index)
	person.set("punished_until", 0)
	person.set("holds_grudge", false)
	person.set("fight_timer", 0.0)
	person.set("health", person.get("max_health"))
	_refresh_people()
	if awake:
		# He is walked in from the block door.
		var door: Array[Vector3] = [PrisonComplex.HUB]
		person.call("place", door)
		var route := route_for(inmate.index, phase_id)
		person.set("phase_pose", route[1])
		person.call("go", route[0])
		person.process_mode = Node.PROCESS_MODE_INHERIT
		person.add_to_group("talkable_npcs")
	if cell == PrisonManager.player_cell and GameState.is_in_prison:
		GameState.set_notice(PrisonManager.activity_log[0])


func _stand_down(person: Node) -> void:
	person.visible = false
	person.process_mode = Node.PROCESS_MODE_DISABLED
	person.remove_from_group("talkable_npcs")


func _drop_quarrel(person: Node) -> void:
	if _quarrel.is_empty() or (_quarrel.starter != person and _quarrel.other != person):
		return
	for other in [_quarrel.starter, _quarrel.other]:
		other.set("rival", null)
		other.set("swinging", false)
	_quarrel.clear()


func _greeting(index: int) -> String:
	if is_cellmate(index):
		if DATA.is_lifer(index):
			return "So they put you in with me. I am here for good, so we do things my way."
		if PrisonManager.inmates[index].category == "short":
			return "New cellmate? Do not get used to me. I am nearly out."
		return "So you are the new cellmate. Keep the place tidy and we will get along fine."
	if DATA.is_aggressive(index):
		return ["What are you looking at?", "You are standing in my light.", "New face. I don't like new faces."][index % 3]
	return ["First time in here? Keep your head down.", "Another day. How are you holding up?", "You need something, or just stretching your legs?", "Sit if you like. Nobody owns this spot."][index % 4]


func _spawn(id: String, person_name: String, model: String) -> CharacterBody3D:
	var npc := CharacterBody3D.new()
	npc.set_script(NPC_SCRIPT)
	npc.set("npc_id", id)
	npc.set("npc_name", person_name)
	npc.set("character_asset_id", model)
	npc.set("max_visible_distance", SHOW_RADIUS)
	npc.position = PrisonComplex.HUB
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.75
	collision.shape = capsule
	collision.position.y = 0.88
	npc.add_child(collision)
	var tag := Label3D.new()
	tag.text = person_name
	tag.position.y = 2.1
	tag.font_size = 24
	tag.modulate = Color(1.0, 0.62, 0.55) if id.begins_with("inmate") and DATA.is_aggressive(int(id.trim_prefix("inmate_")) - 1) else Color.WHITE
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.visibility_range_end = 14.0
	npc.add_child(tag)
	npc.set_meta("tag", tag)
	add_child(npc)
	return npc


## Where a prisoner should be in a given part of the day.
static func route_for(index: int, phase: String) -> Array:
	var inmate := PrisonManager.inmates[index]
	if inmate.cell < 0:
		var nowhere: Array[Vector3] = [PrisonComplex.HUB]
		return [nowhere, "cell"]
	var cell := inmate.cell
	var bed := inmate.bed
	match phase:
		"breakfast", "lunch", "dinner":
			return [PrisonComplex.path_to_seat(index), "eat"]
		"showers":
			return [PrisonComplex.path_to_shower(index), "shower"]
		"work":
			if index % 3 == 0 and not DATA.is_aggressive(index):
				return [PrisonComplex.path_to_workshop((index / 3) % 20), "work"]
			return [PrisonComplex.path_to_yard(index), "yard"]
		"recreation":
			if index % 7 == 4:
				return [PrisonComplex.path_to_cell(cell, bed), "cell"]
			return [PrisonComplex.path_to_yard(index), "yard"]
	return [PrisonComplex.path_to_cell(cell, bed), "cell"]


func on_duty(officer: Node) -> bool:
	var day := GameState.game_hour >= 6 and GameState.game_hour < 18
	return (str(officer.get("guard_shift")) == "day") == day


func _apply_phase(snap: bool) -> void:
	for index in prisoners.size():
		if PrisonManager.inmates[index].cell < 0:
			continue
		var person: Node = prisoners[index]
		var route := route_for(index, "lockup" if person.call("is_punished") else phase_id)
		person.set("phase_pose", route[1])
		person.set("activity_timer", 0.0)
		person.call("place" if snap else "go", route[0])


func _post_guards() -> void:
	for officer in guards:
		var points: Array[Vector3] = []
		for point in PrisonComplex.POSTS[officer.get("guard_post")]:
			points.append(PrisonComplex.ORIGIN + point)
		officer.call("set_patrol", points)


func _set_awake(value: bool) -> void:
	awake = value
	if not value:
		_quarrel.clear()
	_leaving.clear()
	for person in prisoners + guards:
		person.visible = false
		person.process_mode = Node.PROCESS_MODE_DISABLED
		person.set("rival", null)
		person.set("swinging", false)
		person.set("respond_to", Vector3.INF)
		person.set("punished_until", 0)
		person.set("aggressor_until", 0)
		# Sleeping people are not part of the city's crowd.
		if value and (bool(person.get("is_guard")) or is_present(prisoners.find(person))):
			person.add_to_group("talkable_npcs")
		else:
			person.remove_from_group("talkable_npcs")


func _process(delta: float) -> void:
	if not is_instance_valid(city) or not is_instance_valid(GameState.player):
		return
	var needed := GameState.is_in_prison or PrisonComplex.inside_compound(GameState.player.global_position)
	var phase := PrisonComplex.phase_for_hour(GameState.game_hour)
	if needed != awake:
		_set_awake(needed)
		if needed:
			phase_id = str(phase.id)
			complex.apply_phase(phase, true)
			_apply_phase(true)
			_post_guards()
			_refresh = 0.0
	if not awake:
		phase_id = ""
		return
	if str(phase.id) != phase_id:
		phase_id = str(phase.id)
		complex.apply_phase(phase)
		_apply_phase(false)
		_reminder = 25.0
		order(ORDERS[phase_id])
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = 0.5
		_update_shown()
	_remind(delta)
	_update_trouble(delta)


func _update_shown() -> void:
	var origin := GameState.player.global_position
	var near: Array = []
	var seen_cells: Dictionary = {}
	for index in prisoners.size():
		var person: Node = prisoners[index]
		if _leaving.has(index) and person.call("arrived"):
			_leaving.erase(index)
		if not is_present(index):
			_stand_down(person)
	for person in prisoners + guards:
		var index := prisoners.find(person)
		if index >= 0 and not is_present(index):
			continue
		var on: bool = not bool(person.get("is_guard")) or on_duty(person)
		var distance := origin.distance_to(person.global_position)
		# People walking somewhere keep walking even when unseen.
		person.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
		if on and distance <= SHOW_RADIUS:
			# One man from every cell is drawn before anybody's second, so the
			# far side of the block never looks empty.
			var rank := distance
			if index >= 0:
				var cell := PrisonManager.inmates[index].cell
				if seen_cells.has(cell):
					rank += SHOW_RADIUS
				seen_cells[cell] = true
			near.append([rank, person])
		else:
			person.visible = false
		if on:
			person.add_to_group("talkable_npcs")
		else:
			person.remove_from_group("talkable_npcs")
	near.sort_custom(func(a, b): return a[0] < b[0])
	for index in near.size():
		near[index][1].visible = index < MAX_SHOWN


func nearest_guard(at: Vector3) -> Node3D:
	var best: Node3D
	for officer in guards:
		if on_duty(officer) and (best == null or at.distance_to(officer.global_position) < at.distance_to(best.global_position)):
			best = officer
	return best


func order(words: String) -> void:
	if not GameState.is_in_prison:
		return
	var officer := nearest_guard(GameState.player.global_position)
	GameState.set_notice("%s: %s" % [str(officer.get("npc_name")).to_upper() if officer != null else "OFFICER", words])


func _remind(delta: float) -> void:
	if _reminder <= 0.0 or not GameState.is_in_prison:
		return
	_reminder -= delta
	if _reminder > 0.0:
		return
	var at := GameState.player.global_position - PrisonComplex.ORIGIN
	match phase_id:
		"breakfast", "lunch", "dinner":
			if not (at.x < -20.0 and at.z > 6.0 and at.z < 30.0):
				order("You there! It is meal time. Dining hall, or you go hungry.")
		"showers":
			if not (at.x > 20.0 and at.z > 6.0 and at.z < 18.0):
				order("I said showers. Get moving.")
		"lockup":
			if not PrisonComplex.in_cell(GameState.player.global_position, PrisonManager.player_cell):
				order("Still out? %s. Now." % PrisonManager.cell_name(PrisonManager.player_cell).capitalize())


# Hard men pick quarrels if you linger, prisoners fall out with each other, and
# officers break it up. Only the man who started it is punished.
func _update_trouble(delta: float) -> void:
	_provoke_cooldown = maxf(0.0, _provoke_cooldown - delta)
	_update_punishments()
	_update_quarrel(delta)
	if not GameState.is_in_prison:
		return
	var player := GameState.player
	var fighting: Node = null
	for person in prisoners:
		if float(person.get("fight_timer")) > 0.0:
			fighting = person
	if fighting != null:
		_fight_time += delta
		if _fight_time > 7.0:
			_fight_time = 0.0
			fighting.set("fight_timer", 0.0)
			if fighting.call("is_aggressor"):
				punish(fighting)
				order("%s, you started that. To your cell. You, walk away." % fighting.get("npc_name"))
			else:
				order("Break it up! I saw who started it.")
		return
	_fight_time = 0.0
	if _provoke_cooldown > 0.0 or phase_id == "lockup" or GameState.dialogue_active:
		return
	for person in prisoners:
		var id := str(person.get("npc_id"))
		var hard: bool = bool(person.get("aggressive")) or bool(person.get("holds_grudge"))
		var close: bool = hard and not person.call("is_punished") and person.visible and player.global_position.distance_to(person.global_position) < 2.2
		var waited := float(_provoke.get(id, 0.0))
		waited = waited + delta if close else 0.0
		_provoke[id] = waited
		if waited > 3.0 and waited - delta <= 3.0:
			GameState.set_notice("%s: Step back. I am not going to say it twice." % person.get("npc_name"))
		elif waited > 7.0:
			_provoke[id] = 0.0
			_provoke_cooldown = 90.0
			person.call("attack_player")
			GameState.set_notice("%s swings at you! Defend yourself or walk away; he started it." % person.get("npc_name"))


func punish(person: Node) -> void:
	person.set("punished_until", Time.get_ticks_msec() + PUNISHMENT_MS)
	person.set("aggressor_until", 0)
	person.set("fight_timer", 0.0)
	var index := prisoners.find(person)
	if index >= 0:
		person.set("phase_pose", "cell")
		person.call("go", route_for(index, "lockup")[0])


func _update_punishments() -> void:
	for index in prisoners.size():
		var person: Node = prisoners[index]
		if PrisonManager.inmates[index].cell < 0:
			continue
		var until := int(person.get("punished_until"))
		if until > 0 and Time.get_ticks_msec() >= until:
			person.set("punished_until", 0)
			var route := route_for(index, phase_id)
			person.set("phase_pose", route[1])
			person.call("go", route[0])


func _free_to_quarrel(person: Node) -> bool:
	var index := prisoners.find(person)
	return is_present(index) and not _leaving.has(index) and not is_cellmate(index) and person.call("arrived") and not person.call("is_punished") and float(person.get("fight_timer")) <= 0.0 \
			and str(person.get("npc_id")) != GameState.dialogue_npc_id


## Starts words between two men standing near each other. The first is the starter.
func start_quarrel(starter: Node3D, other: Node3D) -> void:
	_quarrel = {"starter": starter, "other": other, "time": 0.0, "blows": false}
	starter.set("rival", other)
	other.set("rival", starter)
	if _player_near(starter, 14.0):
		GameState.set_notice("%s and %s are arguing." % [starter.get("npc_name"), other.get("npc_name")])


func _player_near(person: Node3D, radius: float) -> bool:
	return GameState.player.global_position.distance_to(person.global_position) < radius


func _update_quarrel(delta: float) -> void:
	if _quarrel.is_empty():
		_quarrel_wait -= delta
		if _quarrel_wait > 0.0 or phase_id == "lockup":
			return
		_quarrel_wait = randf_range(40.0, 80.0)
		var hot := prisoners.filter(func(p): return bool(p.get("aggressive")) and _free_to_quarrel(p))
		hot.shuffle()
		for starter in hot:
			for other in prisoners:
				if other != starter and _free_to_quarrel(other) and starter.global_position.distance_to(other.global_position) < 3.0:
					start_quarrel(starter, other)
					return
		return
	var starter: Node3D = _quarrel.starter
	var other: Node3D = _quarrel.other
	_quarrel.time = float(_quarrel.time) + delta
	var officer := nearest_guard(starter.global_position)
	if float(_quarrel.time) > 5.0 and not _quarrel.blows:
		_quarrel.blows = true
		starter.set("swinging", true)
		other.set("swinging", true)
		if officer != null and absf(officer.global_position.y - starter.global_position.y) < 1.0 and officer.global_position.distance_to(starter.global_position) < 25.0:
			officer.set("respond_to", starter.global_position.lerp(officer.global_position, 0.12))
		if _player_near(starter, 14.0):
			GameState.set_notice("%s throws the first punch at %s!" % [starter.get("npc_name"), other.get("npc_name")])
	if float(_quarrel.time) > 11.0:
		for person in [starter, other]:
			person.set("rival", null)
			person.set("swinging", false)
			person.set("activity_timer", 0.0)
		if officer != null:
			officer.set("respond_to", Vector3.INF)
		if _player_near(starter, 20.0):
			GameState.set_notice("%s: %s, you started it. Cell. %s, carry on." % [str(officer.get("npc_name")).to_upper() if officer != null else "OFFICER", starter.get("npc_name"), other.get("npc_name")])
		punish(starter)
		_quarrel.clear()
