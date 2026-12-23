extends Node

signal hud_updated

const SAVE_PATH := "user://infinity_city_save.cfg"
const EMPLOYERS := {
	"metro": {"name":"Metro Logistics","role":"Courier Associate","salary":120,"bonus":35},
	"bank": {"name":"Infinity City Bank","role":"Customer Assistant","salary":165,"bonus":45},
	"market": {"name":"Riverside Market","role":"Store Assistant","salary":95,"bonus":25},
	"hospital": {"name":"Old Town Hospital","role":"Reception Assistant","salary":140,"bonus":30}
}
const SHOP_ITEMS := {
	"water": {"name":"Bottled Water","price":8},
	"meal": {"name":"Hot Meal","price":22},
	"phone": {"name":"Phone Upgrade","price":180}
}
const WEAPON_CATALOG := {
	"service_sidearm": {"name":"Service Sidearm","price":450},
	"compact_carbine": {"name":"Compact Carbine","price":900},
	"riot_shotgun": {"name":"Riot Shotgun","price":1200}
}
const VEHICLE_CATALOG := {
	"used_compact": {"name":"Used Compact","price":2500},
	"family_sedan": {"name":"Family Sedan","price":6500},
	"city_suv": {"name":"City SUV","price":12000}
}

var player: Node3D
var wallet: int = 250
var bank_balance: int = 0
var health: int = 100
var mission_stage: int = 0
var mission_contact: Node3D
var objective_position: Vector3 = Vector3(37.0, 0.0, 25.0)
var notice: String = "Explore Central District. Meet people and discover opportunities."
var relationships: Dictionary = {"maya": 0, "stranger_1": 0, "stranger_2": 0, "stranger_3": 0}
var relationship_status: Dictionary = {}
var family_members: Array[String] = []
var completed_jobs: int = 0
var player_level: int = 1
var experience: int = 0
var employer_id: String = ""
var job_title: String = ""
var daily_salary: int = 0
var shift_active: bool = false
var job_delivery_stage: int = 0
var job_deadline_remaining: float = 0.0
var missed_shifts: int = 0
var mission_time_remaining: float = 0.0
var mission_penalty: bool = false
var active_job_target: Vector3 = Vector3(30.0, 0.0, 30.0)
var college_enrolled: bool = false
var college_course: String = ""
var college_credits: int = 0
var inventory: Dictionary = {}
var weapon_inventory: Dictionary = {}
var owned_vehicles: Array[String] = []
var hospital_visits: int = 0
var mission_deadlines_missed: int = 0
var mission_flags: Dictionary = {}
var side_mission_stage: int = 0
var side_mission_time_remaining: float = 0.0
var side_mission_target: Vector3 = Vector3(-30.0,0.0,20.0)
var side_mission_contact: Node3D
var side_mission_penalty: bool = false

func _ready() -> void:
	load_game()

