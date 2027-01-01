class_name Feelings
extends RefCounted

# What each person feels about the player: trust, warmth and fear, each 0-100,
# and the things that caused it. Temperament changes how hard events land, and
# strong feelings ease with the days.

const PERSONALITY = preload("res://scripts/personality.gd")

# event: [trust, warmth, fear, what they say about it]
const EVENTS := {
	"hit": [-30, -25, 35, "you hit me"],
	"saw_violence": [-12, -6, 15, "I saw you attack %s"],
	"chat": [1, 2, -2, ""],
	"kind_words": [1, 5, -2, "you were kind to me"],
	"drink": [5, 15, -8, "you bought me a drink"],
	"offered_help": [4, 4, 0, "you offered to help me"],
	"kept_promise": [20, 12, -5, "you kept your word to me"],
	"broke_promise": [-28, -12, 0, "you promised me something and let me down"],
}


static func of(npc_id: String) -> Dictionary:
	var felt: Dictionary = GameState.npc_feelings.get(npc_id, {})
	if felt.is_empty():
		return {"trust": 50, "warmth": 50, "fear": 0, "day": GameState.world_day, "why": [], "done": {}}
	var days := GameState.world_day - int(felt.day)
	if days > 0:
		felt.fear = maxi(0, int(felt.fear) - 5 * days)
		for key in ["trust", "warmth"]:
			felt[key] = int(move_toward(felt[key], 50, 2 * days))
		felt.day = GameState.world_day
	return felt


static func feel(npc_id: String, event: String, detail: String = "") -> void:
	if npc_id.is_empty() or not EVENTS.has(event):
		return
	var felt := of(npc_id)
	# Small kindnesses count once a day, so they cannot be farmed by repeating.
	if event in ["chat", "kind_words", "offered_help"]:
		if int(felt.done.get(event, -1)) == GameState.world_day:
			return
		felt.done[event] = GameState.world_day
	var change: Array = EVENTS[event]
	var temper: String = PERSONALITY.type_of(npc_id)
	var scare := 1.5 if temper in ["cautious", "reserved"] else (0.4 if temper in ["aggressive", "confident", "troublemaker"] else 1.0)
	felt.trust = clampi(int(felt.trust) + int(change[0]), 0, 100)
	felt.warmth = clampi(int(felt.warmth) + int(change[1]), 0, 100)
	felt.fear = clampi(int(felt.fear) + roundi(float(change[2]) * (scare if int(change[2]) > 0 else 1.0)), 0, 100)
	var reason := str(change[3])
	if not reason.is_empty():
		if "%s" in reason:
			reason = reason % detail
		felt.why.append([GameState.world_day, reason])
		if felt.why.size() > 5:
			felt.why.remove_at(0)
	GameState.npc_feelings[npc_id] = felt


## "afraid", "angry", "wary", "fond" or "" when nothing stands out.
static func mood(npc_id: String) -> String:
	var felt := of(npc_id)
	if int(felt.fear) >= 40:
		return "afraid"
	if int(felt.warmth) <= 25:
		return "angry"
	if int(felt.trust) <= 30:
		return "wary"
	if int(felt.warmth) >= 70 and int(felt.trust) >= 55:
		return "fond"
	return ""


## What they say as you walk up, or "" to leave their usual greeting.
static func greeting(npc_id: String) -> String:
	match mood(npc_id):
		"afraid": return "Please... stay back a bit. What do you want?"
		"angry": return "You. I have not forgotten. Make it quick."
		"wary": return "Hm. I am not sure I can believe much of what you say."
		"fond": return "There you are! I was hoping I would run into you."
	return ""


## An honest answer to "what do you think of me?", with the latest cause.
static func opinion(npc_id: String) -> String:
	var line := "I do not know you well enough to say."
	match mood(npc_id):
		"afraid": line = "Honestly? You frighten me."
		"angry": line = "I am angry with you."
		"wary": line = "I find it hard to trust you."
		"fond": line = "I think well of you. I am glad you are around."
	var why: Array = of(npc_id).why
	if why.is_empty():
		return line
	var ago: int = GameState.world_day - int(why.back()[0])
	return "%s %s %s." % [line, "Earlier today" if ago == 0 else ("Yesterday" if ago == 1 else "%d days ago" % ago), why.back()[1]]
