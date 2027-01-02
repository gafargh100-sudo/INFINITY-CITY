extends Node

signal hud_updated

const NPC_MIND := preload("res://scripts/npc_mind.gd")
const CONVERSATION := preload("res://scripts/conversation_engine.gd")
const SAVE_PATH := "user://infinity_city_save.cfg"
# Bumped whenever the save gains state that older builds would not understand.
const SAVE_VERSION := 2
const SAVE_BACKUP := SAVE_PATH + ".bak"
# A copy of the last save made by an earlier version, kept untouched.
const SAVE_OLD := SAVE_PATH + ".v1"
const EAT_SECONDS := 5.0
const COOK_SECONDS := 6.0
const GROCERY_COST := 15
const EMPLOYERS := {
	"metro": {"name":"Metro Logistics","role":"Courier Associate","salary":120,"bonus":35},
	"bank": {"name":"Infinity City Bank","role":"Customer Assistant","salary":165,"bonus":45},
	"market": {"name":"Riverside Market","role":"Store Assistant","salary":95,"bonus":25},
	"hospital": {"name":"Old Town Hospital","role":"Reception Assistant","salary":140,"bonus":30}
}

const PROPERTY_CATALOG := {
	"starter_flat": {"name":"Starter Apartment","price":18000,"income":0,"position":Vector3(48,0,48)},
	"riverside_home": {"name":"Riverside Family Home","price":65000,"income":0,"position":Vector3(-48,0,48)},
	"city_loft": {"name":"Central City Loft","price":95000,"income":0,"position":Vector3(48,0,-48)},
	"duplex_investment": {"name":"Riverside Duplex","price":140000,"income":850,"position":Vector3(-48,0,-48)},
	"commercial_shop": {"name":"High Street Retail Unit","price":220000,"income":1450,"position":Vector3(75,0,30)}
}
const CONTRACT_CATALOG := {
	"express_courier": {"name":"Executive Express Delivery","reward":1800,"target":Vector3(72,0,42),"deadline":240},
	"security_escort": {"name":"VIP Event Support","reward":3200,"target":Vector3(-72,0,42),"deadline":300},
	"recovery_job": {"name":"Special Vehicle Recovery","reward":4800,"target":Vector3(72,0,-42),"deadline":360},
	"corporate_data_recovery": {"name":"Corporate Data Recovery","reward":350000,"target":Vector3(-72,0,-42),"deadline":720},
	"port_security_transfer": {"name":"Port Executive Security Transfer","reward":500000,"target":Vector3(72,0,42),"deadline":840},
	"luxury_vehicle_recovery": {"name":"International Luxury Vehicle Recovery","reward":750000,"target":Vector3(-72,0,42),"deadline":900}
}

const SHOP_ITEMS := {
	"water": {"name":"Bottled Water","price":8},
	"meal": {"name":"Hot Meal","price":22},
	"phone": {"name":"Phone Upgrade","price":180}
}
const WEAPON_CATALOG := {
	"baseball_bat": {"name":"Baseball Bat","price":60},
	"police_baton": {"name":"Police Baton","price":140},
	"basic_pistol": {"name":"Basic Pistol","price":350},
	"compact_pistol": {"name":"Compact Pistol","price":650},
	"service_pistol": {"name":"Service Pistol","price":950},
	"sport_rifle": {"name":"Sport Rifle","price":1450},
	"hunting_rifle": {"name":"Hunting Rifle","price":1900},
	"premium_pistol": {"name":"Premium Pistol","price":2800},
	"precision_rifle": {"name":"Precision Rifle","price":3900},
	"luxury_sport_rifle": {"name":"Luxury Sport Rifle","price":5200},
	"collector_handgun": {"name":"Collector Handgun","price":7500},
	"elite_custom_weapon": {"name":"Elite Custom Weapon","price":11000}
}
const VEHICLE_CATALOG := {
	"city_micro": {"name":"City Micro","price":2200},
	"economy_hatch": {"name":"Economy Hatchback","price":3200},
	"used_sedan": {"name":"Used Sedan","price":4500},
	"compact_sedan": {"name":"Compact Sedan","price":5800},
	"family_sedan": {"name":"Family Sedan","price":7200},
	"city_wagon": {"name":"City Wagon","price":8500},
	"urban_crossover": {"name":"Urban Crossover","price":10500},
	"delivery_van": {"name":"Delivery Van","price":12500},
	"executive_sedan": {"name":"Executive Sedan","price":16000},
	"sport_coupe": {"name":"Sport Coupe","price":19500},
	"premium_suv": {"name":"Premium SUV","price":23000},
	"offroad_4x4": {"name":"Off-Road 4x4","price":27000},
	"grand_tourer": {"name":"Grand Tourer","price":32000},
	"luxury_sedan": {"name":"Luxury Sedan","price":39000},
	"performance_coupe": {"name":"Performance Coupe","price":47000},
	"supercar": {"name":"Supercar","price":62000},
	"luxury_suv": {"name":"Luxury SUV","price":78000},
	"hypercar": {"name":"Hypercar","price":105000},
	"electric_luxury": {"name":"Electric Luxury","price":128000},
	"ultra_luxury_gt": {"name":"Ultra-Luxury GT","price":165000}
}

var player: Node3D
var player_inside_home: bool = false
var active_protagonist_id: String = "franklin"
var protagonist_profiles: Dictionary = {}
var brad_profile: Dictionary = {"cash":1200,"bank":18500,"home":"Riverside Apartment","job":"Independent Vehicle Broker","daily_income":950,"daily_expenses":260,"ambition":"Build an executive transport company","relationship":"Single","relationship_trust":65,"health":100,"energy":85,"mood":78,"hunger":90,"location":Vector3(3.0,0.2,13.0)}
var brad_pending_call: Dictionary = {}
var brad_call_cooldown_days: int = 2
var wallet: int = 250
var bank_balance: int = 0
var cash_debt: int = 0
var hunger: int = 100
var days_without_food: int = 0
var starvation_hospital_trip: bool = false
var hospital_bill_pending: int = 0
var hospital_debt_days_remaining: int = 0
var hospital_service_stage: int = 0
var bank_notifications: Array[Dictionary] = []
var contact_account_balances: Dictionary = {"maya":8200,"stranger_1":4300,"stranger_2":12500,"stranger_3":2900}
var bank_transaction_history: Array[Dictionary] = []
var message_threads: Dictionary = {}
var money_request_offer: Dictionary = {}
var money_favour_active: bool = false
var money_favour_target: Vector3 = Vector3.ZERO
var money_favour_amount: int = 0
var money_favour_contact: String = ""
var money_favour_time_remaining: float = 0.0
var health: int = 100
var mission_stage: int = 0
# Story mode (scripts/story_mode.gd): current chapter and the choices made.
const STORY = preload("res://scripts/story_mode.gd")
var chapter: int = 1
var story_flags: Dictionary = {}
var story_chapter: int = 1
var story_stage: int = 0
var mission_contact: Node3D
var objective_position: Vector3 = Vector3(37.0, 0.0, 25.0)
var notice: String = "Explore Central District. Meet people and discover opportunities."
var dialogue_speaker: String = ""
var dialogue_text: String = ""
var dialogue_active: bool = false
var dialogue_player_text: String = ""
var dialogue_npc_id: String = ""
var dialogue_npc_name: String = ""
var dialogue_npc_role: String = ""
var dialogue_npc_life: Dictionary = {}
var dialogue_choices: Array[Dictionary] = []
var relationships: Dictionary = {"maya": 0, "stranger_1": 0, "stranger_2": 0, "stranger_3": 0}
var social_memories: Dictionary = {}
var npc_promises: Dictionary = {}
var social_event_completed_day: int = -1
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
var equipped_weapon_id: String = ""
var ammo_loaded: Dictionary = {}
var ammo_reserve: Dictionary = {"pistol": 24, "rifle": 30}
var owned_vehicles: Array[String] = []
var vehicle_damage_profiles: Dictionary = {}
var owned_properties: Array[String] = []
var active_contract_id: String = ""
var contract_stage: int = 0
var contract_time_remaining: float = 0.0
var contract_target: Vector3 = Vector3.ZERO
var brad_is_companion: bool = false
var brad_meeting_active: bool = false
var brad_meeting_arrived: bool = false
var brad_crew_ready: bool = false
var brad_meeting_target: Vector3 = Vector3.ZERO
var brad_meeting_entrance: Vector3 = Vector3.ZERO
var brad_earnings: int = 0
var contract_is_team_job: bool = false
var wanted_escape_timer: float = 0.0
var safehouse_escape_seconds: float = 0.0
var police_nearby: bool = false
var active_vehicle_id: String = ""
var car_is_locked: bool = true
var car_is_parked: bool = true
## Where the car was left: [vehicle id, position, heading]. Empty until saved.
var car_spot: Array = []
## The city answers this by noting down what only it knows.
signal saving
var car_theft_timer: float = 0.0
var energy: int = 100
var mood: int = 70
var hospital_visits: int = 0
var mission_deadlines_missed: int = 0
var mission_flags: Dictionary = {}
var side_mission_stage: int = 0
var side_mission_time_remaining: float = 0.0
var side_mission_target: Vector3 = Vector3(-30.0,0.0,20.0)
var side_mission_contact: Node3D
var side_mission_penalty: bool = false
var friend_mission_stage: int = 0
var friend_mission_target: Vector3 = Vector3(54.0, 0.0, -28.0)
var patient_transport_stage: int = 0
var patient_transport_pickup: Vector3 = Vector3(52.0, 0.0, 83.0)
var patient_transport_destination: Vector3 = Vector3(-62.0, 0.0, -45.0)
var patient_transport_time_remaining: float = 0.0
var patient_transport_runs_completed: int = 0
var brad_network_job_stage: int = 0
var brad_network_job_time_remaining: float = 0.0
var brad_network_job_target: Vector3 = Vector3(3.0, 0.0, 13.0)
var patient_passenger_npc: Node3D
var patient_passenger_collision_layer: int = 1
var patient_passenger_collision_mask: int = 1
var is_in_prison: bool = false
## Real seconds left to serve.
var prison_seconds_left: float = 0.0
const PRISON_SENTENCE := 1200.0
const PERSONALITY = preload("res://scripts/personality.gd")
## What people remember about you, by their id ("hurt").
var npc_memory: Dictionary = {}
## Trust, warmth and fear toward the player, by person (see Feelings).
var npc_feelings: Dictionary = {}
## Car id to paint colour, and the car whose next respray is included in a repair.
var vehicle_paint: Dictionary = {}
var free_respray := ""
var treated_on: Dictionary = {}
var jobs_done: Dictionary = {}
const PRISON_FIGHT_PENALTY := 300.0
const PRISON_ORDERS := {"breakfast": "go to the dining hall", "showers": "go to the shower block", "work": "workshop or yard", "lunch": "go to the dining hall", "recreation": "yard, hall or workshop", "dinner": "go to the dining hall"}
var _fight_penalty_ready_at: int = 0
var _prison_save_timer: float = 0.0
# Clock scale: one real second advances one in-game minute.
# Therefore one in-game hour takes 60 real seconds and one day takes 24 minutes.
var game_hour: int = 8
var game_minute: int = 0
var game_minute_accumulator: float = 0.0
var world_day: int = 1
var wanted_level: int = 0
var police_response_timer: float = 0.0
var last_crime_reason: String = ""
var hospital_recovery_timer: float = 0.0
var pending_prison_after_hospital: bool = false
var npc_prisoners: Array[Dictionary] = []
var npc_release_queue: Array[Dictionary] = []
var npc_crew: Array[Dictionary] = []
var collected_tokens: Array = []
var _activity_hours: Dictionary = {}

# Courier gigs, place discovery, trip statistics and player settings.
var dialogue_asked: Array = []
var dialogue_kind: String = "resident"
var courier_stage: int = 0
var courier_pickup_id: String = ""
var courier_dropoff_id: String = ""
var courier_time_remaining: float = 0.0
var courier_pay: int = 0
var courier_streak: int = 0
var gigs_completed: int = 0
var taxi_rides: int = 0
var discovered_places: Array = []
var discovery_complete: bool = false
## The light start: nothing downloaded, plain people, no shadows.
var light_mode := false


func set_light_mode(on: bool) -> void:
	light_mode = on
	if not on:
		GameZoneAssets.resume()

var settings := {"look_sensitivity": 1.0, "volume": 1.0, "route_arrows": true, "show_fps": false, "graphics": "high", "control_size": 1.0, "left_handed": false, "dead_zone": 0.16, "stick_spot": Vector2.ZERO, "text_size": 1.0}
var _discovery_timer: float = 0.0

# What is in the player's hands: nothing, food, a drink or a load for a job.
# Food only feeds you once you have eaten it.
var held_item: Dictionary = {}
var eating_time := 0.0
var meal_collected := ""
var cooking_time := 0.0
var at_stove := false  # Set every frame by the city scene.
var _save_is_good := false
## Where to stand after a saved game is loaded.
var resume_position: Variant = null

# The saves the player makes from the phone. The automatic save stays separate.
const SLOT_COUNT := 5
const SLOT_PATH := "user://infinity_city_slot_%d.cfg"

const VENUE_SERVICES := {
	"infinity_mall": {"prompt": "SHOP ($40)", "cost": 40, "mood": 12, "energy": -3, "health": 0, "hunger": 0, "text": "You picked up something new at Infinity Mall."},
	"city_library": {"prompt": "STUDY (FREE)", "cost": 0, "mood": 3, "energy": -8, "health": 0, "hunger": -3, "xp": 20, "text": "A focused study session at City Library."},
	"star_cinema": {"prompt": "WATCH FILM ($25)", "cost": 25, "mood": 20, "energy": 5, "health": 0, "hunger": 0, "text": "You enjoyed a film at Starlight Cinema."},
	"harbor_grill": {"prompt": "EAT ($35)", "cost": 35, "mood": 8, "energy": 10, "health": 5, "hunger": 60, "serves": "Grilled Plate", "text": "Your plate is ready."},
	"bayview_hotel": {"prompt": "REST ($80)", "cost": 80, "mood": 15, "energy": 100, "health": 30, "hunger": -5, "text": "You rested in a Bayview Hotel suite."},
	"iron_gym": {"prompt": "TRAIN ($30)", "cost": 30, "mood": 6, "energy": -20, "health": 15, "hunger": -10, "xp": 10, "text": "A solid session at Iron Temple Gym."},
	"neon_club": {"prompt": "DANCE ($20)", "cost": 20, "mood": 22, "energy": -15, "health": 0, "hunger": -5, "text": "You danced the stress away at Neon Lounge."},
	"pixel_arcade": {"prompt": "PLAY ($10)", "cost": 10, "mood": 14, "energy": -5, "health": 0, "hunger": 0, "text": "A new high score at Pixel Arcade."},
	"fire_station": {"prompt": "VOLUNTEER", "cost": -60, "mood": 8, "energy": -25, "health": 0, "hunger": -10, "xp": 25, "text": "You helped the crew and earned a $60 allowance."},
	"police_hq": {"prompt": "PAY FINE ($300)", "cost": 300, "mood": 0, "energy": 0, "health": 0, "hunger": 0, "clear_wanted": true, "text": "Your fine is paid and the alert is cleared."},
	"aurora_grill": {"prompt": "EAT SEAFOOD ($40)", "cost": 40, "mood": 12, "energy": 8, "health": 5, "hunger": 65, "serves": "Seafood Plate", "text": "Fresh seafood by the harbour."},
	"aurora_hotel": {"prompt": "REST ($120)", "cost": 120, "mood": 20, "energy": 100, "health": 40, "hunger": -5, "text": "A night's rest overlooking the sea."},
	"aurora_market": {"prompt": "SHOP ($30)", "cost": 30, "mood": 10, "energy": -3, "health": 0, "hunger": 0, "text": "You picked up goods off the ships."},
	"aurora_club": {"prompt": "DANCE ($25)", "cost": 25, "mood": 24, "energy": -15, "health": 0, "hunger": -5, "text": "The Lighthouse Club never sleeps."},
	"highridge_library": {"prompt": "STUDY SCIENCE (FREE)", "cost": 0, "mood": 4, "energy": -8, "health": 0, "hunger": -3, "text": "You studied the stars at Highridge."},
	"highridge_gym": {"prompt": "CLIMB ($35)", "cost": 35, "mood": 10, "energy": -22, "health": 18, "hunger": -12, "text": "You reached the top of the wall."},
	"highridge_lodge": {"prompt": "REST ($90)", "cost": 90, "mood": 18, "energy": 100, "health": 35, "hunger": -5, "text": "Warm fire, mountain air, deep sleep."},
	"highridge_diner": {"prompt": "EAT ($28)", "cost": 28, "mood": 8, "energy": 10, "health": 5, "hunger": 60, "serves": "Stone-Oven Meal", "text": "A stone-oven meal."},
	"millbrook_bakery": {"prompt": "EAT BREAD ($12)", "cost": 12, "mood": 8, "energy": 6, "health": 2, "hunger": 35, "serves": "Fresh Bread", "text": "Still warm from the oven."},
	"farm_store": {"prompt": "BUY PRODUCE ($15)", "cost": 15, "mood": 6, "energy": 4, "health": 8, "hunger": 45, "serves": "Farm Produce", "text": "Straight from the fields."},
	"oko_shop": {"prompt": "BUY SNACKS ($8)", "cost": 8, "mood": 5, "energy": 3, "health": 0, "hunger": 25, "serves": "Snacks", "text": "The village shopkeeper had time for a story."},
}

func use_venue(venue_id: String) -> bool:
	if not VENUE_SERVICES.has(venue_id) or is_in_prison:
		return false
	var service: Dictionary = VENUE_SERVICES[venue_id]
	var cost := int(service.cost)
	var clearing := bool(service.get("clear_wanted", false))
	if clearing and wanted_level <= 0:
		set_notice("Police Headquarters: you have no outstanding alert.")
		return false
	var hour_key := "%s|%d|%d" % [venue_id, world_day, game_hour]
	if cost <= 0 and _activity_hours.has(hour_key):
		set_notice("Come back in an hour.")
		return false
	if cost > wallet:
		set_notice("You need $%d in your wallet." % cost)
		return false
	if service.has("serves"):
		if not hold({"name": str(service.serves), "kind": "food", "hunger": int(service.hunger), "mood": int(service.mood), "energy": int(service.energy), "health": int(service.health)}):
			return false
		wallet -= cost
		set_notice("%s is in your hands. Eat it when you are ready." % str(service.serves))
		save_game()
		return true
	_activity_hours[hour_key] = true
	wallet -= cost
	mood = clampi(mood + int(service.mood), 0, 100)
	energy = clampi(energy + int(service.energy), 0, 100)
	health = clampi(health + int(service.health), 0, 100)
	hunger = clampi(hunger + int(service.hunger), 0, 100)
	experience += int(service.get("xp", 0))
	if clearing:
		wanted_level = 0
		police_response_timer = 0.0
	set_notice(str(service.text))
	save_game()
	return true

func prison_activity(activity_id: String) -> bool:
	if not is_in_prison:
		return false
	var phase := PrisonComplex.phase_for_hour(game_hour)
	if activity_id == "canteen" and not str(phase.id) in ["breakfast", "lunch", "dinner"]:
		set_notice("The serving counter opens at 07:00, 12:00 and 18:00.")
		return false
	if activity_id == "canteen":
		return _collect_prison_meal()
	var hour_key := "%s|%d|%d" % [activity_id, world_day, game_hour]
	if _activity_hours.has(hour_key):
		set_notice("You already did that this hour.")
		return false
	_activity_hours[hour_key] = true
	match activity_id:
		"bunk":
			energy = mini(100, energy + 25)
			set_notice("You rested on your bunk. Energy restored.")
		"payphone":
			mood = mini(100, mood + 10)
			set_notice("You called home. It lifted your mood.")
		"weights":
			health = mini(100, health + 5)
			energy = maxi(0, energy - 10)
			set_notice("Weights session complete. Health improved.")
		"shower":
			mood = mini(100, mood + 6)
			set_notice("A quick shower. You feel like yourself again.")
		"workshop":
			energy = maxi(0, energy - 8)
			experience += 10
			set_notice("Workshop shift done. You learned something (+10 XP).")
			_check_level_up()
		"hoops":
			mood = mini(100, mood + 8)
			energy = maxi(0, energy - 6)
			set_notice("You sank a few shots on the court.")
		_:
			return false
	save_game()
	return true

