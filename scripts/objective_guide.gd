extends RefCounted

# Turns mission, job and prison state into things the GPS can point at.
# Each entry: id, title, hint, and "position" (Vector2) when there is a place to go.

const MAP_SCRIPT = preload("res://scripts/map_view.gd")


static func list(state: Node) -> Array:
	var found: Array = []
	if state.is_in_prison:
		found.append(_prison(state))
		return found
	if int(state.courier_stage) > 0:
		var picking := int(state.courier_stage) == 1
		var place := location(str(state.courier_pickup_id if picking else state.courier_dropoff_id))
		found.append(_entry("courier_%d" % state.courier_stage, "Courier: %s" % ("collect the parcel" if picking else "deliver the parcel"), "%s %s" % ["Pick up at" if picking else "Drop off at", place.get("name", "")], place.get("position")))
	if state.money_favour_active:
		found.append(_entry("money_favour", "Contact's favour", "Reach the marked spot", _flat(state.money_favour_target)))
	match int(state.hospital_service_stage):
		1: found.append(_entry("hospital_clean", "Hospital community service", "Clean the ward at Old Town Hospital", location("old_town_hospital").position))
		2: found.append(_entry("hospital_supplies", "Collect hospital supplies", "Riverside Market", location("riverside_market").position))
		3: found.append(_entry("hospital_return", "Return the supplies", "Old Town Hospital", location("old_town_hospital").position))
	if int(state.brad_network_job_stage) in [1, 2, 3]:
		var names := {1: "Meet Brad", 2: "See the vehicle broker", 3: "Client handover (in your car)"}
		found.append(_entry("brad_job_%d" % state.brad_network_job_stage, "Brad's deal", names[int(state.brad_network_job_stage)], _flat(state.brad_network_job_target)))
	if state.brad_meeting_active or state.brad_meeting_arrived:
		found.append(_entry("brad_meeting", "Meet Brad", "Agreed meeting point", _flat(state.brad_meeting_target)))
	if int(state.contract_stage) == 1:
		found.append(_entry("contract", "Elite contract", "Reach the contract objective", _flat(state.contract_target)))
	elif int(state.contract_stage) == 2:
		found.append(_entry("contract_pay", "Contract done", "Open PHONE > WORK to collect payment"))
	if state.shift_active and int(state.job_delivery_stage) == 1:
		found.append(_entry("work_delivery", "Work delivery", "Take the delivery to the marker", _flat(state.active_job_target)))
	elif state.shift_active and int(state.job_delivery_stage) == 2:
		var workplaces := {"metro": "metro_office", "bank": "city_bank", "market": "riverside_market", "hospital": "old_town_hospital"}
		var workplace := location(str(workplaces.get(state.employer_id, "")))
		if not workplace.is_empty():
			found.append(_entry("work_return", "Collect your salary", "Return to %s" % workplace.name, workplace.position))
	match int(state.patient_transport_stage):
		1: found.append(_entry("patient_pickup", "Pick up Grace", "Drive to where Grace is waiting", _npc(state, "stranger_6", _flat(state.patient_transport_pickup))))
		2: found.append(_entry("patient_confirm", "Speak with Grace", "Confirm the ride", _npc(state, "stranger_6", _flat(state.patient_transport_pickup))))
		3: found.append(_entry("patient_drive", "Take Grace to hospital", "Old Town Hospital", _flat(state.patient_transport_destination)))
		4: found.append(_entry("patient_pay", "Transport complete", "Open PHONE > WORK to collect $700"))
	match int(state.friend_mission_stage):
		1, 2: found.append(_entry("friend_amina", "Deliver Daniel's documents", "Find Amina", _npc(state, "stranger_2", _flat(state.friend_mission_target))))
		3: found.append(_entry("friend_daniel", "Report back to Daniel", "Daniel is waiting", _npc(state, "stranger_1", Vector2(-8, 7))))
	match int(state.side_mission_stage):
		1: found.append(_entry("daniel_phone", "Find Daniel's phone", "Search the marked spot", _flat(state.side_mission_target)))
		2: found.append(_entry("return_phone", "Return the phone", "Give it back to Daniel", _npc(state, "stranger_1", Vector2(-8, 7))))
		3: found.append(_entry("retry_daniel", "Make it up to Daniel", "Talk to him to try again", _npc(state, "stranger_1", Vector2(-8, 7))))
	match int(state.mission_stage):
		0: found.append(_entry("meet_maya", "Meet Maya", "Hear her request", _npc(state, "maya", Vector2(5, 9))))
		1: found.append(_entry("lost_parcel", "Find Maya's parcel", "Search the marked spot", _flat(state.objective_position)))
		2: found.append(_entry("return_maya", "Return the parcel", "Take it to Maya", _npc(state, "maya", Vector2(5, 9))))
		3:
			if int(state.side_mission_stage) == 0:
				found.append(_entry("talk_daniel", "Meet Daniel", "He may need help", _npc(state, "stranger_1", Vector2(-8, 7))))
		4: found.append(_entry("retry_maya", "Rebuild Maya's trust", "Talk to her to try again", _npc(state, "maya", Vector2(5, 9))))
	return found


static func location(id: String) -> Dictionary:
	for entry in MAP_SCRIPT.LOCATIONS:
		if str(entry.id) == id:
			return entry
	return {}


static func _prison(state: Node) -> Dictionary:
	var phase := PrisonComplex.phase_for_hour(state.game_hour)
	var activity := {"breakfast": "canteen", "lunch": "canteen", "recreation": "weights", "association": "payphone", "lockup": "bunk"}
	var spot: Vector3 = PrisonComplex.CELL_SPAWN
	for item in PrisonComplex.ACTIVITIES:
		if item.id == activity[phase.id]:
			spot = item.position
	var hints := {"breakfast": "Collect your meal", "lunch": "Collect your meal", "recreation": "Weights, court or payphone", "association": "Call home", "lockup": "Rest on your bunk"}
	return _entry("prison_" + str(phase.id), str(phase.name).capitalize(), hints[phase.id], _flat(spot))


static func _entry(id: String, title: String, hint: String, position: Variant = null) -> Dictionary:
	var entry := {"id": id, "title": title, "name": title, "hint": hint, "district": hint}
	if position != null:
		entry["position"] = position
	return entry


static func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


static func _npc(state: Node, npc_id: String, fallback: Vector2) -> Vector2:
	var npc: Node3D = state.call("_find_talkable_npc", npc_id)
	return _flat(npc.global_position) if is_instance_valid(npc) else fallback
