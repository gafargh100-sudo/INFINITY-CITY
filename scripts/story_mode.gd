extends RefCounted

# Story mode: one chapter at a time, one step at a time.
# The step is worked out from the mission state, so a reload always resumes at
# the right place. Only the chapter number and a few choices need saving.

const LAST_CHAPTER := 4
const HERO := "franklin" # Internal id, kept so older saves still load. Shown as "Musty".

const CHAPTERS := {
	1: {"title": "NEW IN TOWN", "lines": ["Musty steps into Infinity City with one bag and one phone number.", "Brad says there is a future here.", "First, a stranger needs help."]},
	2: {"title": "TRUST", "lines": ["Word gets around when you keep your word.", "Daniel has heard your name.", "He needs someone he can rely on."]},
	3: {"title": "RESPONSIBILITY", "lines": ["A small favour has become something bigger.", "Now people are trusting you with their time.", "And with their lives."]},
	4: {"title": "AMBITION", "lines": ["Brad has been waiting for this.", "Real money. A real client.", "The kind of deal that changes people."]},
	5: {"title": "TO BE CONTINUED", "lines": ["You built something in this city.", "Not everyone is happy about it.", "Chapter 5 arrives in the next update."]},
}

const CAFE_DOOR := Vector2(-70.0, -75.0)
const MARKET_DOOR := Vector2(70.0, 45.0)


static func chapter_heading(chapter: int) -> String:
	var title := str(CHAPTERS.get(chapter, {}).get("title", ""))
	return title if chapter > LAST_CHAPTER else "CHAPTER %d  •  %s" % [chapter, title]


static func active(state: Node) -> bool:
	return str(state.active_protagonist_id) == HERO


## The id of what the player has to do next in the story.
static func step(state: Node) -> String:
	if not active(state):
		return ""
	match int(state.chapter):
		1:
			match int(state.mission_stage):
				0: return "story_brad" if int(state.story_stage) == 0 else "meet_maya"
				1:
					if not state.story_flags.has("clue_cafe"):
						return "clue_cafe"
					if not state.story_flags.has("clue_market"):
						return "clue_market"
					return "lost_parcel"
				2: return "return_maya"
				3: return "story_report"
				4: return "retry_maya"
		2:
			match int(state.side_mission_stage):
				0: return "talk_daniel"
				1: return "daniel_phone"
				2: return "return_phone"
				3: return "retry_daniel"
		3:
			match int(state.friend_mission_stage):
				0: return "friend_start"
				1, 2: return "friend_amina"
				3: return "friend_daniel"
			if (state.owned_vehicles as Array).is_empty():
				return "story_car"
			return "patient_job" if int(state.patient_transport_stage) > 0 else "referral"
		4:
			if int(state.brad_network_job_stage) in [1, 2, 3]:
				return "brad_job"
			if (state.owned_vehicles as Array).is_empty():
				return "story_car"
			return "story_deal"
	return "free_roam"


## Steps with their own GPS entry. Other steps are already covered by the job lists.
static func objective(state: Node) -> Dictionary:
	match step(state):
		"story_brad": return _goal("story_brad", "Find Brad", "He is waiting near Central Plaza", "brad", Vector2(3, 13))
		"meet_maya": return _goal("meet_maya", "Meet Maya", "Someone near the plaza needs help", "maya", Vector2(5, 9))
		"clue_cafe": return _goal("clue_cafe", "Retrace Maya's morning", "Ask around at Old Town Café", "", CAFE_DOOR)
		"clue_market": return _goal("clue_market", "Follow the lead", "Ask around at Riverside Market", "", MARKET_DOOR)
		"lost_parcel": return _goal("lost_parcel", "Recover the parcel", "Search near the eastern plaza", "", _flat(state.objective_position))
		"return_maya": return _goal("return_maya", "Take the parcel to Maya", "She is waiting near the plaza", "maya", Vector2(5, 9))
		"retry_maya": return _goal("retry_maya", "Make it up to Maya", "Talk to her to try again", "maya", Vector2(5, 9))
		"story_report": return _goal("story_report", "Tell Brad what happened", "Back to Central Plaza", "brad", Vector2(3, 13))
		"talk_daniel": return _goal("talk_daniel", "Meet Daniel", "He has heard about you", "stranger_1", Vector2(-8, 7))
		"friend_start": return _goal("friend_start", "See Daniel again", "He has a bigger favour to ask", "stranger_1", Vector2(-8, 7))
		"referral": return _goal("referral", "Take Amina's referral", "Open PHONE > WORK and accept the patient run")
		"story_car": return _goal("story_car", "Get a car", "Buy one at Infinity Motors or in PHONE > VEHICLES", "", Vector2(63.5, -15))
		"story_deal": return _goal("story_deal", "Hear Brad's deal", "Talk to Brad", "brad", Vector2(3, 13))
	return {}


static func mission_text(state: Node) -> String:
	if not active(state):
		return "FREE ROAM: Switch back to Musty to continue the story"
	var chapter := int(state.chapter)
	if chapter > LAST_CHAPTER:
		return "STORY: Chapter 5 arrives next update. Jobs and contracts are open."
	var goal := objective(state)
	if goal.is_empty():
		return chapter_heading(chapter)
	return "%s\n%s: %s" % [chapter_heading(chapter), goal.title, goal.hint]


## True once everything the current chapter asks for has happened.
static func chapter_done(state: Node) -> bool:
	if not active(state):
		return false
	match int(state.chapter):
		1: return state.story_flags.has("reported")
		2: return int(state.side_mission_stage) == 4
		3: return int(state.friend_mission_stage) == 4 and int(state.patient_transport_runs_completed) >= 1
		4: return int(state.brad_network_job_stage) == 4
	return false


## Where an older save, made before story mode, has got to.
static func chapter_for_old_save(state: Node) -> int:
	if int(state.brad_network_job_stage) == 4:
		return 5
	if int(state.patient_transport_runs_completed) >= 1:
		return 4
	if int(state.side_mission_stage) == 4:
		return 3
	if int(state.mission_stage) == 3:
		return 2
	return 1


static func _goal(id: String, title: String, hint: String, npc_id: String = "", position: Variant = null) -> Dictionary:
	return {"id": id, "title": title, "hint": hint, "npc": npc_id, "position": position}


static func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)