# --- Deliveries ---------------------------------------------------------------
# A delivery is a thing you collect, carry and hand over. Standing on the
# marker does nothing.

const PARCELS := {"courier": "Courier Parcel", "shift": "Work Package", "hospital": "Medical Supplies"}
const WORKPLACES := {"metro": "metro_office", "bank": "city_bank", "market": "riverside_market", "hospital": "old_town_hospital"}
const PARCEL_REACH := 6.0

func parcel_owed(source: String) -> bool:
	match source:
		"courier": return courier_stage > 0
		"shift": return shift_active and job_delivery_stage == 1
		"hospital": return hospital_service_stage == 2 or hospital_service_stage == 3
	return false

func holding_parcel(source: String) -> bool:
	return str(held_item.get("for", "")) == source

## [where it is collected, where it goes], as map points.
func parcel_places(source: String) -> Array:
	match source:
		"courier": return [_place_point(courier_pickup_id), _place_point(courier_dropoff_id)]
		"shift": return [_place_point(str(WORKPLACES.get(employer_id, ""))), Vector2(active_job_target.x, active_job_target.z)]
		"hospital": return [_place_point("riverside_market"), _place_point("old_town_hospital")]
	return [Vector2.INF, Vector2.INF]

func _place_point(id: String) -> Vector2:
	for location in load("res://scripts/map_view.gd").LOCATIONS:
		if str(location.id) == id:
			return location.position
	return Vector2.INF

## The collect and hand-over buttons for somebody standing at `here`.
func parcel_actions(here: Vector2) -> Array:
	var actions: Array = []
	if is_in_prison:
		return actions
	for source: String in PARCELS:
		if not parcel_owed(source):
			continue
		var places := parcel_places(source)
		var label := str(PARCELS[source]).to_upper()
		if not holding_parcel(source):
			if here.distance_to(places[0]) <= PARCEL_REACH:
				actions.append({"id": "collect_" + source, "label": "COLLECT THE " + label, "run": collect_parcel.bind(source)})
		elif here.distance_to(places[1]) <= PARCEL_REACH:
			actions.append({"id": "hand_over_" + source, "label": "HAND OVER THE " + label, "run": hand_over_parcel.bind(source)})
	return actions

func collect_parcel(source: String) -> bool:
	if not parcel_owed(source) or not hold({"name": PARCELS[source], "kind": "parcel", "for": source}):
		return false
	if source == "courier":
		courier_stage = 2
		set_notice("Parcel collected. Carry it to the drop-off and hand it over.")
	elif source == "hospital":
		hospital_service_stage = 3
		set_notice("Medical supplies collected. Carry them to Old Town Hospital and hand them in.")
	else:
		set_notice("You have the package. Take it to the marker and hand it over.")
	save_game()
	return true

func hand_over_parcel(source: String) -> bool:
	if not parcel_owed(source) or not holding_parcel(source):
		return false
	drop_held()
	match source:
		"courier":
			courier_stage = 0
			courier_streak += 1
			gigs_completed += 1
			wallet += courier_pay
			experience += 15
			_check_level_up()
			set_notice("Delivered! $%d paid. Streak: %d" % [courier_pay, courier_streak])
		"shift":
			job_delivery_stage = 2
			set_notice("Package handed over. Return to your employer to collect your salary.")
		"hospital":
			_settle_hospital_supplies()
	save_game()
	hud_updated.emit()
	return true

# A package whose job has ended, or that was taken from you on arrest, is gone.
func _check_parcel() -> void:
	if str(held_item.get("kind", "")) == "parcel" and (is_in_prison or not parcel_owed(str(held_item.get("for", "")))):
		drop_held()

# --- Things in your hands -----------------------------------------------------

func hold(item: Dictionary) -> bool:
	if not held_item.is_empty():
		set_notice("Your hands are full: %s." % str(held_item.name))
		return false
	held_item = item
	hud_updated.emit()
	return true

func drop_held() -> void:
	held_item = {}
	eating_time = 0.0
	hud_updated.emit()

func meal_key() -> String:
	return "%d|%s" % [world_day, PrisonComplex.phase_for_hour(game_hour).id]

func _collect_prison_meal() -> bool:
	if meal_collected == meal_key():
		set_notice("You have already had your tray for this meal.")
		return false
	if not hold({"name": "Meal Tray", "kind": "food", "hunger": 100, "mood": 3, "energy": 5, "health": 0, "meal": meal_key()}):
		return false
	meal_collected = meal_key()
	set_notice("You collected your tray. Carry it to a table and sit down to eat.")
	save_game()
	return true

func can_eat() -> bool:
	return str(held_item.get("kind", "")) in ["food", "drink"] and eating_time <= 0.0

func start_eating() -> bool:
	if not can_eat():
		return false
	eating_time = EAT_SECONDS
	set_notice("Drinking..." if held_item.kind == "drink" else "Eating...")
	return true

# Repairs are paid for and include one free respray; a respray alone is charged.
func station_repair(car: Node) -> bool:
	var cost := GasStation.repair_cost(float(car.get("vehicle_condition")))
	if cost == 0:
		set_notice("%s has no damage to repair." % str(car.get("display_name")))
		return false
	if wallet < cost:
		set_notice("The repair costs $%d. You have $%d cash." % [cost, wallet])
		return false
	wallet -= cost
	car.call("repair_vehicle")
	free_respray = str(car.get("vehicle_id"))
	set_notice("Repaired for $%d. Your respray here is free." % cost)
	save_game()
	hud_updated.emit()
	return true

func respray_price(car: Node) -> int:
	return 0 if free_respray == str(car.get("vehicle_id")) else GasStation.RESPRAY_COST

## The next colour offered: one step on from what the car wears now.
func next_paint(car: Node) -> Array:
	var now := str(vehicle_paint.get(str(car.get("vehicle_id")), ""))
	for index in GasStation.COLOURS.size():
		if str(GasStation.COLOURS[index][0]) == now:
			return GasStation.COLOURS[(index + 1) % GasStation.COLOURS.size()]
	return GasStation.COLOURS[0]

func station_respray(car: Node) -> bool:
	var price := respray_price(car)
	if wallet < price:
		set_notice("A respray costs $%d. You have $%d cash." % [price, wallet])
		return false
	var paint := next_paint(car)
	wallet -= price
	if price == 0:
		free_respray = ""
	vehicle_paint[str(car.get("vehicle_id"))] = paint[0]
	car.call("apply_saved_paint")
	set_notice("Resprayed %s, %s." % [str(paint[0]).to_lower(), "free with your repair" if price == 0 else "$%d" % price])
	save_game()
	hud_updated.emit()
	return true

# A meal you own: in your hands, or packed into your bag.
func food_item(item_id: String) -> Dictionary:
	var home := item_id == "home_cooked_meal"
	return {"name": "Home-Cooked Meal" if home else "Hot Meal", "kind": "food", "hunger": 55, "mood": 0, "energy": 15 if home else 0, "health": 5, "bag": item_id}

func pack_held() -> bool:
	if not held_item.has("bag") or eating_time > 0.0:
		return false
	var item_id := str(held_item.bag)
	inventory[item_id] = int(inventory.get(item_id, 0)) + 1
	set_notice("You put your %s in your bag." % str(held_item.name))
	drop_held()
	save_game()
	return true

# Cooking needs the stove, empty hands, groceries and a few seconds.
func start_cooking() -> bool:
	if cooking_time > 0.0:
		return false
	var problem := ""
	if is_in_prison or not at_stove:
		problem = "Stand at your kitchen counter at home to cook."
	elif not held_item.is_empty():
		problem = "Your hands are full: %s." % str(held_item.name)
	elif wallet < GROCERY_COST:
		problem = "You need $%d for groceries before cooking." % GROCERY_COST
	if problem != "":
		set_notice(problem)
		return false
	cooking_time = COOK_SECONDS
	set_notice("Cooking... stay at the counter.")
	return true

# Call every frame while cooking. Nothing is charged until the food is ready.
func tick_cooking(delta: float, interrupted: bool) -> void:
	if cooking_time <= 0.0:
		return
	if interrupted or not held_item.is_empty() or wallet < GROCERY_COST:
		cooking_time = 0.0
		set_notice("You left the food unfinished. Nothing was used.")
		return
	cooking_time -= delta
	if cooking_time > 0.0:
		return
	cooking_time = 0.0
	wallet -= GROCERY_COST
	held_item = food_item("home_cooked_meal")
	set_notice("Your meal is ready. Eat it, or put it in your bag.")
	save_game()
	hud_updated.emit()

# Call every frame while eating. Walking off puts the food back in your hands.
func tick_eating(delta: float, interrupted: bool) -> void:
	if eating_time <= 0.0:
		return
	if interrupted:
		eating_time = 0.0
		set_notice("You stopped before finishing your %s." % str(held_item.get("name", "food")))
		return
	eating_time -= delta
	if eating_time > 0.0:
		return
	var item := held_item
	held_item = {}
	eating_time = 0.0
	hunger = clampi(hunger + int(item.get("hunger", 0)), 0, 100)
	mood = clampi(mood + int(item.get("mood", 0)), 0, 100)
	energy = clampi(energy + int(item.get("energy", 0)), 0, 100)
	health = clampi(health + int(item.get("health", 0)), 0, 100)
	if int(item.get("hunger", 0)) > 0:
		days_without_food = 0
	set_notice("You finished your %s. Hunger %d%%." % [str(item.name), hunger])
	save_game()
	hud_updated.emit()

func collect_token(index: int, total: int) -> void:
	if index in collected_tokens:
		return
	collected_tokens.append(index)
	var reward := 100
	if collected_tokens.size() >= total:
		reward += 2000
	wallet += reward
	set_notice("INFINITY TOKEN %d/%d found. +$%d" % [collected_tokens.size(), total, reward])
	save_game()

func _update_game_clock(delta: float) -> void:
	game_minute_accumulator += delta
	var changed := false
	while game_minute_accumulator >= 1.0:
		game_minute_accumulator -= 1.0
		game_minute += 1
		changed = true
		if game_minute >= 60:
			game_minute = 0
			game_hour += 1
			if game_hour >= 24:
				game_hour = 0
				advance_world_day()
			elif is_in_prison:
				_update_prison_hour_routine()
	if changed:
		hud_updated.emit()
		if game_minute == 0:
			save_game()

func advance_game_hours(hours: int) -> void:
	for _hour_index in range(maxi(0, hours)):
		game_hour += 1
		if game_hour >= 24:
			game_hour = 0
			advance_world_day()
		else:
			_update_prison_hour_routine()
	hud_updated.emit()
	save_game()

## A night in bed: the clock moves on to 07:00. Sentences and job deadlines run
## in real time, so sleeping skips none of them.
func sleep_until_morning() -> bool:
	if game_hour >= 6 and game_hour < 19:
		set_notice("It is too early to sleep. Beds are for the night, from 19:00.")
		return false
	advance_game_hours(posmod(7 - game_hour, 24))
	game_minute = 0
	energy = 100
	set_notice("You slept well. It is 07:00 on day %d." % world_day)
	save_game()
	return true

func _update_prison_hour_routine() -> void:
	if not is_in_prison:
		return
	# Automatic needs/routine simulation; no phone action can skip sentence time.
	if game_hour == 7:
		hunger = 100
		energy = maxi(energy, 70)
		notice = "PRISON: Breakfast is being served. Follow the morning routine."
	elif game_hour == 12:
		hunger = 100
		notice = "PRISON: Lunch break. Inmates are gathering in the dining hall."
	elif game_hour == 10 or game_hour == 16:
		notice = "PRISON: Recreation is open. Use the yard, weights and court."
	elif game_hour == 20:
		notice = "PRISON: Evening count. Return to your cell block."
	elif game_hour == 22:
		energy = maxi(energy, 85)
		notice = "PRISON: Lights out. The night routine has begun."
	hud_updated.emit()

func _ready() -> void:
	load_game()
	_ensure_protagonist_profiles()
	_apply_active_protagonist_profile()

func _notification(what: int) -> void:
	# Android can kill a backgrounded app, so save as soon as it is left.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()

func _process(delta: float) -> void:
	_update_game_clock(delta)
	_update_sentence(delta)
	_sync_story()
	_update_courier(delta)
	_check_parcel()
	_update_discovery(delta)
	if wanted_level > 0 and not is_in_prison:
		police_response_timer = maxf(0.0, police_response_timer - delta)
		_update_wanted_escape(delta)
	if hospital_recovery_timer > 0.0:
		hospital_recovery_timer -= delta
		if hospital_recovery_timer <= 0.0:
			_finish_hospital_recovery()
	if not active_vehicle_id.is_empty() and car_is_parked and not car_is_locked:
		car_theft_timer += delta
		if car_theft_timer >= 90.0:
			owned_vehicles.erase(active_vehicle_id)
			active_vehicle_id = ""
			car_is_parked = false
			car_theft_timer = 0.0
			notice = "Your car was stolen because it was left unlocked. Report it and replace it at the dealership."
			save_game()
			hud_updated.emit()
	elif car_is_locked:
		car_theft_timer = 0.0
	if money_favour_active:
		money_favour_time_remaining -= delta
		if is_instance_valid(player) and player.global_position.distance_to(money_favour_target) < 3.0:
			_complete_money_favour()
		elif money_favour_time_remaining <= 0.0:
			money_favour_active = false
			money_favour_amount = 0
			money_favour_contact = ""
			notice = "You missed the favour deadline. The contact cancelled the promised transfer."
			save_game()
			hud_updated.emit()
	if friend_mission_stage in [1, 2] and is_instance_valid(player):
		var amina := _find_talkable_npc("stranger_2")
		if is_instance_valid(amina):
			friend_mission_target = amina.global_position
		if friend_mission_stage == 1 and player.global_position.distance_to(friend_mission_target) < 3.5:
			friend_mission_stage = 2
			notice = "DELIVERY: You reached Amina. Speak with her and hand over Daniel's documents."
			save_game()
			hud_updated.emit()
	if patient_transport_stage in [1, 2]:
		var grace := _find_talkable_npc("stranger_6")
		if is_instance_valid(grace):
			patient_transport_pickup = grace.global_position
		if patient_transport_stage == 1 and is_instance_valid(player) and player.global_position.distance_to(patient_transport_pickup) < 3.5:
			patient_transport_stage = 2
			notice = "PICKUP: Grace is here. Speak with her to begin the hospital trip."
			save_game()
			hud_updated.emit()
	if brad_network_job_stage in [1, 2, 3]:
		brad_network_job_time_remaining -= delta
		if brad_network_job_time_remaining <= 0.0:
			brad_network_job_stage = 0
			brad_network_job_time_remaining = 0.0
			brad_profile["relationship_trust"] = maxi(0, int(brad_profile.get("relationship_trust", 65)) - 2)
			npc_promises["brad"] = {"status":"broken","type":"joint_network_job","day":world_day,"detail":"You missed the deadline on the vehicle sourcing job Brad trusted you with."}
			record_social_memory("brad", "missed_joint_job", "I said I would help source and deliver the executive vehicle.", "Brad: The client moved on. I needed you to come through on this one.", {})
			notice = "BRAD'S JOB EXPIRED: The client cancelled. Brad remembers the missed commitment."
			save_game()
			hud_updated.emit()
		elif BuildingBlocks.reached(player, brad_network_job_target):
			if brad_network_job_stage == 1:
				brad_network_job_stage = 2
				brad_network_job_target = Vector3(61.0, 0.0, -15.0)
				notice = "BRAD'S DEAL: Meet the vehicle broker at Infinity Motors and inspect the executive car paperwork."
			elif brad_network_job_stage == 2:
				brad_network_job_stage = 3
				brad_network_job_target = Vector3(-62.0, 0.0, 42.0)
				notice = "PICKUP CONFIRMED: The paperwork is ready. Drive to the client at the Central District office."
			else:
				var occupied_vehicle := player.get_parent()
				if is_instance_valid(occupied_vehicle) and occupied_vehicle.is_in_group("owned_player_vehicle"):
					brad_network_job_stage = 4
					brad_network_job_time_remaining = 0.0
					brad_profile["business_reputation"] = int(brad_profile.get("business_reputation", 12)) + 3
					brad_profile["relationship_trust"] = mini(100, int(brad_profile.get("relationship_trust", 65)) + 2)
					npc_promises["brad"] = {"status":"completed","type":"joint_network_job","day":world_day,"detail":"We sourced the executive vehicle and delivered it to the client together."}
					record_social_memory("brad", "joint_vehicle_deal_completed", "We sourced the executive vehicle and delivered it to the client together.", "Brad: That's how we build this business, Musty. Amina's referrals opened the door, and we delivered.", {})
					wallet += 3500
					brad_profile["bank"] = int(brad_profile.get("bank", 18500)) + 1500
					experience += 60
					_check_level_up()
					notice = "JOINT DEAL COMPLETE: $3,500 paid to you; $1,500 credited to Brad. Your transport partnership has its first client."
					save_game()
					hud_updated.emit()
				else:
					notice = "The client is here. Get into your own vehicle and pull up to complete the handover."
				hud_updated.emit()
	if patient_transport_stage == 3:
		patient_transport_time_remaining -= delta
		if not is_instance_valid(patient_passenger_npc):
			_attach_patient_passenger()
		if _is_patient_transport_arrival_valid():
			_release_patient_passenger(true)
			patient_transport_stage = 4
			npc_promises["stranger_6"] = {"status":"completed","type":"patient_transport","day":world_day,"detail":"You drove Grace safely to Old Town Hospital for her appointment."}
			record_social_memory("stranger_6", "completed_patient_transport", "I will get you to the hospital safely.", "Grace: Thank you for getting me here. I was worried I would miss my appointment.", {})
			notice = "PATIENT TRANSPORT COMPLETE: Grace arrived at Old Town Hospital. Open Work & Opportunities to collect your payment."
			save_game()
			hud_updated.emit()
		elif patient_transport_time_remaining <= 0.0:
			_release_patient_passenger(false)
			patient_transport_stage = 0
			npc_promises["stranger_6"] = {"status":"broken","type":"patient_transport","day":world_day,"detail":"You agreed to take Grace to her hospital appointment but abandoned the trip."}
			relationships["stranger_6"] = maxi(0, int(relationships.get("stranger_6", 0)) - 1)
			notice = "PROMISE BROKEN: Grace missed her appointment. She will remember that you left her waiting."
			record_social_memory("stranger_6", "broken_patient_transport_promise", "I will get you to the hospital safely.", "Grace: You left me waiting and I missed my appointment. I cannot rely on you right now.", {})
			save_game()
			hud_updated.emit()
	if side_mission_stage == 1:
		side_mission_time_remaining -= delta
		if is_instance_valid(player) and player.global_position.distance_to(side_mission_target) < 3.0:
			side_mission_stage = 2
			notice = "You found Daniel's phone. Return it to him."
			hud_updated.emit()
		elif side_mission_time_remaining <= 0.0:
			side_mission_stage = 3
			side_mission_penalty = true
			npc_promises["stranger_1"] = {"status":"broken","type":"mission","day":world_day,"detail":"You promised to find Daniel's missing phone but missed the deadline."}
			relationships["stranger_1"] = maxi(0, int(relationships.get("stranger_1", 0)) - 1)
			notice = "Daniel waited, then had to leave. He remembers the broken promise; rebuilding trust will take more than an apology."
			record_social_memory("stranger_1", "broken_promise", "I said I would find your phone.", "Daniel: I waited for you, but you never came back. I cannot rely on that promise.", {})
			save_game()
			hud_updated.emit()
	if contract_stage == 1 and is_instance_valid(player):
		contract_time_remaining -= delta
		if player.global_position.distance_to(contract_target) < 4.0:
			contract_stage = 2
			notice = "Contract objective complete. Return to PHONE to collect payment."
			hud_updated.emit()
		elif contract_time_remaining <= 0.0:
			contract_stage = 0
			active_contract_id = ""
			notice = "Contract expired. The client withdrew the offer."
			hud_updated.emit()
	if shift_active and job_delivery_stage == 1 and is_instance_valid(player):
		job_deadline_remaining -= delta
		if job_deadline_remaining <= 0.0:
			shift_active = false
			job_delivery_stage = 0
			missed_shifts += 1
			notice = "You missed your work deadline. Your employer has recorded a missed shift."
			save_game()
			hud_updated.emit()

# --- Story mode ---------------------------------------------------------------

## Moves to the next chapter as soon as the current one is finished.
func _sync_story() -> void:
	while chapter <= STORY.LAST_CHAPTER and STORY.chapter_done(self):
		_complete_chapter()