func _process(delta: float) -> void:
	if side_mission_stage == 1:
		side_mission_time_remaining -= delta
		if is_instance_valid(player) and player.global_position.distance_to(side_mission_target) < 3.0:
			side_mission_stage = 2
			notice = "You found Daniel's phone. Return it to him."
			hud_updated.emit()
		elif side_mission_time_remaining <= 0.0:
			side_mission_stage = 3
			side_mission_penalty = true
			notice = "Daniel left before you found his phone. Speak to him to try again for a smaller reward."
			save_game()
			hud_updated.emit()
	if mission_stage == 1 and mission_time_remaining > 0.0:
		mission_time_remaining -= delta
		if mission_time_remaining <= 0.0:
			mission_stage = 4
			mission_deadlines_missed += 1
			mission_penalty = true
			relationships["maya"] = maxi(0, int(relationships.get("maya", 0)) - 1)
			notice = "Maya waited too long and left. Talk to her again to rebuild trust; the reward will be lower."
			save_game()
			hud_updated.emit()
	if shift_active and job_delivery_stage == 1 and is_instance_valid(player):
		job_deadline_remaining -= delta
		if player.global_position.distance_to(active_job_target) < 3.0:
			job_delivery_stage = 2
			notice = "Work delivery completed. Return to your employer to collect your salary."
			hud_updated.emit()
		elif job_deadline_remaining <= 0.0:
			shift_active = false
			job_delivery_stage = 0
			missed_shifts += 1
			notice = "You missed your work deadline. Your employer has recorded a missed shift."
			save_game()
			hud_updated.emit()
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
	var affinity := int(relationships[npc_id])
	if npc_id == "maya":
		if mission_stage == 0:
			mission_contact = npc
			mission_stage = 1
			mission_time_remaining = 180.0
			notice = "Maya: I lost a parcel near the eastern plaza. Could you help me?"
		elif mission_stage == 1:
			notice = "Maya: Please look for the parcel near the eastern plaza."
		elif mission_stage == 4:
			mission_stage = 1
			mission_time_remaining = 180.0
			notice = "Maya: I'll give you another chance. Please hurry this time."
		elif mission_stage == 2:
			mission_stage = 3
			var reward := 100 if mission_penalty else 150
			wallet += reward
			experience += 50
			mission_time_remaining = 0.0
			notice = "Maya: You found it! $%d received. Our friendship has grown." % reward
			_check_level_up()
		else:
			notice = "Maya: It's good to see you again. Thanks for helping me."
	else:
		if npc_id == "stranger_1" and mission_stage == 3:
			if side_mission_stage == 0 or side_mission_stage == 3:
				side_mission_contact = npc
				side_mission_stage = 1
				side_mission_time_remaining = 150.0
				notice = "Daniel: I lost my phone near the south footbridge. Can you find it before I have to leave?"
			elif side_mission_stage == 1:
				notice = "Daniel: Please look near the south footbridge. I need my phone back."
			elif side_mission_stage == 2:
				side_mission_stage = 4
				var side_reward := 40 if side_mission_penalty else 80
				wallet += side_reward
				experience += 30
				notice = "Daniel: You found it! Here's $%d. I owe you one." % side_reward
				_check_level_up()
			else:
				notice = "Daniel: Thanks again for finding my phone."
		else:
			notice = "%s: %s" % [npc_name, "It's good to see you again!" if affinity > 1 else "Nice to meet you. Maybe we can become friends."]
	if affinity >= 3 and str(relationship_status.get(npc_id, "")) == "":
		relationship_status[npc_id] = "Friend"
		notice += " %s is now a friend." % npc_name
	save_game()
	hud_updated.emit()

func interact_with_location(location_id: String) -> void:
	match location_id:
		"city_bank":
			if employer_id == "bank":
				_career_service("bank")
			else:
				_bank_service()
		"metro_office":
			_career_service("metro")
		"university":
			_university_service()
		"riverside_market":
			if employer_id == "market":
				_career_service("market")
			else:
				_market_service()
		"old_town_hospital":
			if employer_id == "hospital":
				_career_service("hospital")
			else:
				_hospital_service()
		"old_town_cafe":
			_cafe_service()
		"weapons_store":
			notice = "INFINITY ARMORY: Browse the weapon catalogue on your phone while inside the store."
		"car_dealership":
			notice = "INFINITY MOTORS: Browse the vehicle showroom catalogue on your phone while inside the dealership."
		"maya_home":
			notice = "Maya's home. Visit respectfully; she may be home later."
		"central_plaza", "student_square", "riverside_park":
			notice = "You are visiting %s. Take a break and meet people here." % _location_name(location_id)
		_:
			notice = "There is nothing to do at this location yet."
	hud_updated.emit()

func apply_for_job(id: String) -> void:
	if employer_id == "":
		_career_service(id)
	elif employer_id == id:
		notice = "You already work here. Visit the workplace and press TALK to start your shift."
	else:
		notice = "You already have a job at %s. You cannot accept a second employer yet." % EMPLOYERS[employer_id].name
	hud_updated.emit()

func _bank_service() -> void:
	if wallet >= 50:
		wallet -= 50
		bank_balance += 50
		notice = "Infinity City Bank: $50 deposited. Bank balance: $%d." % bank_balance
	elif bank_balance >= 50:
		bank_balance -= 50
		wallet += 50
		notice = "Infinity City Bank: $50 withdrawn. Bank balance: $%d." % bank_balance
	else:
		notice = "Bank: You need $50 cash to deposit, or $50 in your account to withdraw."
	save_game()