func _complete_chapter() -> void:
	var reward := ""
	experience += 60
	match chapter:
		1:
			if not owned_vehicles.has("used_sedan"):
				owned_vehicles.append("used_sedan")
			if active_vehicle_id.is_empty():
				active_vehicle_id = "used_sedan"
				car_is_locked = true
				car_is_parked = true
			reward = "Brad gave you his old sedan. Call it from PHONE > VEHICLES."
		2:
			wallet += 200
			reward = "Daniel spread the word. $200 thank-you received."
		3:
			wallet += 300
			story_stage = maxi(story_stage, 4)
			reward = "Amina trusts you. $300 bonus received."
		4:
			wallet += 1000
			reward = "Your first real deal is done. $1,000 bonus received."
	notice = "CHAPTER %d COMPLETE. %s" % [chapter, reward]
	chapter += 1
	_check_level_up()
	save_game()
	hud_updated.emit()

## A short story moment with no NPC to talk back to.
func _story_say(speaker: String, line: String) -> void:
	dialogue_speaker = speaker
	dialogue_text = line
	dialogue_player_text = ""
	dialogue_npc_id = ""
	dialogue_npc_name = speaker
	dialogue_choices = [{"id":"story_continue","label":"CONTINUE","player_line":""}]
	dialogue_active = true
	notice = "%s: %s" % [speaker, line]
	save_game()
	hud_updated.emit()

func story_find_clue(step_id: String) -> void:
	if STORY.step(self) != step_id:
		return
	if step_id == "clue_cafe":
		story_flags["clue_cafe"] = true
		_story_say("Café waiter", "Maya? Green scarf, always late. She paid, grabbed her bags and hurried off toward Riverside Market. A brown envelope was sticking out of one of them.")
	elif step_id == "clue_market":
		story_flags["clue_market"] = true
		_story_say("Market trader", "A brown envelope? A boy picked it up, saw a police officer and dropped it fast. Look on the eastern side of the plaza, before somebody else does.")

## The first real choice of the story. It is remembered.
func story_take_parcel(keep_it_sealed: bool) -> void:
	if STORY.step(self) != "lost_parcel":
		return
	mission_stage = 2
	if keep_it_sealed:
		story_flags["honest"] = true
		_story_say("Musty", "The envelope is torn. Rent money, and a letter in an old woman's handwriting. You fold it closed. It is not yours.")
	else:
		story_flags["took_cash"] = true
		wallet += 200
		_story_say("Musty", "The envelope is torn. Rent money, and a letter in an old woman's handwriting. You slide $200 into your pocket. Nobody saw. Probably.")

func _restore_story(config: ConfigFile) -> void:
	if config.has_section_key("story", "chapter"):
		chapter = int(config.get_value("story", "chapter", 1))
		story_flags = config.get_value("story", "flags", {})
		return
	chapter = STORY.chapter_for_old_save(self)
	story_flags = {}
	if chapter == 1 and mission_stage in [1, 2]:
		story_flags = {"clue_cafe": true, "clue_market": true}
	if chapter > 1 or mission_stage > 0 or story_stage > 0:
		story_flags["intro_seen"] = true

func set_player(value: Node3D) -> void:
	player = value
	if is_instance_valid(player):
		if is_in_prison and active_protagonist_id == "franklin":
			PrisonManager.ensure_player_cell()
			player.global_position = PrisonComplex.cell_spawn(PrisonManager.player_cell)
		elif protagonist_profiles.has(active_protagonist_id):
			player.global_position = protagonist_profiles[active_protagonist_id].get("location", player.global_position)
		if player.has_method("refresh_character_model"):
			player.call("refresh_character_model")


func active_protagonist_name() -> String:
	return "Brad" if active_protagonist_id == "brad" else "Musty"

func get_active_character_asset_id() -> String:
	return "business-man" if active_protagonist_id == "brad" else "casual-man"

func _make_profile_from_current_state() -> Dictionary:
	return {"name":"Musty","cash":wallet,"bank":bank_balance,"debt":cash_debt,"health":health,"hunger":hunger,"days_without_food":days_without_food,"energy":energy,"mood":mood,"level":player_level,"experience":experience,"completed_jobs":completed_jobs,"employer_id":employer_id,"job_title":job_title,"daily_salary":daily_salary,"college_enrolled":college_enrolled,"college_course":college_course,"college_credits":college_credits,"owned_properties":owned_properties.duplicate(),"owned_vehicles":owned_vehicles.duplicate(),"active_vehicle_id":active_vehicle_id,"inventory":inventory.duplicate(true),"weapon_inventory":weapon_inventory.duplicate(true),"equipped_weapon_id":equipped_weapon_id,"relationships":relationships.duplicate(true),"relationship_status":relationship_status.duplicate(true),"family_members":family_members.duplicate(),"location":player.global_position if is_instance_valid(player) else Vector3(0.0,0.2,9.0)}

func _ensure_protagonist_profiles() -> void:
	if not protagonist_profiles.has("franklin"):
		protagonist_profiles["franklin"] = _make_profile_from_current_state()
	if not protagonist_profiles.has("brad"):
		protagonist_profiles["brad"] = brad_profile.duplicate(true)
	brad_profile = protagonist_profiles["brad"].duplicate(true)

func _capture_active_protagonist_profile() -> void:
	_ensure_protagonist_profiles()
	var profile: Dictionary = protagonist_profiles[active_protagonist_id]
	for key in ["cash","bank","debt","health","hunger","days_without_food","energy","mood","level","experience","completed_jobs","employer_id","job_title","daily_salary","college_enrolled","college_course","college_credits","active_vehicle_id","equipped_weapon_id"]:
		var source := {"cash":wallet,"bank":bank_balance,"debt":cash_debt,"health":health,"hunger":hunger,"days_without_food":days_without_food,"energy":energy,"mood":mood,"level":player_level,"experience":experience,"completed_jobs":completed_jobs,"employer_id":employer_id,"job_title":job_title,"daily_salary":daily_salary,"college_enrolled":college_enrolled,"college_course":college_course,"college_credits":college_credits,"active_vehicle_id":active_vehicle_id,"equipped_weapon_id":equipped_weapon_id}
		profile[key] = source[key]
	profile["owned_properties"] = owned_properties.duplicate()
	profile["owned_vehicles"] = owned_vehicles.duplicate()
	profile["inventory"] = inventory.duplicate(true)
	profile["weapon_inventory"] = weapon_inventory.duplicate(true)
	profile["relationships"] = relationships.duplicate(true)
	profile["relationship_status"] = relationship_status.duplicate(true)
	profile["family_members"] = family_members.duplicate()
	if is_instance_valid(player):
		profile["location"] = player.global_position
	protagonist_profiles[active_protagonist_id] = profile
	if active_protagonist_id == "brad":
		brad_profile = profile.duplicate(true)

func _apply_active_protagonist_profile() -> void:
	_ensure_protagonist_profiles()
	var profile: Dictionary = protagonist_profiles[active_protagonist_id]
	if active_protagonist_id == "brad":
		brad_profile = profile.duplicate(true)
	wallet = int(profile.get("cash", wallet))
	bank_balance = int(profile.get("bank", bank_balance))
	cash_debt = int(profile.get("debt", 0))
	health = int(profile.get("health", 100))
	hunger = int(profile.get("hunger", 100))
	days_without_food = int(profile.get("days_without_food", 0))
	energy = int(profile.get("energy", 100))
	mood = int(profile.get("mood", 70))
	player_level = int(profile.get("level", 1))
	experience = int(profile.get("experience", 0))
	completed_jobs = int(profile.get("completed_jobs", 0))
	employer_id = str(profile.get("employer_id", ""))
	job_title = str(profile.get("job_title", ""))
	daily_salary = int(profile.get("daily_salary", 0))
	college_enrolled = bool(profile.get("college_enrolled", false))
	college_course = str(profile.get("college_course", ""))
	college_credits = int(profile.get("college_credits", 0))
	owned_properties.clear()
	var saved_properties: Variant = profile.get("owned_properties", [])
	if saved_properties is Array:
		for property_id in saved_properties:
			owned_properties.append(str(property_id))
	owned_vehicles.clear()
	var saved_vehicles: Variant = profile.get("owned_vehicles", [])
	if saved_vehicles is Array:
		for vehicle_id in saved_vehicles:
			owned_vehicles.append(str(vehicle_id))
	active_vehicle_id = str(profile.get("active_vehicle_id", ""))
	inventory = profile.get("inventory", {}).duplicate(true)
	weapon_inventory = profile.get("weapon_inventory", {}).duplicate(true)
	equipped_weapon_id = str(profile.get("equipped_weapon_id", ""))
	relationships = profile.get("relationships", {}).duplicate(true)
	relationship_status = profile.get("relationship_status", {}).duplicate(true)
	family_members.clear()
	var saved_family_members: Variant = profile.get("family_members", [])
	if saved_family_members is Array:
		for family_member in saved_family_members:
			family_members.append(str(family_member))
	if is_instance_valid(player):
		var saved_position: Vector3 = profile.get("location", player.global_position)
		player.global_position = saved_position
		if player is CharacterBody3D:
			var body := player as CharacterBody3D
			body.velocity = Vector3.ZERO
			body.set_physics_process(true)
			body.set_process(true)
			body.visible = true
			# Avoid resuming a protagonist inside a wall or building after a saved session.
			if body.test_move(body.global_transform, Vector3(0.15, 0.0, 0.0)) or body.test_move(body.global_transform, Vector3(-0.15, 0.0, 0.0)):
				body.global_position = Vector3(3.0, 0.2, 13.0) if active_protagonist_id == "brad" else Vector3(0.0, 0.2, 9.0)
				body.velocity = Vector3.ZERO
	var brad_npc := get_tree().get_first_node_in_group("brad")
	if is_instance_valid(brad_npc):
		if active_protagonist_id != "brad":
			var saved_brad_position: Variant = brad_profile.get("location", brad_npc.global_position)
			if saved_brad_position is Vector3:
				brad_npc.global_position = saved_brad_position
		brad_npc.visible = active_protagonist_id != "brad"
		brad_npc.set_physics_process(active_protagonist_id != "brad")
		brad_npc.set_process(active_protagonist_id != "brad")
	if is_instance_valid(player) and player.has_method("refresh_character_model"):
		player.call("refresh_character_model")

func switch_protagonist(character_id: String) -> void:
	if character_id not in ["franklin","brad"] or character_id == active_protagonist_id:
		return
	if is_in_prison or hospital_recovery_timer > 0.0:
		notice = "Character switching is unavailable during imprisonment or hospital recovery."
		hud_updated.emit()
		return
	# Do not switch while the player node is still parented to a vehicle.
	if is_instance_valid(player):
		var occupied_vehicle := player.get_parent()
		if is_instance_valid(occupied_vehicle) and (occupied_vehicle.is_in_group("owned_player_vehicle") or occupied_vehicle.is_in_group("player_transport_vehicle")):
			if occupied_vehicle.is_in_group("player_transport_vehicle"):
				notice = "Finish your taxi ride before switching protagonists."
				hud_updated.emit()
				return
			var vehicle_speed := absf(float(occupied_vehicle.get("current_speed")))
			if vehicle_speed > 0.8:
				notice = "Stop the vehicle completely before switching characters."
				hud_updated.emit()
				return
			if occupied_vehicle.has_method("exit_vehicle"):
				occupied_vehicle.call("exit_vehicle")
			if player.get_parent() == occupied_vehicle:
				notice = "Switching cancelled: leave the vehicle safely before changing protagonists."
				hud_updated.emit()
				return
	_capture_active_protagonist_profile()
	active_protagonist_id = character_id
	_apply_active_protagonist_profile()
	notice = "You are now playing as %s. Your location, finances, health and personal progress have been restored." % active_protagonist_name()
	if is_instance_valid(player):
		player.visible = true
		player.set_physics_process(true)
		player.set_process(true)
	save_game()
	hud_updated.emit()


func accept_brad_call() -> void:
	if brad_pending_call.is_empty():
		return
	var offer: Dictionary = brad_pending_call.duplicate(true)
	if str(offer.get("type", "")) == "network_job":
		if brad_network_job_stage != 0:
			notice = "Finish your current joint job with Brad first."
			hud_updated.emit()
			return
		brad_network_job_stage = 1
		brad_network_job_time_remaining = 600.0
		brad_network_job_target = Vector3(3.0, 0.0, 13.0)
		npc_promises["brad"] = {"status":"active","type":"joint_network_job","day":world_day,"detail":"Meet Brad, inspect an executive vehicle deal and deliver the paperwork to the client."}
		record_social_memory("brad", "accepted_joint_vehicle_deal", "I'll help you source and deliver the executive vehicle.", "Brad: Meet me first. Then we'll inspect the car and take the paperwork to the client together.", {})
		brad_pending_call.clear()
		notice = "BRAD'S BUSINESS OPPORTUNITY: Meet him at Riverside Apartment, inspect the vehicle deal at Infinity Motors, then drive the paperwork to the client. Deadline: 10 minutes."
	elif str(offer.get("type", "")) == "business":
		var investment := int(offer.get("investment", 0))
		if wallet + bank_balance < investment:
			notice = "Brad's opportunity requires $%d. Save more before accepting." % investment
			hud_updated.emit()
			return
		var from_wallet := mini(wallet, investment)
		wallet -= from_wallet
		bank_balance -= investment - from_wallet
		brad_profile["bank"] = int(brad_profile.get("bank", 18500)) + investment
		brad_profile["business_reputation"] = int(brad_profile.get("business_reputation", 12)) + 8
		receive_bank_payment("Brad's business partnership", int(offer.get("reward", 65000)), "Your agreed share of the executive transport deal")
		brad_pending_call.clear()
		notice = "You and Brad secured the executive transport partnership. Your share has arrived."
	else:
		money_favour_active = true
		money_favour_target = offer.get("target", Vector3(72.0,0.0,42.0))
		money_favour_amount = int(offer.get("reward", 45000))
		money_favour_contact = "Brad"
		money_favour_time_remaining = 600.0
		brad_pending_call.clear()
		notice = "Brad needs you on an executive vehicle transfer. Reach the marked meet-up point before the deadline."
	save_game()
	hud_updated.emit()

func decline_brad_call() -> void:
	if brad_pending_call.is_empty():
		return
	brad_pending_call.clear()
	brad_profile["relationship_trust"] = maxi(0, int(brad_profile.get("relationship_trust", 65)) - 3)
	notice = "You declined Brad's call. He understands, but your friendship took a small hit."
	save_game()
	hud_updated.emit()

func talk_to_npc(npc: Node3D) -> void:
	if not is_instance_valid(npc):
		return
	var npc_id := str(npc.get("npc_id"))
	var npc_name := str(npc.get("npc_name"))
	var maya_first_meeting := npc_id == "maya" and mission_stage == 0
	# Make the character visibly acknowledge the player before replying.
	if is_instance_valid(player):
		var to_player := player.global_position - npc.global_position
		to_player.y = 0.0
		if to_player.length_squared() > 0.01:
			npc.rotation.y = atan2(-to_player.x, -to_player.z)
	_feel_promise(npc_id)
	Feelings.feel(npc_id, "chat")
	var previous_encounters: Array = social_memories.get(npc_id, []).duplicate(true)
	relationships[npc_id] = int(relationships.get(npc_id, 0)) + 1
	record_social_memory(npc_id, "conversation")
	var affinity := int(relationships[npc_id])
	var pending_promise: Dictionary = npc_promises.get(npc_id, {})
	if not pending_promise.is_empty() and str(pending_promise.get("status", "")) == "open":
		notice += "\nYou remember telling %s you would help. They are still waiting." % npc_name
	if bool(npc.get("is_citizen")):
		var felt_line := Feelings.greeting(npc_id)
		notice = "%s: %s" % [npc_name, felt_line if not felt_line.is_empty() else PERSONALITY.greeting(npc_id, str(npc_memory.get(npc_id, "")), affinity)]
	elif bool(npc.get("is_attendant")):
		var role := str(npc.get("attendant_role"))
		match role:
			"bank":
				notice = "Nadia: Welcome to Infinity City Bank. I can help with deposits, withdrawals and account services. Use the Banking option on your phone to manage your money."
			"hospital":
				notice = "Nurse Amara: Welcome to Old Town Hospital. I can check you in, provide treatment and explain your medical service assignments."
			"market":
				notice = "Samuel: Welcome to Riverside Market. We have daily essentials and meals. Use the Market option on your phone to browse the current stock."
			"cafe":
				notice = "Zara: Welcome in. Take a seat and relax. You can order coffee here through the Café service on your phone."
			"dealership":
				notice = "Michael: Welcome to Infinity Motors. Have a look around the showroom. Vehicle purchases are available through the Vehicles option on your phone."
			"university":
				notice = "Dr. Bello: Welcome to City University. Ask about courses and enrolment through the Education option on your phone."
			"prison":
				notice = "Officer: Keep to the marked areas. Inmates have scheduled yard time, meals and lock-up. Speak calmly and do not enter restricted cells."
			_:
				notice = "%s: Welcome. How can I help you today?" % npc_name
	elif bool(npc.get("is_inmate")) or bool(npc.get("is_guard")):
		notice = "%s: %s" % [npc_name, str(npc.get("greeting"))]
	elif npc_id == "maya":
		if mission_stage == 0 and chapter == 1 and story_stage == 0:
			notice = "Maya: Sorry, I can't stop, I've lost something. Aren't you the one Brad is waiting for? He's by the fountain."
		elif mission_stage == 0:
			mission_contact = npc
			notice = "Maya: Excuse me, have you got a minute? I've lost a parcel somewhere between Old Town Café and the eastern plaza. Everything I need this month is in it."
		elif mission_stage == 1:
			notice = "Maya: Please, start at Old Town Café. I had it with me this morning."
		elif mission_stage == 4:
			mission_contact = npc
			notice = "Maya: I'll give you another chance. Would you be willing to help me look again?"
		elif mission_stage == 2:
			mission_stage = 3
			story_stage = maxi(story_stage, 2)
			var maya_promise: Dictionary = npc_promises.get("maya", {})
			maya_promise["status"] = "completed"
			maya_promise["detail"] = "You found Maya's missing parcel."
			maya_promise["completed_day"] = world_day
			npc_promises["maya"] = maya_promise
			record_social_memory("maya", "promise_completed: returned Maya's parcel")
			var reward := 100 if mission_penalty else 150
			if story_flags.has("took_cash"):
				reward = 0
			elif story_flags.has("honest"):
				relationships["maya"] = int(relationships.get("maya", 0)) + 1
			wallet += reward
			experience += 50
			mission_time_remaining = 0.0
			if story_flags.has("took_cash"):
				relationships["maya"] = maxi(0, int(relationships.get("maya", 0)) - 1)
				notice = "Maya: You found it... wait. It's two hundred short. ...Thank you for bringing it back, anyway."
			else:
				notice = "Maya: Every note is here, and my mother's letter. Take $%d. I won't forget this." % reward
			_check_level_up()
		else:
			notice = "Maya: It's good to see you again. Thanks for helping me."
	elif npc_id == "brad":
		if story_stage == 0:
			notice = "Brad: Musty! You made it. One bag, same face. Listen, this city eats people who just get by. I want us to build something real here. But first people need to know your name. You with me?"
		elif chapter == 1 and mission_stage == 3 and active_protagonist_id == "franklin":
			notice = "Brad: There you are. You've had a look on your face since you walked up. What happened?"
		elif chapter == 4 and brad_network_job_stage == 0:
			notice = "Brad: Sit down. Well, stand. I have a client who wants an executive car, and a broker who has one. Check the papers, deliver them. $3,500 to you. Ten minutes once we start."
		elif story_stage == 1:
			notice = "Brad: How is the city treating you? Keep your eyes open, Musty. People need help every day. The ones who remember that you showed up for them can become more than strangers."
		elif story_stage == 2:
			notice = "Brad: I heard you have been helping people already. That is how you build a name around here. We should catch up properly soon."
		elif story_stage == 3:
			notice = "Brad: I heard what happened with Daniel. You did not have to stop and help him, but you did. That matters. I have been thinking about a way for us to work together. Meet me at Central Plaza and I will tell you what I have in mind."
		else:
			notice = "Brad: We have made a start, but I have bigger plans. I am working on a business opportunity. When you are ready, we will sit down and talk numbers."
	else:
		if bool(npc.get("life_enabled")):
			var profile: Dictionary = npc.get("life_profile")
			var activity_value: Variant = npc.get("life_activity")
			var activity := str(activity_value) if activity_value != null else "living my day"
			var days_since := -1 if previous_encounters.is_empty() else world_day - int(previous_encounters.back().get("day", world_day))
			notice = "%s: %s" % [npc_name, NPC_MIND.opening_line(profile, activity, game_hour, affinity, days_since, active_protagonist_name(), wanted_level, hunger)]
		elif npc_id == "stranger_1" and mission_stage == 3 and chapter >= 2:
			if side_mission_stage == 0 or side_mission_stage == 3:
				side_mission_contact = npc
				notice = "Daniel: I lost my phone near the south footbridge. Can you find it before I have to leave?"
			elif side_mission_stage == 1:
				notice = "Daniel: Please look near the south footbridge. I need my phone back."
			elif side_mission_stage == 2:
				side_mission_stage = 4
				story_stage = maxi(story_stage, 3)
				var daniel_promise: Dictionary = npc_promises.get("stranger_1", {})
				daniel_promise["status"] = "completed"
				daniel_promise["detail"] = "You helped Daniel recover his phone."
				daniel_promise["completed_day"] = world_day
				npc_promises["stranger_1"] = daniel_promise
				record_social_memory("stranger_1", "promise_completed: returned Daniel's phone")
				var side_reward := 40 if side_mission_penalty else 80
				wallet += side_reward
				experience += 30
				notice = "Daniel: You found it! Here's $%d. I owe you one." % side_reward
				_check_level_up()
			else:
				notice = "Daniel: Thanks again for finding my phone."
		else:
			notice = "%s: %s" % [npc_name, "It's good to see you again!" if affinity > 1 else "Nice to meet you. Maybe we can become friends."]
	if npc_id == "maya" and not maya_first_meeting:
		AudioManager.play_interaction()
	else:
		AudioManager.play_dialogue(npc_id, "greeting")
	if affinity >= 3 and str(relationship_status.get(npc_id, "")) == "":
		relationship_status[npc_id] = "Friend"
		notice += " %s is now a friend." % npc_name
	if not previous_encounters.is_empty() and not bool(npc.get("life_enabled")):
		var last_encounter: Dictionary = previous_encounters.back()
		notice += " I remember we last spoke about %s on day %d." % [str(last_encounter.get("type", "our lives")).replace("_", " "), int(last_encounter.get("day", world_day))]
	dialogue_speaker = npc_name
	var response_prefix := npc_name + ": "
	dialogue_text = notice.substr(response_prefix.length()) if notice.begins_with(response_prefix) else notice
	dialogue_active = true
	dialogue_player_text = ""
	_prepare_dialogue_choices(npc)
	save_game()
	hud_updated.emit()


func get_friend_count() -> int:
	var count := 0
	for npc_id in relationship_status:
		if str(relationship_status[npc_id]).to_lower() == "friend":
			count += 1
	return count


func _prepare_dialogue_choices(npc: Node3D) -> void:
	dialogue_npc_id = str(npc.get("npc_id"))
	dialogue_npc_name = str(npc.get("npc_name"))
	dialogue_npc_role = str(npc.get("attendant_role")) if bool(npc.get("is_attendant")) else (str(npc.get("life_profile").get("job", "")) if bool(npc.get("life_enabled")) else "")
	dialogue_npc_life = npc.get("life_profile").duplicate(true) if bool(npc.get("life_enabled")) else {}
	if not dialogue_npc_life.is_empty():
		var activity_value: Variant = npc.get("life_activity")
		dialogue_npc_life["activity"] = str(activity_value) if activity_value != null else "living my day"
	dialogue_choices.clear()
	dialogue_asked.clear()
	dialogue_kind = "attendant" if bool(npc.get("is_attendant")) else ("inmate" if bool(npc.get("is_inmate")) else ("guard" if bool(npc.get("is_guard")) else "resident"))
	if dialogue_npc_life.is_empty():
		dialogue_npc_life = CONVERSATION.persona(dialogue_npc_id)
	if npc.has_method("prison_context"):
		dialogue_npc_life.merge(npc.prison_context(), true)
		dialogue_npc_life["schedule"] = str(PrisonComplex.phase_for_hour(game_hour).name).to_lower()
		dialogue_npc_life["my_time"] = prison_time_text()
		if bool(npc.get("is_citizen")):
			dialogue_npc_role = str(npc.get("citizen_job"))
	dialogue_npc_life["activity"] = str(npc.call("describe_activity")) if npc.has_method("describe_activity") else str(dialogue_npc_life.get("activity", "out and about"))
	if dialogue_kind != "resident":
		dialogue_choices = CONVERSATION.openers(dialogue_kind)
		dialogue_choices.append(CONVERSATION.choice("goodbye"))
	elif dialogue_npc_id == "brad" and story_stage == 0:
		dialogue_choices = [
			{"id":"story_start","label":"LET’S BUILD SOMETHING","player_line":"I’m with you, Brad. Let’s stop talking about it and make something happen."},
			{"id":"story_ask_brad","label":"WHAT’S BEEN GOING ON WITH YOU?","player_line":"Before we make plans, tell me how things have been going for you."},
			{"id":"goodbye","label":"CATCH UP LATER","player_line":"I have something to handle first. We will talk later."}
		]
	elif dialogue_npc_id == "brad" and chapter == 1 and mission_stage == 3 and active_protagonist_id == "franklin":
		dialogue_choices = [
			{"id":"story_report","label":"TELL HIM ABOUT MAYA","player_line":"I helped someone find a parcel. Let me tell you what was in it."},
			{"id":"goodbye","label":"LATER","player_line":"Give me a minute. We will talk soon."}
		]
	elif dialogue_npc_id == "brad" and chapter == 4 and brad_network_job_stage == 0 and active_protagonist_id == "franklin":
		dialogue_choices = [
			{"id":"story_deal","label":"I'M IN","player_line":"Let's do it. Tell me where to meet."},
			{"id":"story_ask_brad","label":"IS THIS CLEAN?","player_line":"Before I say yes, what exactly are we getting into?"},
			{"id":"goodbye","label":"NOT YET","player_line":"Give me time to think about it."}
		]
	elif dialogue_npc_id == "brad" and chapter < 4 and story_stage >= 3:
		dialogue_choices = [
			{"id":"story_ask_brad","label":"HOW ARE THINGS WITH YOU?","player_line":"How are things going with work and your own plans?"},
			{"id":"offer_help","label":"LET ME KNOW IF YOU NEED HELP","player_line":"If something comes up, call me. We will figure it out together."},
			{"id":"goodbye","label":"SEE YOU LATER","player_line":"I will catch up with you later."}
		]
	elif dialogue_npc_id == "brad" and story_stage >= 4:
		dialogue_choices = [
			{"id":"story_network_update","label":"TALK ABOUT OUR CONNECTIONS","player_line":"I have started building real friendships around the city. What should we do with those connections?"},
			{"id":"story_meet_brad","label":"MEET AT CENTRAL PLAZA","player_line":"Let's meet at Central Plaza and talk properly."},
			{"id":"story_ask_brad","label":"TELL ME ABOUT THE PLAN","player_line":"What have you been working on? Give me an idea."},
			{"id":"goodbye","label":"CATCH UP LATER","player_line":"I need to handle something first. I will find you later."}
		]
	elif dialogue_npc_id == "brad" and story_stage >= 3:
		dialogue_choices = [
			{"id":"story_meet_brad","label":"LET’S MEET AT CENTRAL PLAZA","player_line":"I am ready. Let us meet at Central Plaza and talk properly."},
			{"id":"story_ask_brad","label":"TELL ME ABOUT THE PLAN","player_line":"What have you been working on? Give me an idea."},
			{"id":"goodbye","label":"CATCH UP LATER","player_line":"I need to handle something first. I will find you later."}
		]
	elif dialogue_npc_id == "brad":
		dialogue_choices = [
			{"id":"story_ask_brad","label":"HOW ARE THINGS WITH YOU?","player_line":"How are things going with work and your own plans?"},
			{"id":"offer_help","label":"LET ME KNOW IF YOU NEED HELP","player_line":"If something comes up, call me. We will figure it out together."},
			{"id":"goodbye","label":"SEE YOU LATER","player_line":"I will catch up with you later."}
		]
	elif dialogue_npc_id == "maya" and mission_stage in [0, 1, 4] and not (chapter == 1 and mission_stage == 0 and story_stage == 0):
		dialogue_choices = [
			{"id":"accept_help","label":"I'LL HELP","player_line":"I'll help you find the parcel. Where should I start?"},
			{"id":"ask_location","label":"ASK FOR DETAILS","player_line":"Where did you last see the parcel?"},
			{"id":"goodbye","label":"NOT RIGHT NOW","player_line":"I can't help right now. I'll come back later."}
		]
	elif dialogue_npc_id == "stranger_1" and friend_mission_stage == 0 and side_mission_stage == 4 and chapter >= 3 and int(relationships.get("stranger_1", 0)) >= 1:
		dialogue_choices = [
			{"id":"friend_delivery_offer","label":"HELP WITH THE DELIVERY","player_line":"You helped me before. What is going on with the documents?"},
			{"id":"ask_wellbeing","label":"HOW ARE YOU?","player_line":"How have things been since I returned your phone?"},
			{"id":"goodbye","label":"SEE YOU LATER","player_line":"I will catch up with you later."}
		]
	elif dialogue_npc_id == "stranger_1" and friend_mission_stage == 3:
		dialogue_choices = [
			{"id":"friend_delivery_report","label":"REPORT BACK TO DANIEL","player_line":"Amina has the documents. She said the delivery could lead to regular work."},
			{"id":"ask_memory","label":"OUR LAST CHAT","player_line":"Do you remember what we arranged?"},
			{"id":"goodbye","label":"NOT RIGHT NOW","player_line":"I will come back later."}
		]
	elif dialogue_npc_id == "stranger_2" and friend_mission_stage == 2:
		dialogue_choices = [
			{"id":"friend_delivery_receive","label":"HAND OVER DOCUMENTS","player_line":"Daniel sent these documents for you. He said the work is important."},
			{"id":"ask_work","label":"ASK ABOUT THE WORK","player_line":"What kind of work are you organising here?"},
			{"id":"goodbye","label":"NOT RIGHT NOW","player_line":"I will come back later."}
		]
	elif dialogue_npc_id == "stranger_6" and patient_transport_stage == 2:
		dialogue_choices = [
			{"id":"patient_transport_pickup","label":"TAKE GRACE TO HOSPITAL","player_line":"Amina asked me to get you to your appointment. Are you ready to go?"},
			{"id":"ask_wellbeing","label":"ASK HOW SHE IS","player_line":"How are you feeling today?"},
			{"id":"goodbye","label":"NOT RIGHT NOW","player_line":"I will come back when I am ready."}
		]
	elif dialogue_npc_id == "stranger_1" and mission_stage == 3 and side_mission_stage in [0, 1, 3] and chapter >= 2:
		dialogue_choices = [
			{"id":"accept_help","label":"I'LL FIND IT","player_line":"I'll look for your phone. Where should I search?"},
			{"id":"ask_location","label":"ASK FOR DETAILS","player_line":"When and where did you last have it?"},
			{"id":"goodbye","label":"NOT RIGHT NOW","player_line":"I can't help right now. I'll come back later."}
		]
	else:
		dialogue_choices = CONVERSATION.openers("resident")
	if not social_memories.get(dialogue_npc_id, []).is_empty() and dialogue_choices.size() < 7:
		dialogue_choices.append(CONVERSATION.choice("ask_memory"))
	if dialogue_kind == "resident" and not dialogue_choices.any(func(c): return c.id == "goodbye"):
		dialogue_choices.append(CONVERSATION.choice("goodbye"))
	if int(relationships.get(dialogue_npc_id, 0)) >= 3 and dialogue_npc_id != "brad":
		if bool(npc.get("is_companion")):
			dialogue_choices.append({"id":"end_hangout","label":"LET THEM GO HOME","player_line":"Thanks for spending time with me. You can head back to your day now."})
		else:
			dialogue_choices.append({"id":"invite_hangout","label":"WALK TOGETHER","player_line":"We get along well. Want to walk around the city together for a while?"})
	_offer_treat()

const TREAT_PRICE := 15

## A kindness a resident will remember: a drink, once a day each.
func _offer_treat() -> void:
	if not dialogue_npc_id.begins_with("citizen_") or wallet < TREAT_PRICE or int(treated_on.get(dialogue_npc_id, -1)) == world_day:
		return
	var at := maxi(0, dialogue_choices.size() - 1)
	dialogue_choices.insert(at, {"id":"treat","label":"BUY THEM A DRINK • $%d" % TREAT_PRICE,"player_line":"Here, have a drink on me."})

func _feel_promise(npc_id: String) -> void:
	var promise: Dictionary = npc_promises.get(npc_id, {})
	var outcome: String = {"completed": "kept_promise", "broken": "broke_promise"}.get(str(promise.get("status", "")), "")
	if outcome.is_empty():
		return
	var key := "%s %s %d" % [outcome, str(promise.get("type", "")), int(promise.get("day", 0))]
	var felt := Feelings.of(npc_id)
	if str(felt.done.get("promise", "")) != key:
		Feelings.feel(npc_id, outcome)
		npc_feelings[npc_id].done["promise"] = key

func respond_to_dialogue(choice_index: int) -> void:
	if not dialogue_active or choice_index < 0 or choice_index >= dialogue_choices.size():
		return
	var choice: Dictionary = dialogue_choices[choice_index]
	var choice_id := str(choice.get("id", ""))
	if choice_id == "story_continue":
		dialogue_active = false
		dialogue_choices.clear()
		hud_updated.emit()
		return
	dialogue_player_text = str(choice.get("player_line", ""))
	var reply := "Thanks for stopping to talk. Maybe we'll meet again."
	dialogue_asked.append(choice_id)
	var context := dialogue_npc_life.duplicate()
	context.merge({"name": dialogue_npc_name, "job": dialogue_npc_role if not dialogue_npc_role.is_empty() else str(context.get("job", "resident")), "affinity": int(relationships.get(dialogue_npc_id, 0)), "kind": dialogue_kind, "day": world_day}, true)
	var engine_reply: String = CONVERSATION.reply(choice_id, context)
	if not engine_reply.is_empty():
		reply = "%s: %s" % [dialogue_npc_name, engine_reply]
	if choice_id in ["compliment", "joke", "encourage", "cheer_up", "wish_luck"]:
		Feelings.feel(dialogue_npc_id, "kind_words")
	elif choice_id in ["offer_help", "accept_help"]:
		Feelings.feel(dialogue_npc_id, "offered_help")
	match choice_id:
		"treat":
			if wallet >= TREAT_PRICE:
				wallet -= TREAT_PRICE
				treated_on[dialogue_npc_id] = world_day
				var forgiven := str(npc_memory.get(dialogue_npc_id, "")) == "hurt"
				npc_memory[dialogue_npc_id] = "kind"
				Feelings.feel(dialogue_npc_id, "drink")
				relationships[dialogue_npc_id] = int(relationships.get(dialogue_npc_id, 0)) + 1
				reply = "%s: %s" % [dialogue_npc_name, "All right. That doesn't undo it, but I hear you." if forgiven else "For me? That's kind. I won't forget it."]
		"story_start":
			story_stage = maxi(story_stage, 1)
			reply = "Brad: That is what I wanted to hear. No shortcuts and no pretending to be somebody we are not. We start by knowing the people who live here. You never know who you will meet or what a small favour can lead to. Go out, talk to people and lend a hand when you can. I will be around. We are in this together."
		"story_report":
			story_flags["reported"] = true
			reply = "Brad: You could have walked off with the lot, and you took it back. That's the Musty I remember. Here. My old sedan. It coughs, but it moves. You'll need it." if not story_flags.has("took_cash") else "Brad: Two hundred, eh? I'm not your mother. But this city has a long memory, Musty. Here, my old sedan. Don't make me regret it."
		"story_deal":
			reply = "Brad: That's my guy. The broker is at Infinity Motors. Check the papers with him, then drive them to the client. Clock's running."
			brad_pending_call = {"type":"network_job","title":"our first executive client","day":world_day}
			accept_brad_call()
			meet_brad_for_deal() # You are already face to face.
		"story_ask_brad":
			reply = "Brad: I am keeping my head above water. The vehicle work is bringing something in, but I want more than quick deals. I have my own bills, plans and responsibilities to handle. I am not waiting around for life to happen. I want to build a proper business, and when there is an opportunity big enough for both of us, you will hear from me."
		"story_network_update":
			reply = "Brad: That is exactly how a city starts opening up to you. Maya knows you showed up when she needed help, Daniel knows you kept your word, and now other people are beginning to recognise us. Those relationships matter. We should build on them carefully, not treat people like stepping stones. I am working on a lead that could give us our first proper opportunity together."
		"story_meet_brad":
			call_brad_to_meeting("plaza")
			reply = "Brad: Good. I will head over now. Do not keep me waiting, Musty. We have a lot to discuss."
		"friend_delivery_offer":
			friend_mission_stage = 1
			friend_mission_target = Vector3(-70.0, 0.0, -45.0)
			npc_promises["stranger_1"] = {"status":"active","type":"friend_mission","day":world_day,"detail":"You promised Daniel to deliver his work documents to Amina."}
			reply = "Daniel: I appreciate you coming through for me again. I source vehicles for a small patient-transport operator. Amina is a doctor at Old Town Hospital, and she helps coordinate rides for patients who struggle to get to appointments. These documents contain the updated vehicle rota. She is usually at the hospital during the day. If this goes well, she may be able to refer us for occasional paid runs. Please do not leave her waiting like I was left waiting for my phone."
		"friend_delivery_receive":
			friend_mission_stage = 3
			relationships["stranger_2"] = int(relationships.get("stranger_2", 0)) + 1
			record_social_memory("stranger_2", "received_daniel_documents", dialogue_player_text, "Amina: These are exactly what I needed. I am a doctor at Old Town Hospital, and I help coordinate transport for patients who cannot easily get to appointments. Daniel told me you were reliable after you helped him. If you keep your word, I can refer you for occasional paid patient-transport runs.", dialogue_npc_life)
			reply = "Amina: These are exactly what I needed. I am a doctor at Old Town Hospital, and I help coordinate transport for patients who cannot easily get to appointments. Daniel told me you were reliable after you helped him. If you keep your word, I can refer you for occasional paid patient-transport runs. Tell Daniel I will contact him about the next schedule."
		"patient_transport_pickup":
			if not _attach_patient_passenger():
				reply = "Grace: I appreciate the offer, but your car is not parked nearby. Bring it within a few steps, get out and speak to me again."
			else:
				patient_transport_stage = 3
				patient_transport_time_remaining = 300.0
				npc_promises["stranger_6"] = {"status":"active","type":"patient_transport","day":world_day,"detail":"You promised Grace you would drive her safely to Old Town Hospital for her appointment."}
				record_social_memory("stranger_6", "accepted_hospital_ride", dialogue_player_text, "Grace: Thank you. My appointment is at Old Town Hospital. I have been trying to arrange a ride all morning.", {})
				reply = "Grace: Thank you. My appointment is at Old Town Hospital. I have been trying to arrange a ride all morning. Please take me straight there; I cannot afford to miss this appointment."
		"friend_delivery_report":
			friend_mission_stage = 4
			npc_promises["stranger_1"] = {"status":"completed","type":"friend_mission","day":world_day,"detail":"You delivered Daniel's documents to Amina and secured a new work contact."}
			relationships["stranger_1"] = int(relationships.get("stranger_1", 0)) + 2
			relationship_status["stranger_1"] = "Friend"
			wallet += 450
			experience += 35
			_check_level_up()
			reply = "Daniel: You actually got it there. Thank you. Amina has already messaged me; she says she can refer us for patient-transport runs at the hospital. Here is $450 for the delivery. I remember you came back for my phone, and now you have helped me build something useful. Keep your word and there could be regular paid work for us."
			notice = "FRIEND NETWORK OPPORTUNITY UNLOCKED: Amina can refer you for paid patient-transport runs. Daniel paid you $450."
		"accept_help":
			if dialogue_npc_id == "maya":
				if mission_stage == 0 or mission_stage == 4:
					mission_stage = 1
					mission_time_remaining = 180.0
				reply = "Maya: Thank you. I last had it near the eastern plaza. Please look around the benches and market stalls."
			elif dialogue_npc_id == "stranger_1":
				if side_mission_stage == 0 or side_mission_stage == 3:
					side_mission_stage = 1
					side_mission_time_remaining = 150.0
				reply = "Daniel: I was near the south footbridge when I noticed it was missing. I'll wait here for you."
			else:
				reply = "%s: I appreciate that. It means a lot when someone is willing to help." % dialogue_npc_name
		"ask_location":
			if dialogue_npc_id == "maya":
				reply = "Maya: The eastern plaza, close to the benches. I was carrying shopping bags and may have left it there."
			elif dialogue_npc_id == "stranger_1":
				reply = "Daniel: The south footbridge, close to the riverside path. That's the last place I remember using it."
			else:
				reply = "%s: I'll show you the place if I get a chance." % dialogue_npc_name
		"ask_services":
			match dialogue_npc_role:
				"bank":
					reply = "%s: Use the Banking app to deposit or withdraw cash and review your account." % dialogue_npc_name
				"hospital":
					reply = "%s: The Hospital app explains treatment and available care. If you're hurt, I can help you check in." % dialogue_npc_name
				"market":
					reply = "%s: Open the Market app to browse food and daily essentials." % dialogue_npc_name
				"cafe":
					reply = "%s: You can order coffee through the Café app. Take a moment to relax." % dialogue_npc_name
				"dealership":
					reply = "%s: Browse the Vehicles app for the showroom catalogue and your owned cars." % dialogue_npc_name
				"university":
					reply = "%s: The Education app has course information, tuition and enrolment." % dialogue_npc_name
		"ask_memory":
			reply = "%s: I remember. %s %s" % [dialogue_npc_name, get_social_memory_summary(dialogue_npc_id), Feelings.opinion(dialogue_npc_id)]
		"check_promise":
			var current_promise: Dictionary = npc_promises.get(dialogue_npc_id, {})
			var promise_detail := str(current_promise.get("detail", "the help you offered"))
			if str(current_promise.get("status", "")) == "broken":
				reply = "%s: I remember what you promised. You did not come through, and that changed how much I can rely on you. I need to see consistency before I trust another promise." % dialogue_npc_name
			elif dialogue_npc_id == "maya" and mission_stage in [1, 2]:
				reply = "Maya: I remember you offered to help me find my parcel. " + ("I am still waiting for you to bring it back." if mission_stage == 1 else "You found it. Please come and see me so we can finish this properly.")
			elif dialogue_npc_id == "stranger_1" and side_mission_stage in [1, 2]:
				reply = "Daniel: I have not forgotten your promise about my phone. " + ("I am still waiting near the footbridge." if side_mission_stage == 1 else "You found it! Bring it back and I will make it right.")
			else:
				reply = "%s: I remember. You told me %s. I have not forgotten that. I will let you know when I need your help." % [dialogue_npc_name, promise_detail]
		"invite_hangout":
			var invited_npc := _find_talkable_npc(dialogue_npc_id)
			if Feelings.mood(dialogue_npc_id) in ["afraid", "angry", "wary"]:
				reply = "%s: No. Not with you. %s" % [dialogue_npc_name, Feelings.opinion(dialogue_npc_id)]
			elif is_instance_valid(invited_npc) and not bool(invited_npc.get("is_companion")) and not bool(invited_npc.get("is_attendant")) and not bool(invited_npc.get("is_inmate")) and not bool(invited_npc.get("is_guard")):
				invited_npc.set("is_companion", true)
				reply = "%s: Sure. It will be nice to get out of my usual routine. Lead the way; I will walk with you." % dialogue_npc_name
				record_social_memory(dialogue_npc_id, "accepted_hangout_invitation")
			else:
				reply = "%s: I cannot leave what I am doing right now. Ask me again another time." % dialogue_npc_name
		"end_hangout":
			var departing_npc := _find_talkable_npc(dialogue_npc_id)
			if is_instance_valid(departing_npc):
				departing_npc.set("is_companion", false)
				if bool(departing_npc.get("life_enabled")):
					departing_npc.set("life_last_hour", -1)
				reply = "%s: I had a good time. I should get back to my own plans now. See you soon." % dialogue_npc_name
				record_social_memory(dialogue_npc_id, "ended_hangout")
			else:
				reply = "%s: I should get going. See you around." % dialogue_npc_name
	if choice_id == "offer_help":
		npc_promises[dialogue_npc_id] = {"status":"open","type":"help","day":world_day,"detail":"You offered to help when they need it."}
	if choice_id == "accept_help":
		npc_promises[dialogue_npc_id] = {"status":"active","type":"mission","day":world_day,"detail":"You agreed to help with their request."}
	if choice_id in ["accept_help", "encourage", "offer_help", "friend_delivery_offer"]:
		relationships[dialogue_npc_id] = int(relationships.get(dialogue_npc_id, 0)) + 1
		var affinity := int(relationships[dialogue_npc_id])
		if affinity >= 3 and str(relationship_status.get(dialogue_npc_id, "")) == "":
			relationship_status[dialogue_npc_id] = "Friend"
			reply += " I'm glad we're becoming friends."
	if dialogue_npc_id != "brad" and story_stage >= 3 and story_stage < 4 and get_friend_count() >= 2:
		story_stage = 4
		reply += " By the way, Brad has been asking about the people you have helped. Your growing circle of friends has opened a new conversation with him."
	dialogue_text = reply
	# Persist both sides of the conversation and a snapshot of the NPC's life.
	# This lets future meetings refer to what was actually said, not just a topic label.
	record_social_memory(dialogue_npc_id, "dialogue_" + choice_id + ": " + dialogue_player_text, dialogue_player_text, reply, dialogue_npc_life)
	# Keep the conversation open with natural follow-ups, unless the player ends it.
	if choice_id == "goodbye":
		dialogue_choices.clear()
	else:
		dialogue_choices = CONVERSATION.followups(choice_id, dialogue_kind, dialogue_asked)
		if not "ask_memory" in dialogue_asked:
			dialogue_choices.insert(dialogue_choices.size() - 1, CONVERSATION.choice("ask_memory"))
		var active_friend := _find_talkable_npc(dialogue_npc_id)
		if is_instance_valid(active_friend) and bool(active_friend.get("is_companion")):
			dialogue_choices.append({"id":"end_hangout","label":"LET THEM GO HOME","player_line":"Thanks for spending time with me. You can head back to your day now."})
		elif int(relationships.get(dialogue_npc_id, 0)) >= 3 and dialogue_npc_id != "brad":
			dialogue_choices.append({"id":"invite_hangout","label":"WALK TOGETHER","player_line":"We get along well. Want to walk around the city together for a while?"})
		var promise_state := str(npc_promises.get(dialogue_npc_id, {}).get("status", ""))
		if promise_state in ["open", "active", "broken"]:
			dialogue_choices.insert(0, {"id":"check_promise","label":"CHECK OUR PROMISE","player_line":"I remember I said I would help. Is there anything you need from me now?"})
		_offer_treat()
	AudioManager.play_interaction()
	save_game()
	hud_updated.emit()