func _career_service(id: String) -> void:
	if employer_id == id:
		if not shift_active:
			shift_active = true
			job_delivery_stage = 1
			job_deadline_remaining = 150.0
			notice = "%s: Shift started. Complete the delivery at the marked work location, then return here." % EMPLOYERS[id].name
		elif job_delivery_stage == 2:
			shift_active = false
			job_delivery_stage = 0
			wallet += daily_salary
			experience += 30
			completed_jobs += 1
			_check_level_up()
			notice = "Shift completed at %s. Salary paid: $%d." % [EMPLOYERS[id].name, daily_salary]
		else:
			notice = "Your shift is active. Complete the delivery objective before returning here."
	elif employer_id != "":
		notice = "You already work for %s. Resign there before applying elsewhere." % EMPLOYERS[employer_id].name
	else:
		employer_id = id
		job_title = str(EMPLOYERS[id].role)
		daily_salary = int(EMPLOYERS[id].salary)
		notice = "Application accepted! %s hired you as %s. Salary: $%d per completed shift. Visit the workplace to start." % [EMPLOYERS[id].name, job_title, daily_salary]
	save_game()

func _university_service() -> void:
	if not college_enrolled:
		if wallet < 100:
			notice = "Admissions: Tuition is $100. Earn more money before enrolling."
		else:
			wallet -= 100
			college_enrolled = true
			college_course = "Business and Technology"
			notice = "You enrolled in Business and Technology. Attend the university again to sit your first exam."
	else:
		college_credits += 1
		experience += 20
		_check_level_up()
		notice = "You completed a %s class. Credits earned: %d." % [college_course, college_credits]
		if college_credits >= 3:
			notice += " Qualification achieved!"
	save_game()

func _market_service() -> void:
	var item_id := "meal"
	var item: Dictionary = SHOP_ITEMS[item_id]
	var price := int(item.price)
	if wallet < price:
		notice = "Riverside Market: %s costs $%d. You cannot afford it yet." % [item.name, price]
	else:
		wallet -= price
		inventory[item_id] = int(inventory.get(item_id, 0)) + 1
		notice = "Purchased %s for $%d. You now have %d." % [item.name, price, inventory[item_id]]
	save_game()

func _hospital_service() -> void:
	if health >= 100:
		if wallet >= 10:
			wallet -= 10
			notice = "Hospital: Routine check-up complete. No treatment needed. $10 paid."
		else:
			notice = "Hospital: A routine check-up costs $10. Come back with enough cash."
	elif wallet < 40:
		notice = "Hospital: Treatment costs $40. You don't have enough cash."
	else:
		wallet -= 40
		health = 100
		hospital_visits += 1
		notice = "Treatment complete. Health restored. You paid $40."
	save_game()

func _cafe_service() -> void:
	if wallet < 15:
		notice = "Café: A coffee costs $15. Come back when you can afford it."
	else:
		wallet -= 15
		inventory["coffee"] = int(inventory.get("coffee", 0)) + 1
		notice = "You bought coffee. Maybe invite a friend next time."
	save_game()


func purchase_weapon(item_id: String) -> void:
	if not _is_near_store(Vector2(-70.0, -15.0)):
		notice = "Visit INFINITY ARMORY in the West Market District to buy equipment."
	elif not WEAPON_CATALOG.has(item_id):
		notice = "That item is not in the current catalogue."
	elif int(weapon_inventory.get(item_id, 0)) > 0:
		notice = "You already own the %s." % WEAPON_CATALOG[item_id].name
	else:
		var item: Dictionary = WEAPON_CATALOG[item_id]
		var price := int(item.price)
		if wallet < price:
			notice = "%s costs $%d. Earn more money before purchasing." % [item.name, price]
		else:
			wallet -= price
			weapon_inventory[item_id] = 1
			notice = "Purchased %s for $%d. It has been added to your equipment." % [item.name, price]
	save_game()
	hud_updated.emit()