func interact_with_location(location_id: String) -> void:
	if is_in_prison and location_id != "city_prison":
		notice = "You are serving a prison sentence. You cannot leave the facility yet."
		hud_updated.emit()
		return
	match location_id:
		"city_prison":
			if is_in_prison:
				serve_prison_day()
			else:
				notice = "CITY CORRECTIONAL FACILITY: This is a restricted government facility."
		"city_bank":
			if employer_id == "bank":
				_career_service("bank")
			else:
				_bank_service()
		"city_atm", "hospital_atm", "market_atm":
			notice = "INFINITY ATM: Open PHONE → WALLET to withdraw cash. Keep your PIN private."
		"metro_office":
			_career_service("metro")
		"university":
			_university_service()
		"riverside_market":
			if hospital_service_stage == 2:
				collect_hospital_supplies()
			elif employer_id == "market":
				_career_service("market")
			else:
				_market_service()
		"old_town_hospital":
			if hospital_service_stage == 1 or hospital_service_stage == 3:
				_hospital_service()
			elif employer_id == "hospital":
				_career_service("hospital")
			else:
				_hospital_service()
		"old_town_cafe":
			_cafe_service()
		"weapons_store":
			notice = "INFINITY ARMORY: Browse the weapon catalogue on your phone while inside the store."
		"car_dealership":
			notice = "INFINITY MOTORS: Browse the vehicle showroom catalogue on your phone while inside the dealership."
		"player_home":
			notice = "Welcome home. Open your phone to sleep, cook or relax."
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
	notice = "INFINITY CITY BANK: Use the Wallet app to deposit, withdraw cash or repay medical debt."
	save_game()

func _career_service(id: String) -> void:
	if employer_id == id:
		if not shift_active and not held_item.is_empty():
			notice = "%s: Free your hands before you start. You are holding: %s." % [EMPLOYERS[id].name, str(held_item.name)]
		elif not shift_active:
			shift_active = true
			job_delivery_stage = 1
			job_deadline_remaining = 150.0
			held_item = {"name": PARCELS.shift, "kind": "parcel", "for": "shift"}
			notice = "%s: Shift started. Here is the package: hand it over at the marked location, then return here." % EMPLOYERS[id].name
		elif job_delivery_stage == 2:
			shift_active = false
			job_delivery_stage = 0
			receive_bank_payment(str(EMPLOYERS[id].name), daily_salary, "Completed work shift salary")
			experience += 30
			completed_jobs += 1
			_check_level_up()
			notice = "Shift completed at %s. Salary paid: $%d." % [EMPLOYERS[id].name, daily_salary]
		else:
			notice = "Your shift is active. Hand the package over at the marker before returning here."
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
		notice = "Riverside Market: %s costs $%d. You have $%d cash. Withdraw from Infinity ATM or the bank if you have savings." % [item.name, price, wallet]
	elif not held_item.is_empty():
		notice = "Your hands are full: %s." % str(held_item.name)
	else:
		wallet -= price
		held_item = food_item(item_id)
		notice = "Purchased %s for $%d. Eat it, or put it in your bag." % [item.name, price]
	hud_updated.emit()
	save_game()

func _hospital_service() -> void:
	if hospital_service_stage == 1:
		hospital_service_stage = 2
		notice = "HOSPITAL COMMUNITY SERVICE: Ward cleaned. Go to Riverside Market and collect the medical supplies."
	elif hospital_service_stage == 3:
		if not hand_over_parcel("hospital"):
			notice = "Nurse: Where are the supplies? Collect them at Riverside Market and bring them here."
	elif health >= 100:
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
	hud_updated.emit()

func _settle_hospital_supplies() -> void:
	var reduction := mini(1500, cash_debt)
	cash_debt -= reduction
	hospital_service_stage = 0
	if cash_debt > 0:
		hospital_debt_days_remaining = 3
		set_notice("Supplies delivered. The hospital credited $%d. Remaining debt: $%d. Another service assignment may follow in 3 days." % [reduction, cash_debt])
	else:
		hospital_debt_days_remaining = 0
		set_notice("COMMUNITY SERVICE COMPLETE: The hospital cleared your remaining medical debt. You are free to go.")

func collect_hospital_supplies() -> void:
	if hospital_service_stage == 2:
		collect_parcel("hospital")
func _cafe_service() -> void:
	if wallet < 15:
		notice = "Café: A coffee costs $15. Come back when you can afford it."
	elif hold({"name": "Coffee", "kind": "drink", "hunger": 3, "mood": 8, "energy": 12, "health": 0}):
		wallet -= 15
		notice = "Your coffee is ready. Drink it when you like."
	save_game()


func purchase_weapon(item_id: String) -> void:
	if not _is_near_store(Vector2(-66.5, -15.0)):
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
			if equipped_weapon_id.is_empty():
				equipped_weapon_id = item_id
			notice = "Purchased %s for $%d. It has been added to your equipment." % [item.name, price]
	save_game()
	hud_updated.emit()

func purchase_ammo(kind: String) -> void:
	var pack: Array = Arsenal.AMMO_PACK.get(kind, [])
	if pack.is_empty():
		return
	if not _is_near_store(Vector2(-66.5, -15.0)):
		notice = "Visit INFINITY ARMORY in the West Market District to buy ammunition."
	elif wallet < int(pack[1]):
		notice = "%d %s rounds cost $%d." % [pack[0], kind, pack[1]]
	else:
		wallet -= int(pack[1])
		ammo_reserve[kind] = int(ammo_reserve.get(kind, 0)) + int(pack[0])
		notice = "Bought %d %s rounds. You now carry %d spare." % [pack[0], kind, ammo_reserve[kind]]
	save_game()
	hud_updated.emit()

func equip_weapon(item_id: String) -> void:
	if not WEAPON_CATALOG.has(item_id) or int(weapon_inventory.get(item_id, 0)) <= 0:
		notice = "You do not own that weapon. Visit INFINITY ARMORY."
	else:
		equipped_weapon_id = item_id
		notice = "%s equipped." % WEAPON_CATALOG[item_id].name
	hud_updated.emit()

func purchase_vehicle(vehicle_id: String) -> void:
	if not _is_near_store(Vector2(63.5, -15.0)):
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
			active_vehicle_id = vehicle_id
			car_is_locked = true
			car_is_parked = true
			car_theft_timer = 0.0
			notice = "Purchased %s for $%d. It is waiting in the INFINITY MOTORS customer bay. Press DRIVE to unlock it." % [vehicle.name, price]
	save_game()
	hud_updated.emit()

func _is_near_store(entrance: Vector2) -> bool:
	if not is_instance_valid(player):
		return false
	var player_position := Vector2(player.global_position.x, player.global_position.z)
	return player_position.distance_to(entrance) <= 22.0


func lock_owned_car() -> void:
	if active_vehicle_id == "":
		notice = "You do not own a car yet. Visit INFINITY MOTORS."
	elif not car_is_parked:
		notice = "Park your car before locking it."
	else:
		car_is_locked = true
		car_theft_timer = 0.0
		for vehicle in get_tree().get_nodes_in_group("owned_player_vehicle"):
			if vehicle.has_method("set_locked"):
				vehicle.call("set_locked", true)
		notice = "Car locked. It cannot be stolen while the lock is active."
	save_game()
	hud_updated.emit()

func unlock_owned_car() -> void:
	if active_vehicle_id == "":
		notice = "You do not own a car yet."
	elif not car_is_parked:
		notice = "Your car is not parked."
	else:
		car_is_locked = false
		car_theft_timer = 0.0
		for vehicle in get_tree().get_nodes_in_group("owned_player_vehicle"):
			if vehicle.has_method("set_locked"):
				vehicle.call("set_locked", false)
		notice = "Car unlocked. Lock it when you leave it unattended."
	save_game()
	hud_updated.emit()

func home_action(action: String) -> void:
	if is_in_prison:
		notice = "You are in custody. Use the inmate routine to serve your sentence."
		hud_updated.emit()
		return
	if not player_inside_home and not _is_near_store(Vector2(63.5, 75.0)):
		notice = "Go to your home in the Residential District to use these facilities."
		hud_updated.emit()
		return
	match action:
		"sleep":
			advance_game_hours(8)
			energy = 100
			if hunger >= 50:
				health = mini(100, health + 5)
			mood = mini(100, mood + 10)
			notice = "You slept in your bed. Energy restored." if hunger < 50 else "You slept after eating. Energy restored and health slightly improved."
		"cook":
			start_cooking()
		"relax":
			advance_game_hours(1)
			energy = mini(100, energy + 10)
			mood = mini(100, mood + 20)
			notice = "You relaxed at home. Your mood and energy improved."
		_:
			notice = "Choose sleep, cook or relax."
	save_game()
	hud_updated.emit()

func receive_bank_payment(payer: String, amount: int, reason: String) -> void:
	if amount <= 0:
		return
	bank_balance += amount
	var payment := {
		"payer": payer,
		"amount": amount,
		"reason": reason,
		"day": world_day,
		"read": false
	}
	bank_notifications.push_front(payment)
	while bank_notifications.size() > 20:
		bank_notifications.pop_back()
	notice = "BANK ALERT: %s paid $%s into your account. %s" % [payer, _format_money(amount), reason]
	save_game()
	hud_updated.emit()

func request_money_from_contact(contact_id: String, amount: int) -> void:
	if amount <= 0 or amount > 5000:
		notice = "Choose a request between $1 and $5,000."
		hud_updated.emit()
		return
	if money_favour_active or not money_request_offer.is_empty():
		notice = "Resolve your current money favour before asking someone else."
		hud_updated.emit()
		return
	var names := {
		"brad": "Brad",
		"maya": "Maya",
		"stranger_1": "Daniel",
		"stranger_2": "Amina",
		"stranger_3": "David"
	}
	if not names.has(contact_id):
		notice = "You don't have this person's contact details yet."
		hud_updated.emit()
		return
	var payer: String = names[contact_id]
	var trust := int(relationships.get(contact_id, 0))
	var can_help := (contact_id == "brad" and amount <= 150 and trust >= 0) or (trust >= 7 and amount <= 500) or (trust >= 4 and amount <= 100)
	if can_help:
		receive_bank_payment(payer, amount, "Personal support transfer")
		if trust > 0:
			relationships[contact_id] = trust - 1
			notice += " They expect you to remember the favour."
		save_game()
		hud_updated.emit()
		return
	if trust <= 1 and amount >= 500:
		notice = "%s: I can't lend you that much. I have my own bills to handle." % payer
	else:
		money_request_offer = {
			"contact": contact_id,
			"name": payer,
			"amount": amount,
			"task": "Help with an urgent errand"
		}
		notice = "%s: I can't just send you that money. Help me with an urgent errand and I'll pay you $%s." % [payer, _format_money(amount)]
	save_game()
	hud_updated.emit()

func accept_money_favour() -> void:
	if money_request_offer.is_empty() or money_favour_active:
		return
	money_favour_contact = str(money_request_offer.get("contact", ""))
	money_favour_amount = int(money_request_offer.get("amount", 0))
	var targets := {
		"brad": Vector3(37.0, 0.0, 25.0),
		"maya": Vector3(-30.0, 0.0, 20.0),
		"stranger_1": Vector3(37.0, 0.0, 25.0),
		"stranger_2": Vector3(-37.0, 0.0, 25.0),
		"stranger_3": Vector3(30.0, 0.0, -30.0)
	}
	money_favour_target = targets.get(money_favour_contact, Vector3(37.0, 0.0, 25.0))
	money_favour_active = true
	money_favour_time_remaining = 180.0
	var payer := str(money_request_offer.get("name", "Your contact"))
	money_request_offer.clear()
	notice = "%s sent you a favour request. Reach the marked location within 180 seconds to receive the agreed bank transfer." % payer
	save_game()
	hud_updated.emit()

func decline_money_favour() -> void:
	if money_request_offer.is_empty():
		return
	var payer := str(money_request_offer.get("name", "Your contact"))
	money_request_offer.clear()
	notice = "You declined %s's favour. No money was transferred." % payer
	save_game()
	hud_updated.emit()

func _complete_money_favour() -> void:
	var names := {"brad":"Brad","maya":"Maya","stranger_1":"Daniel","stranger_2":"Amina","stranger_3":"David"}
	var payer: String = str(names.get(money_favour_contact, "Your contact"))
	var amount := money_favour_amount
	money_favour_active = false
	money_favour_time_remaining = 0.0
	money_favour_amount = 0
	money_favour_contact = ""
	receive_bank_payment(payer, amount, "Favour completed")
	experience += 20
	_check_level_up()
	save_game()
	hud_updated.emit()

func _format_money(amount: int) -> String:
	return String.num_int64(amount)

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
	if is_in_prison:
		var phase := PrisonComplex.phase_for_hour(game_hour)
		return "SERVING TIME  •  %s left\n%s: %s" % [prison_time_text(), str(phase.name).capitalize(), PrisonManager.cell_name(PrisonManager.player_cell) if str(phase.id) == "lockup" else PRISON_ORDERS.get(str(phase.id), "")]
	if brad_network_job_stage == 1:
		return "BRAD'S JOINT DEAL: Meet Brad at Riverside Apartment — %ds remaining" % maxi(0, roundi(brad_network_job_time_remaining))
	if brad_network_job_stage == 2:
		return "BRAD'S JOINT DEAL: Inspect the vehicle paperwork at Infinity Motors — %ds remaining" % maxi(0, roundi(brad_network_job_time_remaining))
	if brad_network_job_stage == 3:
		return "BRAD'S JOINT DEAL: Drive the paperwork to the client in your own vehicle — %ds remaining" % maxi(0, roundi(brad_network_job_time_remaining))
	if hospital_service_stage == 1:
		return "HOSPITAL DEBT: Clean the ward at Old Town Hospital"
	if hospital_service_stage == 2:
		return "HOSPITAL DEBT: Collect medical supplies at Riverside Market"
	if hospital_service_stage == 3:
		return "HOSPITAL DEBT: Return medical supplies to Old Town Hospital"
	if brad_meeting_active:
		return "BRAD: Travelling to your agreed meeting point"
	if brad_meeting_arrived:
		return "BRAD: Waiting for you at the agreed meeting point"
	if contract_stage == 1:
		return "ELITE CONTRACT: Reach the objective — %ds remaining" % maxi(0, roundi(contract_time_remaining))
	if contract_stage == 2:
		return "CONTRACT COMPLETE: Collect your $%d payment" % int(CONTRACT_CATALOG.get(active_contract_id, {}).get("reward", 0))
	if shift_active and job_delivery_stage == 1:
		return "WORK: Complete delivery — %ds remaining" % maxi(0, roundi(job_deadline_remaining))
	if shift_active and job_delivery_stage == 2:
		return "WORK: Return to your employer to collect $%d" % daily_salary
	if friend_mission_stage in [1, 2, 3]:
		var friend_tasks := {1: "Find Amina and deliver Daniel's documents", 2: "Hand the documents to Amina", 3: "Return to Daniel and report back"}
		return "CHAPTER 3: %s" % friend_tasks[friend_mission_stage]
	if patient_transport_stage == 1:
		return "PATIENT TRANSPORT: Pick up Grace using the live GPS marker"
	if patient_transport_stage == 2:
		return "PATIENT TRANSPORT: Speak with Grace to confirm the ride"
	if patient_transport_stage == 3:
		return "PATIENT TRANSPORT: Drive Grace to Old Town Hospital — %ds" % maxi(0, roundi(patient_transport_time_remaining))
	if patient_transport_stage == 4:
		return "PATIENT TRANSPORT COMPLETE: Collect $700 in PHONE > WORK"
	if side_mission_stage == 1:
		return "CHAPTER 2: Find Daniel's phone — %ds remaining" % maxi(0, roundi(side_mission_time_remaining))
	if side_mission_stage == 2:
		return "CHAPTER 2: Return Daniel's phone"
	if side_mission_stage == 3:
		return "CHAPTER 2: Daniel left. Speak to him to try again."
	return STORY.mission_text(self)


func purchase_property(property_id: String) -> void:
	if not PROPERTY_CATALOG.has(property_id):
		return
	if property_id in owned_properties:
		notice = "You already own this property."
		return
	var property: Dictionary = PROPERTY_CATALOG[property_id]
	var price: int = int(property.price)
	if wallet + bank_balance < price:
		notice = "Not enough money. You can combine cash and bank savings."
		return
	var from_wallet: int = mini(wallet, price)
	wallet -= from_wallet
	bank_balance -= price - from_wallet
	owned_properties.append(property_id)
	notice = "Property purchased: %s. It is now yours." % property.name
	save_game()
	hud_updated.emit()

func start_patient_transport_run() -> void:
	if friend_mission_stage < 4:
		notice = "Amina has not referred you yet. Complete Daniel's delivery first."
	elif str(npc_promises.get("stranger_6", {}).get("status", "")) == "broken" and int(relationships.get("stranger_6", 0)) < 1:
		notice = "Grace still remembers that you left her waiting. Speak with her and rebuild trust before accepting another referral."
	elif patient_transport_stage != 0:
		notice = "You already have a patient transport run in progress."
	else:
		patient_transport_stage = 1
		patient_transport_time_remaining = 0.0
		notice = "AMINA'S REFERRAL: Find Grace at her current location, then drive her to Old Town Hospital."
		npc_promises["stranger_6"] = {"status":"active","type":"patient_transport_offer","day":world_day,"detail":"Amina arranged a ride for Grace to Old Town Hospital."}
		save_game()
	hud_updated.emit()

func collect_patient_transport_payment() -> void:
	if patient_transport_stage != 4:
		return
	wallet += 700
	experience += 45
	patient_transport_runs_completed += 1
	patient_transport_stage = 0
	relationships["stranger_6"] = int(relationships.get("stranger_6", 0)) + 1
	relationships["stranger_2"] = int(relationships.get("stranger_2", 0)) + 1
	record_social_memory("stranger_2", "patient_transport_completed", "Grace arrived safely for her appointment.", "Amina: Grace made her appointment. Thank you for being dependable. I have another referral when you are ready.", {})
	if brad_pending_call.is_empty() and brad_network_job_stage == 0 and patient_transport_runs_completed == 1 and chapter > STORY.LAST_CHAPTER:
		brad_pending_call = {"type":"network_job","title":"a vehicle deal through Amina's new transport network","reward":5000,"day":world_day}
		record_social_memory("brad", "heard_about_amina_referral", "Amina's patient transport work introduced us to a new local client.", "Brad: I heard you handled Grace's hospital run. That network could lead to proper vehicle work. I've got a client for us.", {})
	_check_level_up()
	notice = "AMINA'S REFERRAL PAID: $700 received. Grace made her appointment. Completed runs: %d." % patient_transport_runs_completed
	save_game()
	hud_updated.emit()

func _attach_patient_passenger() -> bool:
	if is_instance_valid(patient_passenger_npc):
		return true
	var vehicle := get_tree().get_first_node_in_group("owned_player_vehicle") as Node3D
	if not is_instance_valid(vehicle):
		return false
	var passenger := _find_talkable_npc("stranger_6") as Node3D
	if not is_instance_valid(passenger):
		return false
	var current_driver: Variant = vehicle.get("driver")
	if current_driver != null and current_driver != player:
		return false
	if current_driver == null and vehicle.global_position.distance_to(passenger.global_position) > 8.0:
		return false
	patient_passenger_npc = passenger
	patient_passenger_collision_layer = passenger.collision_layer
	patient_passenger_collision_mask = passenger.collision_mask
	passenger.set_physics_process(false)
	passenger.set_process(false)
	passenger.collision_layer = 0
	passenger.collision_mask = 0
	passenger.reparent(vehicle, false)
	passenger.position = Vector3(0.48, 0.92, 0.12)
	passenger.rotation = Vector3.ZERO
	return true

func _release_patient_passenger(at_hospital: bool) -> void:
	if not is_instance_valid(patient_passenger_npc):
		return
	var passenger := patient_passenger_npc
	var scene_root := get_tree().current_scene
	passenger.reparent(scene_root, true)
	if at_hospital:
		passenger.global_position = patient_transport_destination + Vector3(1.6, 0.0, 0.0)
	passenger.collision_layer = patient_passenger_collision_layer
	passenger.collision_mask = patient_passenger_collision_mask
	passenger.set_process(true)
	passenger.set_physics_process(true)
	passenger.set("life_last_hour", -1)
	patient_passenger_npc = null

func _is_patient_transport_arrival_valid() -> bool:
	if patient_transport_stage != 3 or not is_instance_valid(player) or not is_instance_valid(patient_passenger_npc):
		return false
	var passenger_vehicle := patient_passenger_npc.get_parent()
	return is_instance_valid(passenger_vehicle) and player.get_parent() == passenger_vehicle and BuildingBlocks.reached(player, patient_transport_destination)

func accept_high_value_contract(contract_id: String, with_brad: bool = false) -> void:
	if not CONTRACT_CATALOG.has(contract_id):
		return
	if contract_stage != 0:
		notice = "Finish or let your current special contract expire first."
		return
	if with_brad and not brad_crew_ready:
		notice = "Call Brad, agree on a meeting point, then meet him there before accepting a team contract."
		hud_updated.emit()
		return
	var contract: Dictionary = CONTRACT_CATALOG[contract_id]
	active_contract_id = contract_id
	contract_stage = 1
	contract_is_team_job = with_brad
	contract_target = contract.target
	contract_time_remaining = float(contract.deadline)
	if with_brad:
		notice = "TEAM CONTRACT ACCEPTED: %s. Total $%d. Musty gets 60%%; Brad gets 40%%. Stay together." % [contract.name, contract.reward]
		var brad := get_tree().get_first_node_in_group("brad")
		if is_instance_valid(brad):
			brad.set("is_companion", true)
	else:
		notice = "SOLO CONTRACT ACCEPTED: %s. Full reward $%d is yours." % [contract.name, contract.reward]
	save_game()
	hud_updated.emit()

func collect_contract_payment() -> void:
	if contract_stage != 2 or not CONTRACT_CATALOG.has(active_contract_id):
		return
	var contract: Dictionary = CONTRACT_CATALOG[active_contract_id]
	var total_reward := int(contract.reward)
	var franklin_reward := total_reward
	if contract_is_team_job:
		franklin_reward = int(floor(float(total_reward) * 0.6))
		var brad_share := total_reward - franklin_reward
		brad_earnings += brad_share
		notice = "TEAM CONTRACT COMPLETE: Musty received $%d. Brad's $%d share has been credited to his earnings." % [franklin_reward, brad_share]
	else:
		notice = "SOLO CONTRACT COMPLETE: Musty received the full $%d reward." % franklin_reward
	receive_bank_payment(str(contract.name), franklin_reward, "Completed solo contract payment" if not contract_is_team_job else "Franklin's 60% team contract share")
	experience += 250 if total_reward >= 200000 else 100
	completed_jobs += 1
	_check_level_up()
	contract_stage = 0
	active_contract_id = ""
	contract_is_team_job = false
	brad_crew_ready = false
	brad_is_companion = false
	var brad := get_tree().get_first_node_in_group("brad")
	if is_instance_valid(brad):
		brad.set("is_companion", false)
	save_game()
	hud_updated.emit()

func call_brad_to_meeting(location_id: String) -> void:
	# The map's published entrance coordinates are authoritative. Brad walks
	# to the doorway, then enters the agreed bank/hospital interior.
	var locations := {
		"plaza": {"entrance": Vector3(0.0, 0.0, 0.0), "target": Vector3(0.0, 0.0, 0.0)},
		"bank": {"entrance": Vector3(70.0, 0.0, -45.0), "target": Vector3(74.0, 0.2, -45.0)},
		"hospital": {"entrance": Vector3(-70.0, 0.0, -45.0), "target": Vector3(-74.0, 0.2, -45.0)}
	}
	if not locations.has(location_id):
		return
	var meeting: Dictionary = locations[location_id]
	brad_meeting_entrance = meeting.entrance
	brad_meeting_target = meeting.target
	brad_meeting_active = true
	brad_meeting_arrived = false
	brad_crew_ready = false
	brad_is_companion = false
	var brad := get_tree().get_first_node_in_group("brad")
	if is_instance_valid(brad):
		if brad.has_method("set_meeting_route"):
			brad.call("set_meeting_route", brad_meeting_entrance, brad_meeting_target)
		else:
			brad.set("is_meeting", true)
			brad.set("meeting_target", brad_meeting_target)
		brad.set("is_companion", false)
		notice = "Brad is heading to %s. He will enter the venue and meet you inside." % str({"plaza":"Central Plaza","bank":"Infinity City Bank","hospital":"Old Town Hospital"}[location_id])
	else:
		notice = "Brad is unavailable right now. Try calling again when he is in the city."
		brad_meeting_active = false
	save_game()
	hud_updated.emit()

func brad_arrived_at_meeting() -> void:
	brad_meeting_active = false
	var brad := get_tree().get_first_node_in_group("brad")
	if is_instance_valid(brad):
		brad.set("is_meeting", false)
	brad_meeting_arrived = true
	notice = "BRAD: I'm here, Musty. Come meet me and we'll take the contract together."
	save_game()
	hud_updated.emit()

func meet_brad() -> void:
	if not brad_meeting_arrived:
		notice = "Brad hasn't arrived at the agreed meeting point yet."
		hud_updated.emit()
		return
	var brad := get_tree().get_first_node_in_group("brad")
	if not is_instance_valid(brad) or not is_instance_valid(player) or player.global_position.distance_to(brad.global_position) > 5.0:
		notice = "Walk up to Brad at the meeting point to confirm the meet-up."
		hud_updated.emit()
		return
	brad_crew_ready = true
	brad_is_companion = true
	brad_meeting_arrived = false
	brad.set("is_meeting", false)
	brad.set("is_companion", true)
	notice = "MEET-UP COMPLETE: Brad is on your crew. Open WORK and choose a team contract to split the earnings."
	save_game()
	hud_updated.emit()

## The "Meet Brad" step of his vehicle deal, confirmed face to face.
func meet_brad_for_deal() -> void:
	if brad_network_job_stage != 1:
		return
	brad_network_job_stage = 2
	brad_network_job_target = Vector3(61.0, 0.0, -15.0)
	notice = "Brad: Good, you made it. Now go and see the vehicle broker."
	save_game()
	hud_updated.emit()

func call_brad_for_backup() -> void:
	call_brad_to_meeting("plaza")

func _update_wanted_escape(delta: float) -> void:
	if wanted_level <= 0 or not is_instance_valid(player):
		return
	var safehouse_distance: float = player.global_position.distance_to(Vector3(48,0,48))
	var moving_fast: bool = false
	if player is CharacterBody3D:
		var body := player as CharacterBody3D
		moving_fast = Vector2(body.velocity.x, body.velocity.z).length() >= 5.0
	var escape_allowed: bool = wanted_level <= 3
	var sheltered: bool = safehouse_distance <= 9.0
	if escape_allowed and (sheltered or (moving_fast and not police_nearby)):
		safehouse_escape_seconds += delta
		if safehouse_escape_seconds >= 12.0:
			wanted_escape_timer += delta
			if wanted_escape_timer >= 8.0:
				wanted_level = maxi(0, wanted_level - 1)
				wanted_escape_timer = 0.0
				notice = "You lost the police. Wanted level reduced to %d." % wanted_level
				if wanted_level == 0:
					police_response_timer = 0.0
					safehouse_escape_seconds = 0.0
					notice = "You escaped. Your wanted level is clear."
				hud_updated.emit()
	else:
		safehouse_escape_seconds = 0.0
		wanted_escape_timer = 0.0
	if wanted_level >= 4:
		notice = "HIGH ALERT: %d stars. Police response is intense; escape will be difficult." % wanted_level

func report_crime(reason: String = "Public assault") -> void:
	if is_in_prison:
		return
	last_crime_reason = reason
	wanted_level = mini(5, wanted_level + 1)
	police_response_timer = 25.0 if wanted_level == 1 else 15.0
	police_nearby = true
	safehouse_escape_seconds = 0.0
	wanted_escape_timer = 0.0
	notice = "WANTED LEVEL %d: Police have been alerted. Evade the search or you will be arrested." % wanted_level
	hud_updated.emit()

func arrest_player() -> void:
	if is_in_prison:
		return
	is_in_prison = true
	drop_held()
	prison_seconds_left = PRISON_SENTENCE
	PrisonManager.assign_player()
	wanted_level = 0
	police_response_timer = 0.0
	police_nearby = false
	safehouse_escape_seconds = 0.0
	wanted_escape_timer = 0.0
	shift_active = false
	job_delivery_stage = 0
	# Whatever was being held at the moment of arrest must not keep you walking.
	if is_inside_tree():
		get_tree().call_group("mobile_movement_joystick", "release_all")
	for action in ["move_forward", "move_back", "move_left", "move_right", "sprint", "jump"]:
		if InputMap.has_action(action):
			Input.action_release(action)
	if is_instance_valid(player):
		player.global_position = PrisonComplex.cell_spawn(PrisonManager.player_cell)
		if player is CharacterBody3D:
			var player_body := player as CharacterBody3D
			player_body.velocity = Vector3.ZERO
	notice = "BUSTED: You were caught for %s. Your sentence is 20 minutes. Follow the officers' orders until release. %s" % [last_crime_reason if last_crime_reason != "" else "criminal activity", PrisonManager.activity_log[0]]
	save_game()
	hud_updated.emit()

func record_npc_arrest(npc: Node3D) -> void:
	if not is_instance_valid(npc):
		return
	var record := {
		"id": str(npc.get("npc_id")),
		"name": str(npc.get("npc_name")),
		"asset": str(npc.get("character_asset_id")),
		"position": npc.global_position,
		"days": 7,
		"bail_fee": randi_range(500, 1500)
	}
	for existing in npc_prisoners:
		if str(existing.get("id", "")) == str(record.id):
			return
	npc_prisoners.append(record)
	npc.remove_from_group("npc_wanted")
	npc.remove_from_group("talkable_npcs")
	npc.queue_free()
	notice = "%s was arrested and transferred to City Correctional Facility." % record.name
	save_game()
	hud_updated.emit()

func bail_and_recruit_prisoner(prisoner_id: String) -> void:
	if is_in_prison:
		notice = "You cannot recruit anyone while serving your own sentence."
		hud_updated.emit()
		return
	if not _is_near_store(Vector2(-80.0, 102.6)):
		notice = "Visit City Correctional Facility in person to arrange bail."
		hud_updated.emit()
		return
	if npc_crew.size() >= 3:
		notice = "Your crew is full. You can recruit up to three former inmates at a time."
		hud_updated.emit()
		return
	var prisoner_index := -1
	for i in range(npc_prisoners.size()):
		if str(npc_prisoners[i].get("id", "")) == prisoner_id:
			prisoner_index = i
			break
	if prisoner_index < 0:
		notice = "That inmate is no longer available for bail."
		hud_updated.emit()
		return
	var record: Dictionary = npc_prisoners[prisoner_index].duplicate(true)
	var fee := int(record.get("bail_fee", 750))
	if wallet < fee:
		notice = "%s's bail is $%d. You only have $%d cash. Withdraw cash at Infinity ATM first." % [str(record.get("name", "The inmate")), fee, wallet]
		hud_updated.emit()
		return
	wallet -= fee
	npc_prisoners.remove_at(prisoner_index)
	record.erase("days")
	record["position"] = PrisonComplex.RELEASE_POINT
	record["companion"] = true
	record["wage"] = 100
	record["recruited_day"] = world_day
	npc_crew.append(record.duplicate(true))
	npc_release_queue.append(record)
	notice = "BAIL PAID: %s was released for $%d and agreed to join your crew. They will follow you around the city." % [str(record.get("name", "Your new recruit")), fee]
	save_game()
	hud_updated.emit()

func _update_brad_independent_life() -> void:
	var profile: Dictionary = protagonist_profiles.get("brad", brad_profile)
	profile["cash"] = int(profile.get("cash", 1200)) + int(profile.get("daily_income", 950)) - int(profile.get("daily_expenses", 260))
	if int(profile.cash) > 2500:
		profile["bank"] = int(profile.get("bank", 18500)) + int(profile.cash) - 1500
		profile["cash"] = 1500
	profile["energy"] = clampi(int(profile.get("energy", 85)) + 12, 0, 100)
	profile["hunger"] = clampi(int(profile.get("hunger", 90)) - 18, 0, 100)
	profile["mood"] = clampi(int(profile.get("mood", 78)) + (2 if int(profile.get("relationship_trust", 65)) >= 60 else -2), 0, 100)
	brad_profile = profile.duplicate(true)
	protagonist_profiles["brad"] = brad_profile
	brad_call_cooldown_days -= 1
	if brad_pending_call.is_empty() and brad_call_cooldown_days <= 0 and chapter > STORY.LAST_CHAPTER:
		var roll := randi_range(0, 99)
		if roll < 42:
			brad_pending_call = {"type":"help","title":"an executive vehicle transfer","reward":45000,"target":Vector3(72.0,0.0,42.0),"day":world_day}
			brad_call_cooldown_days = 4
		elif roll < 72:
			brad_pending_call = {"type":"business","title":"an executive transport partnership","investment":25000,"reward":65000,"day":world_day}
			brad_call_cooldown_days = 5
		if not brad_pending_call.is_empty():
			notice = "INCOMING CALL • BRAD: %s. Open PHONE → CONTACTS to respond." % str(brad_pending_call.title)