func purchase_vehicle(vehicle_id: String) -> void:
	if not _is_near_store(Vector2(70.0, -15.0)):
		notice = "Visit INFINITY MOTORS in the Financial Quarter to buy a vehicle."
	elif not VEHICLE_CATALOG.has(vehicle_id):
		notice = "That vehicle is not in the current catalogue."
	elif owned_vehicles.has(vehicle_id):
		notice = "You already own the %s." % VEHICLE_CATALOG[vehicle_id].name
	else:
		var vehicle: Dictionary = VEHICLE_CATALOG[vehicle_id]
		var price := int(vehicle.price)
		if wallet < price:
			notice = "%s costs $%d. Save more money before purchasing." % [vehicle.name, price]
		else:
			wallet -= price
			owned_vehicles.append(vehicle_id)
			notice = "Purchased %s for $%d. It is now registered in your vehicle collection." % [vehicle.name, price]
	save_game()
	hud_updated.emit()

func _is_near_store(entrance: Vector2) -> bool:
	if not is_instance_valid(player):
		return false
	var player_position := Vector2(player.global_position.x, player.global_position.z)
	return player_position.distance_to(entrance) <= 22.0

func accept_delivery_job() -> bool:
	if completed_jobs > 0:
		notice = "No new delivery jobs are available right now."
		hud_updated.emit()
		return false
	completed_jobs += 1
	wallet += 75
	experience += 25
	notice = "Starter delivery completed. You earned $75."
	_check_level_up()
	save_game()
	hud_updated.emit()
	return true

func request_date(npc_id: String) -> void:
	var affinity := int(relationships.get(npc_id, 0))
	var status := str(relationship_status.get(npc_id, ""))
	var display_name := "Maya" if npc_id == "maya" else npc_id.replace("_", " ").capitalize()
	if status == "Friend" and affinity >= 3:
		relationship_status[npc_id] = "Dating"
		notice = "%s accepted your invitation. You're now dating. Keep building trust through conversations." % display_name
	elif status == "Dating" and affinity >= 6:
		relationship_status[npc_id] = "Partner"
		if not family_members.has(display_name):
			family_members.append(display_name)
		notice = "You and %s agreed to build a life together. They are now part of your household." % display_name
	else:
		notice = "Build a friendship first. Meet and talk to this person more before asking them out."
	save_game()
	hud_updated.emit()

func _location_name(location_id: String) -> String:
	var names := {"central_plaza":"Central Plaza","student_square":"Student Square","riverside_park":"Riverside Park"}
	return str(names.get(location_id, location_id))

func _check_level_up() -> void:
	while experience >= player_level * 100:
		experience -= player_level * 100
		player_level += 1
		notice += " Level up! You are now level %d." % player_level

func get_mission_text() -> String:
	if shift_active and job_delivery_stage == 1:
		return "WORK: Complete delivery — %ds remaining" % maxi(0, roundi(job_deadline_remaining))
	if shift_active and job_delivery_stage == 2:
		return "WORK: Return to your employer to collect $%d" % daily_salary
	if side_mission_stage == 1:
		return "SIDE MISSION: Find Daniel's phone — %ds remaining" % maxi(0, roundi(side_mission_time_remaining))
	if side_mission_stage == 2:
		return "SIDE MISSION: Return Daniel's phone"
	if side_mission_stage == 3:
		return "SIDE MISSION FAILED: Daniel left. Speak to him to retry for a smaller reward."
	if side_mission_stage == 4:
		return "SIDE MISSION COMPLETE: Daniel's phone returned"
	match mission_stage:
		0: return "MISSION: Meet Maya and hear her request"
		1: return "MISSION: Find Maya's parcel — %ds remaining" % maxi(0, roundi(mission_time_remaining))
		2: return "MISSION: Return the parcel to Maya"
		3: return "MISSION COMPLETE: Stranger in Need"
		4: return "MISSION FAILED: Maya lost trust. Speak to her to retry for a smaller reward."
		_: return "MISSION: Explore the city and build your life"

func set_notice(value: String) -> void:
	notice = value
	hud_updated.emit()