func advance_world_day() -> void:
	world_day += 1
	if is_in_prison:
		days_without_food = 0
		health = mini(100, health + 2)
		hud_updated.emit()
	if active_protagonist_id == "franklin":
		_update_brad_independent_life()
	if not is_in_prison:
		days_without_food += 1
		hunger = maxi(0, hunger - 30)
		if days_without_food >= 3 and days_without_food < 7:
			health = maxi(1, health - 10)
			notice = "STARVATION WARNING: You have not eaten for %d days. Health is falling. Buy food and eat now." % days_without_food
		if days_without_food >= 7 and not starvation_hospital_trip:
			_start_starvation_hospital()
	if cash_debt > 0 and hospital_service_stage == 0 and not is_in_prison:
		hospital_debt_days_remaining = maxi(0, hospital_debt_days_remaining - 1)
		if hospital_debt_days_remaining == 0:
			hospital_service_stage = 1
			notice = "OLD TOWN HOSPITAL NOTICE: Your bill is overdue. Report for ward cleaning and supply errands to reduce your medical debt."
			hud_updated.emit()
	elif cash_debt <= 0:
		hospital_debt_days_remaining = 0
		hospital_service_stage = 0
	var daily_property_income: int = 0
	for property_id in owned_properties:
		if PROPERTY_CATALOG.has(property_id):
			daily_property_income += int(PROPERTY_CATALOG[property_id].get("income", 0))
	if daily_property_income > 0:
		receive_bank_payment("Property tenants", daily_property_income, "Rental income from owned properties")
	for i in range(npc_prisoners.size() - 1, -1, -1):
		var record: Dictionary = npc_prisoners[i]
		record["days"] = int(record.get("days", 7)) - 1
		if int(record.days) <= 0:
			npc_release_queue.append(record)
			npc_prisoners.remove_at(i)
		else:
			npc_prisoners[i] = record
	save_game()

# Takes a meal out of the bag and starts eating it.
func eat_food(item_id: String = "meal") -> void:
	if is_in_prison or hospital_recovery_timer > 0.0:
		return
	var count := int(inventory.get(item_id, 0))
	if count <= 0:
		set_notice("You have no food. Visit Riverside Market or Old Town Café to buy something to eat.")
		return
	if not hold(food_item(item_id)):
		return
	inventory[item_id] = count - 1
	if int(inventory[item_id]) <= 0:
		inventory.erase(item_id)
	start_eating()
	save_game()

func send_money_to_contact(contact_id: String, amount: int) -> void:
	var contact_names := {"brad":"Brad","maya":"Maya","stranger_1":"Daniel","stranger_2":"Amina","stranger_3":"David"}
	if not contact_names.has(contact_id) or amount <= 0:
		return
	if contact_id == active_protagonist_id:
		notice = "You cannot transfer money to your own account."
		hud_updated.emit()
		return
	if bank_balance < amount:
		notice = "Transfer declined. Your bank account does not have enough funds."
		hud_updated.emit()
		return
	bank_balance -= amount
	if contact_id == "brad":
		brad_profile["bank"] = int(brad_profile.get("bank", 0)) + amount
		protagonist_profiles["brad"] = brad_profile.duplicate(true)
	else:
		contact_account_balances[contact_id] = int(contact_account_balances.get(contact_id, 0)) + amount
	var recipient_name := str(contact_names[contact_id])
	var transaction := {"type":"sent","contact_id":contact_id,"contact":recipient_name,"amount":amount,"day":world_day,"reference":"IC-%d-%04d" % [world_day, randi_range(1000,9999)]}
	bank_transaction_history.push_front(transaction)
	if bank_transaction_history.size() > 30:
		bank_transaction_history.resize(30)
	_append_contact_message(contact_id, "You", "You sent $%d." % amount)
	_append_contact_message(contact_id, recipient_name, "I received your $%d transfer. Thank you." % amount)
	notice = "Transfer successful: $%d sent to %s. Your new bank balance is $%d." % [amount, recipient_name, bank_balance]
	save_game()
	hud_updated.emit()


func send_message_to_contact(contact_id: String, message_text: String) -> void:
	var contact_names := {"brad":"Brad","maya":"Maya","stranger_1":"Daniel","stranger_2":"Amina","stranger_3":"David"}
	var clean_message := message_text.strip_edges()
	if not contact_names.has(contact_id) or clean_message.is_empty() or contact_id == active_protagonist_id:
		return
	clean_message = clean_message.substr(0, 240)
	var recipient_name := str(contact_names[contact_id])
	_append_contact_message(contact_id, "You", clean_message)
	var reply := "Got your message. I'll get back to you when I can."
	var lower_message := clean_message.to_lower()
	if lower_message.contains("where") or lower_message.contains("meet"):
		reply = "Let's arrange a place to meet. I'll message you when I'm nearby."
	elif lower_message.contains("money") or lower_message.contains("transfer"):
		reply = "I can see your message. Check the money transfer in our chat if you sent one."
	elif lower_message.contains("how are") or lower_message.contains("hello") or lower_message.contains("hi"):
		reply = "I'm doing alright. Good to hear from you."
	_append_contact_message(contact_id, recipient_name, reply)
	notice = "Message sent to %s." % recipient_name
	save_game()
	hud_updated.emit()


func _append_contact_message(contact_id: String, sender: String, body: String) -> void:
	var thread: Array = message_threads.get(contact_id, [])
	thread.append({"sender":sender,"body":body,"day":world_day})
	if thread.size() > 40:
		thread.pop_front()
	message_threads[contact_id] = thread


func withdraw_cash(amount: int) -> void:
	if amount <= 0:
		return
	if not _is_near_store(Vector2(70.0, -45.0)) and not _is_near_store(Vector2(58.0, -30.0)):
		notice = "Use an ATM or visit Infinity City Bank to withdraw cash."
	elif bank_balance < amount:
		notice = "Insufficient bank balance. Available: $%d." % bank_balance
	else:
		bank_balance -= amount
		wallet += amount
		notice = "ATM withdrawal successful: $%d added to your cash wallet." % amount
	save_game()
	hud_updated.emit()

func pay_medical_debt(amount: int) -> void:
	if amount <= 0 or cash_debt <= 0:
		return
	var payment := mini(amount, cash_debt)
	if wallet + bank_balance < payment:
		notice = "You need more available money to repay this medical debt."
		hud_updated.emit()
		return
	var from_wallet := mini(wallet, payment)
	wallet -= from_wallet
	bank_balance -= payment - from_wallet
	cash_debt -= payment
	if cash_debt <= 0:
		hospital_debt_days_remaining = 0
		hospital_service_stage = 0
		notice = "Medical debt fully repaid. Hospital service requirement cancelled."
	else:
		notice = "Medical debt payment: $%d. Remaining debt: $%d." % [payment, cash_debt]
	save_game()
	hud_updated.emit()

func _start_starvation_hospital() -> void:
	if starvation_hospital_trip or is_in_prison:
		return
	starvation_hospital_trip = true
	hospital_bill_pending = 1500
	hospital_recovery_timer = 10.0
	pending_prison_after_hospital = false
	if is_instance_valid(player):
		player.set_physics_process(false)
		player.global_position = Vector3(-70.0, 0.2, -45.0)
		if player is CharacterBody3D:
			(player as CharacterBody3D).velocity = Vector3.ZERO
	notice = "EMERGENCY: Severe starvation. Musty has been admitted to Old Town Hospital."
	save_game()
	hud_updated.emit()

func _settle_starvation_hospital_bill() -> void:
	var bill := hospital_bill_pending
	var previous_debt := cash_debt
	var available := wallet + bank_balance
	var paid_now := mini(available, bill)
	var from_wallet := mini(wallet, paid_now)
	wallet -= from_wallet
	bank_balance -= paid_now - from_wallet
	cash_debt += bill - paid_now
	if cash_debt > previous_debt and previous_debt == 0:
		hospital_debt_days_remaining = 3
		hospital_service_stage = 0
	hospital_bill_pending = 0
	if cash_debt > 0:
		notice = "Hospital treatment complete. Health restored to full. $%d added to medical debt." % (bill - paid_now)
	else:
		notice = "Hospital treatment complete. Full health restored. Medical bill of $%d paid." % bill

func take_released_npcs() -> Array[Dictionary]:
	var released := npc_release_queue.duplicate(true)
	npc_release_queue.clear()
	return released

func _finish_hospital_recovery() -> void:
	hospital_recovery_timer = 0.0
	if is_instance_valid(player):
		player.set_physics_process(true)
	if starvation_hospital_trip:
		health = 100
		hunger = 100
		days_without_food = 0
		starvation_hospital_trip = false
		energy = 100
		_settle_starvation_hospital_bill()
		if is_instance_valid(player):
			player.global_position = Vector3(-70.0, 0.2, -45.0)
		save_game()
		hud_updated.emit()
		return
	health = 35
	if pending_prison_after_hospital:
		pending_prison_after_hospital = false
		if is_instance_valid(player):
			player.global_position = PrisonComplex.RELEASE_POINT
		arrest_player()
	else:
		if is_instance_valid(player):
			player.global_position = Vector3(-70.0, 0.2, -45.0)
		notice = "WASTED: You recovered at Old Town Hospital. You were not wanted, so you are free."
		save_game()
		hud_updated.emit()

func serve_prison_day() -> void:
	# Kept for compatibility with older UI references; never advances time instantly.
	if is_in_prison:
		notice = "Your sentence runs on real time: %s left." % prison_time_text()
	else:
		notice = "You are not serving a prison sentence."
	hud_updated.emit()

func prison_time_text() -> String:
	var seconds := int(ceil(prison_seconds_left))
	return "%d:%02d" % [seconds / 60, seconds % 60]

## Fighting inside costs five more minutes, counted once per scuffle.
func punish_prison_fight(opponent: String) -> void:
	if not is_in_prison or Time.get_ticks_msec() < _fight_penalty_ready_at:
		return
	_fight_penalty_ready_at = Time.get_ticks_msec() + 30000
	prison_seconds_left += PRISON_FIGHT_PENALTY
	mood = maxi(0, mood - 5)
	set_notice("FIGHTING: 5 minutes added for attacking %s. %s left to serve." % [opponent, prison_time_text()])
	save_game()

func _update_sentence(delta: float) -> void:
	if not is_in_prison:
		return
	prison_seconds_left -= delta
	_prison_save_timer += delta
	if prison_seconds_left <= 0.0:
		release_from_prison()
	elif _prison_save_timer > 20.0:
		_prison_save_timer = 0.0
		save_game()

func release_from_prison() -> void:
	drop_held()
	is_in_prison = false
	prison_seconds_left = 0.0
	PrisonManager.release_player()
	last_crime_reason = ""
	if is_instance_valid(player):
		player.global_position = PrisonComplex.RELEASE_POINT
		if player is CharacterBody3D:
			var player_body := player as CharacterBody3D
			player_body.velocity = Vector3.ZERO
	notice = "RELEASED: Your sentence is complete. You are free to return to city life."
	save_game()
	hud_updated.emit()

func apply_player_bullet_damage(damage: int = 5) -> void:
	if is_in_prison or hospital_recovery_timer > 0.0:
		return
	health = maxi(0, health - damage)
	if health <= 0:
		pending_prison_after_hospital = wanted_level > 0
		hospital_recovery_timer = 8.0
		if is_instance_valid(player):
			player.set_physics_process(false)
			player.global_position = Vector3(-70.0, 0.2, -45.0)
			if player is CharacterBody3D:
				(player as CharacterBody3D).velocity = Vector3.ZERO
		notice = "WASTED: You were taken to Old Town Hospital. Medical recovery in progress."
	else:
		notice = "You were hit. Health: %d%%" % health
	save_game()
	hud_updated.emit()

func set_notice(value: String) -> void:
	notice = value
	hud_updated.emit()

func save_game() -> void:
	_capture_active_protagonist_profile()
	var config := ConfigFile.new()
	config.set_value("player", "wallet", wallet)
	config.set_value("protagonists", "active_id", active_protagonist_id)
	config.set_value("protagonists", "profiles", protagonist_profiles)
	config.set_value("protagonists", "brad_pending_call", brad_pending_call)
	config.set_value("protagonists", "brad_call_cooldown_days", brad_call_cooldown_days)
	config.set_value("player", "bank_balance", bank_balance)
	config.set_value("player", "cash_debt", cash_debt)
	config.set_value("player", "hunger", hunger)
	config.set_value("player", "days_without_food", days_without_food)
	config.set_value("player", "starvation_hospital_trip", starvation_hospital_trip)
	config.set_value("player", "hospital_bill_pending", hospital_bill_pending)
	config.set_value("player", "hospital_debt_days_remaining", hospital_debt_days_remaining)
	config.set_value("player", "hospital_service_stage", hospital_service_stage)
	config.set_value("banking", "notifications", bank_notifications)
	config.set_value("banking", "contact_accounts", contact_account_balances)
	config.set_value("banking", "transactions", bank_transaction_history)
	config.set_value("social", "message_threads", message_threads)
	config.set_value("banking", "request_offer", money_request_offer)
	config.set_value("banking", "favour_active", money_favour_active)
	config.set_value("banking", "favour_target", money_favour_target)
	config.set_value("banking", "favour_amount", money_favour_amount)
	config.set_value("banking", "favour_contact", money_favour_contact)
	config.set_value("banking", "favour_time", money_favour_time_remaining)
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
	config.set_value("social", "memories", social_memories)
	config.set_value("social", "npc_promises", npc_promises)
	config.set_value("social", "event_completed_day", social_event_completed_day)
	config.set_value("social", "relationship_status", relationship_status)
	config.set_value("social", "family_members", family_members)
	config.set_value("inventory", "items", inventory)
	config.set_value("inventory", "weapons", weapon_inventory)
	config.set_value("inventory", "equipped_weapon", equipped_weapon_id)
	config.set_value("inventory", "ammo_loaded", ammo_loaded)
	config.set_value("inventory", "ammo_reserve", ammo_reserve)
	config.set_value("vehicles", "owned", owned_vehicles)
	config.set_value("vehicles", "damage_profiles", vehicle_damage_profiles)
	config.set_value("vehicles", "damage_profiles", vehicle_damage_profiles)
	config.set_value("property", "owned", owned_properties)
	config.set_value("contracts", "active_id", active_contract_id)
	config.set_value("contracts", "stage", contract_stage)
	config.set_value("contracts", "time_remaining", contract_time_remaining)
	config.set_value("contracts", "target", contract_target)
	config.set_value("social", "brad_is_companion", brad_is_companion)
	config.set_value("social", "brad_meeting_active", brad_meeting_active)
	config.set_value("social", "brad_meeting_arrived", brad_meeting_arrived)
	config.set_value("social", "brad_crew_ready", brad_crew_ready)
	config.set_value("social", "brad_meeting_target", brad_meeting_target)
	config.set_value("social", "brad_earnings", brad_earnings)
	config.set_value("contracts", "is_team_job", contract_is_team_job)
	config.set_value("vehicles", "active", active_vehicle_id)
	config.set_value("vehicles", "locked", car_is_locked)
	config.set_value("vehicles", "parked", car_is_parked)
	saving.emit()
	config.set_value("vehicles", "spot", car_spot)
	config.set_value("vehicles", "theft_timer", car_theft_timer)
	config.set_value("player", "energy", energy)
	config.set_value("player", "mood", mood)
	config.set_value("progress", "story_chapter", story_chapter)
	config.set_value("progress", "story_stage", story_stage)
	config.set_value("progress", "hospital_visits", hospital_visits)
	config.set_value("progress", "mission_deadlines_missed", mission_deadlines_missed)
	config.set_value("progress", "mission_time_remaining", mission_time_remaining)
	config.set_value("progress", "mission_penalty", mission_penalty)
	config.set_value("progress", "side_mission_stage", side_mission_stage)
	config.set_value("progress", "side_mission_time_remaining", side_mission_time_remaining)
	config.set_value("progress", "side_mission_penalty", side_mission_penalty)
	config.set_value("progress", "friend_mission_stage", friend_mission_stage)
	config.set_value("progress", "friend_mission_target", friend_mission_target)
	config.set_value("progress", "patient_transport_stage", patient_transport_stage)
	config.set_value("progress", "patient_transport_time_remaining", patient_transport_time_remaining)
	config.set_value("progress", "patient_transport_runs_completed", patient_transport_runs_completed)
	config.set_value("progress", "brad_network_job_stage", brad_network_job_stage)
	config.set_value("progress", "brad_network_job_time_remaining", brad_network_job_time_remaining)
	config.set_value("progress", "brad_network_job_target", brad_network_job_target)
	config.set_value("justice", "is_in_prison", is_in_prison)
	config.set_value("people", "memory", npc_memory)
	config.set_value("people", "feelings", npc_feelings)
	config.set_value("garage", "paint", vehicle_paint)
	config.set_value("garage", "free_respray", free_respray)
	config.set_value("people", "treated_on", treated_on)
	config.set_value("work", "jobs_done", jobs_done)
	config.set_value("justice", "prison_seconds_left", prison_seconds_left)
	config.set_value("justice", "game_hour", game_hour)
	config.set_value("justice", "game_minute", game_minute)
	config.set_value("justice", "world_day", world_day)
	config.set_value("justice", "wanted_level", wanted_level)
	config.set_value("justice", "police_response_timer", police_response_timer)
	config.set_value("justice", "last_crime_reason", last_crime_reason)
	config.set_value("justice", "hospital_recovery_timer", hospital_recovery_timer)
	config.set_value("justice", "pending_prison_after_hospital", pending_prison_after_hospital)
	config.set_value("justice", "npc_prisoners", npc_prisoners)
	config.set_value("justice", "npc_release_queue", npc_release_queue)
	config.set_value("justice", "npc_crew", npc_crew)
	config.set_value("prison", "state", PrisonManager.to_dict())
	config.set_value("world", "collected_tokens", collected_tokens)
	config.set_value("gigs", "courier", [courier_stage, courier_pickup_id, courier_dropoff_id, courier_time_remaining, courier_pay, courier_streak])
	config.set_value("gigs", "completed", gigs_completed)
	config.set_value("gigs", "taxi_rides", taxi_rides)
	config.set_value("world", "discovered_places", discovered_places)
	config.set_value("world", "discovery_complete", discovery_complete)
	config.set_value("settings", "values", settings)
	config.set_value("story", "chapter", chapter)
	config.set_value("story", "flags", story_flags)
	config.set_value("meta", "version", SAVE_VERSION)
	# A load for a job is not kept: the job starts again after a restart.
	config.set_value("items", "held", {} if str(held_item.get("kind", "")) == "cargo" else held_item)
	config.set_value("items", "meal_collected", meal_collected)
	if _save_is_good and FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(SAVE_PATH, SAVE_BACKUP)
	var error := config.save(SAVE_PATH)
	if error == OK:
		_save_is_good = true
	if error != OK:
		push_warning("Could not save game. Error code: %d" % error)

func slot_info(slot: int) -> Dictionary:
	var path := SLOT_PATH % slot
	if not FileAccess.file_exists(path):
		return {}
	var config := ConfigFile.new()
	if config.load(path) != OK or not config.has_section("slot"):
		return {"damaged": true}
	return {
		"saved_at": str(config.get_value("slot", "saved_at", "")),
		"chapter": int(config.get_value("story", "chapter", 1)),
		"day": int(config.get_value("justice", "world_day", 1)),
		"money": int(config.get_value("player", "wallet", 0)) + int(config.get_value("player", "bank_balance", 0)),
		"prison": bool(config.get_value("justice", "is_in_prison", false)),
	}


## Copies the game as it stands into one of the slots.
func save_slot(slot: int, position: Variant = null) -> bool:
	if slot < 1 or slot > SLOT_COUNT:
		return false
	save_game()
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return false
	config.set_value("slot", "saved_at", Time.get_datetime_string_from_system(false, true).left(16))
	if position is Vector3:
		config.set_value("slot", "position", position)
	# Written beside the old one first, so a closed app cannot leave half a save.
	var temporary := SLOT_PATH % slot + ".tmp"
	if config.save(temporary) != OK:
		return false
	return DirAccess.rename_absolute(temporary, SLOT_PATH % slot) == OK


func delete_slot(slot: int) -> bool:
	var path := SLOT_PATH % slot
	return FileAccess.file_exists(path) and DirAccess.remove_absolute(path) == OK


## Makes a slot the running game. The city has to be rebuilt afterwards.
func load_slot(slot: int) -> bool:
	var config := ConfigFile.new()
	if not FileAccess.file_exists(SLOT_PATH % slot) or config.load(SLOT_PATH % slot) != OK or not config.has_section("slot"):
		return false
	if DirAccess.copy_absolute(SLOT_PATH % slot, SAVE_PATH) != OK:
		return false
	_start_over()
	if not is_in_prison:
		resume_position = config.get_value("slot", "position", null)
	return true


## Back to the first scene. The slots are left alone.
func new_game() -> void:
	for path in [SAVE_PATH, SAVE_BACKUP]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	_start_over()
	save_game()


# Every value goes back to what a fresh install has, then the save on disk is
# read over it. Phone settings belong to the player, not to a save.
func _start_over() -> void:
	var kept_settings := settings.duplicate()
	# The city on screen belongs to the old game; it must not write into this one.
	for connection in saving.get_connections():
		saving.disconnect(connection.callable)
	var fresh: Node = get_script().new()
	for property in get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not property.name in ["light_mode", "settings"]:
			set(property.name, fresh.get(property.name))
	fresh.free()
	load_game()
	_ensure_protagonist_profiles()
	_apply_active_protagonist_profile()
	settings = kept_settings
	apply_volume()


## Takes the running city down and builds it again from the current state.
func restart_city() -> void:
	var tree := get_tree()
	tree.paused = false
	AudioManager.set_interior_audio(false)
	var old := tree.current_scene
	tree.current_scene = null
	if is_instance_valid(old):
		old.queue_free()
	var boot: Node = load("res://scenes/boot.tscn").instantiate()
	boot.set("restart", true)
	tree.root.add_child(boot)


func load_game() -> void:
	PrisonManager.reset()
	var config := ConfigFile.new()
	# No save means a new game; the backup only stands in for a damaged one.
	if not FileAccess.file_exists(SAVE_PATH):
		return
	_save_is_good = config.load(SAVE_PATH) == OK
	if not _save_is_good:
		config = ConfigFile.new()
		if config.load(SAVE_BACKUP) != OK:
			return
		push_warning("The save was damaged. Loaded the backup copy.")
	if int(config.get_value("meta", "version", 1)) < SAVE_VERSION and _save_is_good and not FileAccess.file_exists(SAVE_OLD):
		DirAccess.copy_absolute(SAVE_PATH, SAVE_OLD)
	held_item = config.get_value("items", "held", {})
	eating_time = 0.0
	meal_collected = str(config.get_value("items", "meal_collected", ""))
	var courier: Array = config.get_value("gigs", "courier", [])
	if courier.size() == 6:
		courier_stage = int(courier[0])
		courier_pickup_id = str(courier[1])
		courier_dropoff_id = str(courier[2])
		courier_time_remaining = float(courier[3])
		courier_pay = int(courier[4])
		courier_streak = int(courier[5])
	gigs_completed = int(config.get_value("gigs", "completed", 0))
	taxi_rides = int(config.get_value("gigs", "taxi_rides", 0))
	discovered_places = config.get_value("world", "discovered_places", [])
	discovery_complete = bool(config.get_value("world", "discovery_complete", false))
	settings.merge(config.get_value("settings", "values", {}), true)
	apply_volume()
	wallet = int(config.get_value("player", "wallet", wallet))
	bank_balance = int(config.get_value("player", "bank_balance", bank_balance))
	cash_debt = int(config.get_value("player", "cash_debt", cash_debt))
	hunger = int(config.get_value("player", "hunger", hunger))
	days_without_food = int(config.get_value("player", "days_without_food", days_without_food))
	starvation_hospital_trip = bool(config.get_value("player", "starvation_hospital_trip", starvation_hospital_trip))
	hospital_bill_pending = int(config.get_value("player", "hospital_bill_pending", hospital_bill_pending))
	hospital_debt_days_remaining = int(config.get_value("player", "hospital_debt_days_remaining", hospital_debt_days_remaining))
	hospital_service_stage = int(config.get_value("player", "hospital_service_stage", hospital_service_stage))
	if cash_debt > 0 and hospital_debt_days_remaining <= 0 and hospital_service_stage == 0:
		hospital_debt_days_remaining = 3
	bank_notifications = config.get_value("banking", "notifications", bank_notifications)
	contact_account_balances = config.get_value("banking", "contact_accounts", contact_account_balances)
	bank_transaction_history = config.get_value("banking", "transactions", bank_transaction_history)
	message_threads = config.get_value("social", "message_threads", message_threads)
	money_request_offer = config.get_value("banking", "request_offer", money_request_offer)
	money_favour_active = bool(config.get_value("banking", "favour_active", money_favour_active))
	money_favour_target = config.get_value("banking", "favour_target", money_favour_target)
	money_favour_amount = int(config.get_value("banking", "favour_amount", money_favour_amount))
	money_favour_contact = str(config.get_value("banking", "favour_contact", money_favour_contact))
	money_favour_time_remaining = float(config.get_value("banking", "favour_time", money_favour_time_remaining))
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
	social_memories = config.get_value("social", "memories", social_memories)
	npc_promises = config.get_value("social", "npc_promises", npc_promises)
	social_event_completed_day = int(config.get_value("social", "event_completed_day", social_event_completed_day))
	relationship_status = config.get_value("social", "relationship_status", relationship_status)
	var saved_family_members: Variant = config.get_value("social", "family_members", family_members)
	family_members.clear()
	if saved_family_members is Array:
		for family_member in saved_family_members:
			family_members.append(str(family_member))
	inventory = config.get_value("inventory", "items", inventory)
	weapon_inventory = config.get_value("inventory", "weapons", weapon_inventory)
	equipped_weapon_id = str(config.get_value("inventory", "equipped_weapon", equipped_weapon_id))
	ammo_loaded = config.get_value("inventory", "ammo_loaded", ammo_loaded)
	ammo_reserve = config.get_value("inventory", "ammo_reserve", ammo_reserve)
	var saved_vehicles: Variant = config.get_value("vehicles", "owned", owned_vehicles)
	owned_vehicles.clear()
	if saved_vehicles is Array:
		for vehicle_id in saved_vehicles:
			owned_vehicles.append(str(vehicle_id))
	vehicle_damage_profiles = config.get_value("vehicles", "damage_profiles", vehicle_damage_profiles)
	vehicle_damage_profiles = config.get_value("vehicles", "damage_profiles", vehicle_damage_profiles)
	var saved_properties: Variant = config.get_value("property", "owned", owned_properties)
	owned_properties.clear()
	if saved_properties is Array:
		for property_id in saved_properties:
			owned_properties.append(str(property_id))
	active_contract_id = str(config.get_value("contracts", "active_id", active_contract_id))
	contract_stage = int(config.get_value("contracts", "stage", contract_stage))
	contract_time_remaining = float(config.get_value("contracts", "time_remaining", contract_time_remaining))
	contract_target = config.get_value("contracts", "target", contract_target)
	brad_is_companion = bool(config.get_value("social", "brad_is_companion", brad_is_companion))
	brad_meeting_active = bool(config.get_value("social", "brad_meeting_active", brad_meeting_active))
	brad_meeting_arrived = bool(config.get_value("social", "brad_meeting_arrived", brad_meeting_arrived))
	brad_crew_ready = bool(config.get_value("social", "brad_crew_ready", brad_crew_ready))
	brad_meeting_target = config.get_value("social", "brad_meeting_target", brad_meeting_target)
	brad_earnings = int(config.get_value("social", "brad_earnings", brad_earnings))
	contract_is_team_job = bool(config.get_value("contracts", "is_team_job", contract_is_team_job))
	active_vehicle_id = str(config.get_value("vehicles", "active", active_vehicle_id))
	car_is_locked = bool(config.get_value("vehicles", "locked", car_is_locked))
	car_spot = config.get_value("vehicles", "spot", [])
	car_is_parked = bool(config.get_value("vehicles", "parked", car_is_parked))
	car_theft_timer = float(config.get_value("vehicles", "theft_timer", car_theft_timer))
	energy = int(config.get_value("player", "energy", energy))
	mood = int(config.get_value("player", "mood", mood))
	story_chapter = int(config.get_value("progress", "story_chapter", story_chapter))
	story_stage = int(config.get_value("progress", "story_stage", story_stage))
	hospital_visits = int(config.get_value("progress", "hospital_visits", hospital_visits))
	mission_deadlines_missed = int(config.get_value("progress", "mission_deadlines_missed", mission_deadlines_missed))
	mission_time_remaining = float(config.get_value("progress", "mission_time_remaining", mission_time_remaining))
	mission_penalty = bool(config.get_value("progress", "mission_penalty", mission_penalty))
	side_mission_stage = int(config.get_value("progress", "side_mission_stage", side_mission_stage))
	side_mission_time_remaining = float(config.get_value("progress", "side_mission_time_remaining", side_mission_time_remaining))
	side_mission_penalty = bool(config.get_value("progress", "side_mission_penalty", side_mission_penalty))
	friend_mission_stage = int(config.get_value("progress", "friend_mission_stage", friend_mission_stage))
	friend_mission_target = config.get_value("progress", "friend_mission_target", friend_mission_target)
	patient_transport_stage = int(config.get_value("progress", "patient_transport_stage", patient_transport_stage))
	patient_transport_time_remaining = float(config.get_value("progress", "patient_transport_time_remaining", patient_transport_time_remaining))
	patient_transport_runs_completed = int(config.get_value("progress", "patient_transport_runs_completed", patient_transport_runs_completed))
	brad_network_job_stage = int(config.get_value("progress", "brad_network_job_stage", brad_network_job_stage))
	brad_network_job_time_remaining = float(config.get_value("progress", "brad_network_job_time_remaining", brad_network_job_time_remaining))
	brad_network_job_target = config.get_value("progress", "brad_network_job_target", brad_network_job_target)
	is_in_prison = bool(config.get_value("justice", "is_in_prison", is_in_prison))
	npc_memory = config.get_value("people", "memory", {})
	npc_feelings = config.get_value("people", "feelings", {})
	vehicle_paint = config.get_value("garage", "paint", {})
	free_respray = str(config.get_value("garage", "free_respray", ""))
	treated_on = config.get_value("people", "treated_on", {})
	jobs_done = config.get_value("work", "jobs_done", {})
	prison_seconds_left = float(config.get_value("justice", "prison_seconds_left", PRISON_SENTENCE if is_in_prison else 0.0))
	game_hour = int(config.get_value("justice", "game_hour", game_hour))
	game_minute = int(config.get_value("justice", "game_minute", game_minute))
	world_day = int(config.get_value("justice", "world_day", world_day))
	wanted_level = int(config.get_value("justice", "wanted_level", wanted_level))
	police_response_timer = float(config.get_value("justice", "police_response_timer", police_response_timer))
	last_crime_reason = str(config.get_value("justice", "last_crime_reason", last_crime_reason))
	hospital_recovery_timer = float(config.get_value("justice", "hospital_recovery_timer", hospital_recovery_timer))
	pending_prison_after_hospital = bool(config.get_value("justice", "pending_prison_after_hospital", pending_prison_after_hospital))
	collected_tokens = config.get_value("world", "collected_tokens", collected_tokens)
	npc_prisoners = config.get_value("justice", "npc_prisoners", npc_prisoners)
	npc_release_queue = config.get_value("justice", "npc_release_queue", npc_release_queue)
	npc_crew = config.get_value("justice", "npc_crew", npc_crew)
	PrisonManager.from_dict(config.get_value("prison", "state", {}))
	if is_in_prison:
		PrisonManager.ensure_player_cell()
	else:
		PrisonManager.player_cell = PrisonManager.NO_CELL
	active_protagonist_id = str(config.get_value("protagonists", "active_id", active_protagonist_id))
	protagonist_profiles = config.get_value("protagonists", "profiles", protagonist_profiles)
	brad_pending_call = config.get_value("protagonists", "brad_pending_call", brad_pending_call)
	brad_call_cooldown_days = int(config.get_value("protagonists", "brad_call_cooldown_days", brad_call_cooldown_days))
	if active_protagonist_id not in ["franklin","brad"]:
		active_protagonist_id = "franklin"
	_restore_interrupted_patient_transport()
	_restore_story(config)


func _restore_interrupted_patient_transport() -> void:
	if patient_transport_stage != 3:
		return
	# Passenger nodes are scene objects and cannot survive a save/load cycle.
	# Resume at Grace's pickup instead of charging the player for an interrupted trip.
	patient_transport_stage = 2
	patient_transport_time_remaining = 0.0
	patient_passenger_npc = null
	notice = "Your hospital trip was interrupted. Grace is waiting at her last pickup point; meet her again to continue."


func record_social_memory(npc_id: String, interaction: String, player_line: String = "", npc_reply: String = "", life_snapshot: Dictionary = {}) -> void:
	if npc_id.is_empty():
		return
	var memories: Array = social_memories.get(npc_id, [])
	var entry := {"day":world_day,"hour":game_hour,"type":interaction,"mission":mission_stage,"relationship":int(relationships.get(npc_id, 0)),"status":str(relationship_status.get(npc_id, ""))}
	if not player_line.is_empty():
		entry["player_line"] = player_line
	if not npc_reply.is_empty():
		entry["npc_reply"] = npc_reply
	if not life_snapshot.is_empty():
		entry["life"] = life_snapshot.duplicate(true)
	var promise: Dictionary = npc_promises.get(npc_id, {})
	if not promise.is_empty():
		entry["promise_status"] = str(promise.get("status", ""))
		entry["promise_detail"] = str(promise.get("detail", ""))
	memories.append(entry)
	while memories.size() > 36:
		memories.pop_front()
	social_memories[npc_id] = memories
	save_game()


func _find_talkable_npc(npc_id: String) -> Node3D:
	for candidate in get_tree().get_nodes_in_group("talkable_npcs"):
		if is_instance_valid(candidate) and str(candidate.get("npc_id")) == npc_id:
			return candidate as Node3D
	return null


func _get_last_dialogue_topic(npc_id: String) -> String:
	var memories: Array = social_memories.get(npc_id, [])
	for index in range(memories.size() - 1, -1, -1):
		var memory: Dictionary = memories[index]
		var memory_type := str(memory.get("type", ""))
		if memory_type.begins_with("dialogue_"):
			var separator := memory_type.find(": ")
			var topic := memory_type.substr(9, separator - 9) if separator >= 0 else memory_type.substr(9)
			return topic.replace("_", " ").strip_edges()
	return ""


func _get_last_npc_reply(npc_id: String) -> String:
	var memories: Array = social_memories.get(npc_id, [])
	for index in range(memories.size() - 1, -1, -1):
		var memory: Dictionary = memories[index]
		var saved_reply := str(memory.get("npc_reply", ""))
		if not saved_reply.is_empty():
			return saved_reply
	return ""

func get_social_memory_summary(npc_id: String) -> String:
	var memories: Array = social_memories.get(npc_id, [])
	var friendship := str(relationship_status.get(npc_id, "acquaintance"))
	var promise: Dictionary = npc_promises.get(npc_id, {})
	if memories.is_empty():
		if str(promise.get("status", "")) == "broken":
			return "We have only just met, but there is a broken promise between you: %s. Trust has been affected." % str(promise.get("detail", "you did not follow through"))
		return "We have only just met, so there is not much history between us yet."
	var latest: Dictionary = memories.back()
	var promise_text := ""
	if not promise.is_empty():
		var promise_status := str(promise.get("status", ""))
		if promise_status in ["open", "active"]:
			promise_text = " There is still an unfinished promise: %s." % str(promise.get("detail", "you said you would help"))
		elif promise_status == "completed":
			promise_text = " You kept your promise: %s." % str(promise.get("detail", "you helped them"))
		elif promise_status == "broken":
			promise_text = " There is a broken promise between you: %s. Trust has been affected." % str(promise.get("detail", "you did not follow through"))
	var last_reply := _get_last_npc_reply(npc_id)
	var reply_text := " I last told you: %s." % last_reply if not last_reply.is_empty() else ""
	return "%d shared moment(s) so far. We are %s. Our last interaction was %s on day %d.%s%s" % [memories.size(), friendship.to_lower(), str(latest.get("type","conversation")).replace("_"," "), int(latest.get("day",world_day)), promise_text, reply_text]

func attend_social_event() -> void:
	if social_event_completed_day == world_day:
		return
	social_event_completed_day = world_day
	mood = mini(100, mood + 10)
	energy = maxi(0, energy - 5)
	var nearest_id := ""
	var nearest_distance := 14.0
	if is_instance_valid(player):
		for candidate in get_tree().get_nodes_in_group("talkable_npcs"):
			if not is_instance_valid(candidate) or not candidate.has_method("get_life_summary"):
				continue
			var distance := player.global_position.distance_to(candidate.global_position)
			if distance < nearest_distance:
				nearest_distance = distance
				nearest_id = str(candidate.get("npc_id"))
	if not nearest_id.is_empty():
		relationships[nearest_id] = int(relationships.get(nearest_id, 0)) + 3
		record_social_memory(nearest_id, "riverside_community_event")
	notice = "You joined the Riverside community gathering. Mood improved and you made time for the people around you."
	hud_updated.emit()
	save_game()

func expire_daily_social_event() -> void:
	if social_event_completed_day != world_day and game_hour >= 22:
		notice = "The Riverside community gathering has ended for today. Another event will take place tomorrow."
		hud_updated.emit()

func get_vehicle_damage_profile(vehicle_id: String) -> Dictionary:
	var profile: Dictionary = vehicle_damage_profiles.get(vehicle_id, {})
	return profile.duplicate(true)


func set_vehicle_damage_profile(vehicle_id: String, profile: Dictionary) -> void:
	if vehicle_id.is_empty():
		return
	vehicle_damage_profiles[vehicle_id] = profile.duplicate(true)
	save_game()
	hud_updated.emit()


func clear_vehicle_damage_profile(vehicle_id: String) -> void:
	if vehicle_id.is_empty():
		return
	vehicle_damage_profiles.erase(vehicle_id)
	save_game()
	hud_updated.emit()


# --- City gigs, exploration and settings ---------------------------------

func _place_list() -> Array:
	var places: Array = []
	for location in load("res://scripts/map_view.gd").LOCATIONS:
		if not str(location.get("building_type", "")) in ["taxi", "job"]:
			places.append(location)
	return places

func start_courier_gig() -> bool:
	if is_in_prison or courier_stage > 0:
		return false
	var places := _place_list()
	places.shuffle()
	var pickup: Dictionary = places[0]
	var dropoff: Dictionary = places[1]
	for candidate in places.slice(1):
		if (candidate.position as Vector2).distance_to(pickup.position) > 60.0:
			dropoff = candidate
			break
	var distance: float = (pickup.position as Vector2).distance_to(dropoff.position)
	courier_stage = 1
	courier_pickup_id = str(pickup.id)
	courier_dropoff_id = str(dropoff.id)
	courier_pay = roundi((60.0 + distance * 1.5) * (1.0 + 0.1 * mini(courier_streak, 5)))
	courier_time_remaining = distance / 4.0 + 90.0
	set_notice("COURIER GIG: collect a parcel at %s, deliver it to %s. Pay $%d." % [pickup.name, dropoff.name, courier_pay])
	save_game()
	return true

func cancel_courier_gig(reason: String = "Courier gig cancelled.") -> void:
	if courier_stage == 0:
		return
	courier_stage = 0
	courier_streak = 0
	courier_time_remaining = 0.0
	set_notice(reason)
	save_game()

func _update_courier(delta: float) -> void:
	if courier_stage == 0:
		return
	if is_in_prison:
		cancel_courier_gig("Your courier gig was cancelled when you were arrested.")
		return
	courier_time_remaining -= delta
	if courier_time_remaining <= 0.0:
		cancel_courier_gig("Courier gig expired. The sender found someone else.")
		return

func _update_discovery(delta: float) -> void:
	_discovery_timer -= delta
	if _discovery_timer > 0.0 or is_in_prison or not is_instance_valid(player):
		return
	_discovery_timer = 0.5
	var here := Vector2(player.global_position.x, player.global_position.z)
	var places := _place_list()
	for location in places:
		var id := str(location.id)
		if id in discovered_places or here.distance_to(location.position) > 7.0:
			continue
		discovered_places.append(id)
		wallet += 25
		experience += 10
		_check_level_up()
		set_notice("DISCOVERED: %s  (+$25)  %d/%d places" % [location.name, discovered_places.size(), places.size()])
		if not discovery_complete and discovered_places.size() >= places.size():
			discovery_complete = true
			wallet += 1000
			set_notice("CITY EXPLORER: you have visited every place. +$1000")
		save_game()
		return

func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	if key == "volume":
		apply_volume()
	save_game()
	hud_updated.emit()

func apply_volume() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, float(settings.volume))))

func hurt_player(amount: int, attacker_name: String) -> void:
	# Street scuffles bruise but never knock the player out.
	health = maxi(20, health - amount)
	set_notice("%s is hitting back! Health %d%%. Fight on or walk away." % [attacker_name, health])
	hud_updated.emit()