func save_game() -> void:
	var config := ConfigFile.new()
	config.set_value("player", "wallet", wallet)
	config.set_value("player", "bank_balance", bank_balance)
	config.set_value("player", "health", health)
	config.set_value("player", "mission_stage", mission_stage)
	config.set_value("player", "player_level", player_level)
	config.set_value("player", "experience", experience)
	config.set_value("player", "completed_jobs", completed_jobs)
	config.set_value("career", "employer_id", employer_id)
	config.set_value("career", "job_title", job_title)
	config.set_value("career", "daily_salary", daily_salary)
	config.set_value("career", "shift_active", shift_active)
	config.set_value("career", "job_delivery_stage", job_delivery_stage)
	config.set_value("career", "job_deadline_remaining", job_deadline_remaining)
	config.set_value("career", "missed_shifts", missed_shifts)
	config.set_value("career", "active_job_target", active_job_target)
	config.set_value("education", "college_enrolled", college_enrolled)
	config.set_value("education", "college_course", college_course)
	config.set_value("education", "college_credits", college_credits)
	config.set_value("social", "relationships", relationships)
	config.set_value("social", "relationship_status", relationship_status)
	config.set_value("social", "family_members", family_members)
	config.set_value("inventory", "items", inventory)
	config.set_value("inventory", "weapons", weapon_inventory)
	config.set_value("vehicles", "owned", owned_vehicles)
	config.set_value("progress", "hospital_visits", hospital_visits)
	config.set_value("progress", "mission_deadlines_missed", mission_deadlines_missed)
	config.set_value("progress", "mission_time_remaining", mission_time_remaining)
	config.set_value("progress", "mission_penalty", mission_penalty)
	config.set_value("progress", "side_mission_stage", side_mission_stage)
	config.set_value("progress", "side_mission_time_remaining", side_mission_time_remaining)
	config.set_value("progress", "side_mission_penalty", side_mission_penalty)
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_warning("Could not save game. Error code: %d" % error)

func load_game() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	wallet = int(config.get_value("player", "wallet", wallet))
	bank_balance = int(config.get_value("player", "bank_balance", bank_balance))
	health = int(config.get_value("player", "health", health))
	mission_stage = int(config.get_value("player", "mission_stage", mission_stage))
	player_level = int(config.get_value("player", "player_level", player_level))
	experience = int(config.get_value("player", "experience", experience))
	completed_jobs = int(config.get_value("player", "completed_jobs", completed_jobs))
	employer_id = str(config.get_value("career", "employer_id", employer_id))
	job_title = str(config.get_value("career", "job_title", job_title))
	daily_salary = int(config.get_value("career", "daily_salary", daily_salary))
	shift_active = bool(config.get_value("career", "shift_active", shift_active))
	job_delivery_stage = int(config.get_value("career", "job_delivery_stage", job_delivery_stage))
	job_deadline_remaining = float(config.get_value("career", "job_deadline_remaining", job_deadline_remaining))
	missed_shifts = int(config.get_value("career", "missed_shifts", missed_shifts))
	active_job_target = config.get_value("career", "active_job_target", active_job_target)
	college_enrolled = bool(config.get_value("education", "college_enrolled", college_enrolled))
	college_course = str(config.get_value("education", "college_course", college_course))
	college_credits = int(config.get_value("education", "college_credits", college_credits))
	relationships = config.get_value("social", "relationships", relationships)
	relationship_status = config.get_value("social", "relationship_status", relationship_status)
	family_members = config.get_value("social", "family_members", family_members)
	inventory = config.get_value("inventory", "items", inventory)
	weapon_inventory = config.get_value("inventory", "weapons", weapon_inventory)
	owned_vehicles = config.get_value("vehicles", "owned", owned_vehicles)
	hospital_visits = int(config.get_value("progress", "hospital_visits", hospital_visits))
	mission_deadlines_missed = int(config.get_value("progress", "mission_deadlines_missed", mission_deadlines_missed))
	mission_time_remaining = float(config.get_value("progress", "mission_time_remaining", mission_time_remaining))
	mission_penalty = bool(config.get_value("progress", "mission_penalty", mission_penalty))
	side_mission_stage = int(config.get_value("progress", "side_mission_stage", side_mission_stage))
	side_mission_time_remaining = float(config.get_value("progress", "side_mission_time_remaining", side_mission_time_remaining))
	side_mission_penalty = bool(config.get_value("progress", "side_mission_penalty", side_mission_penalty))
