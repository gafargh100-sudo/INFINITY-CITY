extends RefCounted

# Branching small talk. Every reply names the follow-ups that make sense after it,
# and when a resident asks something back, the choices are answers to that question.
# A context holds: name, job, goal, family, hobby, activity, affinity, hour, kind.

const PLACES := ["Harbor Grill", "Riverside Market", "City Library", "Starlight Cinema", "Iron Temple Gym", "Infinity Mall", "Neon Lounge", "Pixel Arcade"]

const GOALS := ["open my own shop", "save enough to move house", "finish a professional course", "get my family somewhere comfortable", "start a small delivery business", "travel somewhere new", "be the best at my trade", "buy a car of my own"]
const HOBBIES := ["football with friends", "cooking for people", "watching films", "long evening walks", "music", "playing arcade games", "reading", "training at the gym"]
const FAMILIES := ["My mother lives across town and calls every evening", "I have two children who keep me very busy", "It is just me and my younger brother these days", "My partner and I are saving for a bigger place", "My parents are retired and doing well", "I share a flat with my cousin"]

# id: [button label, what the player says]
const LINES := {
	"ask_wellbeing": ["HOW ARE YOU?", "How are you doing today?"],
	"ask_work": ["ASK ABOUT WORK", "What do you do around here?"],
	"ask_family": ["ASK ABOUT FAMILY", "How is your family doing?"],
	"ask_free_time": ["FREE TIME?", "What do you enjoy when you are not working?"],
	"ask_goal": ["THEIR PLANS", "What are you hoping to do next?"],
	"ask_now": ["WHAT ARE YOU DOING?", "What are you up to right now?"],
	"ask_city": ["ABOUT THE CITY", "What is worth seeing around here?"],
	"ask_news": ["ANY NEWS?", "Heard anything interesting lately?"],
	"compliment": ["PAY A COMPLIMENT", "You seem to have a good way with people."],
	"joke": ["TELL A JOKE", "Why did the taxi driver lose his job? He kept driving customers away."],
	"about_me": ["SHARE ABOUT YOURSELF", "I am still finding my feet in this city, to be honest."],
	"ans_good": ["I'M GOOD", "I am doing well, thank you. Things are moving."],
	"ans_rough": ["ROUGH DAY", "Honestly, it has been a rough one."],
	"ans_busy": ["KEEPING BUSY", "Busy. Always something to chase in this city."],
	"cheer_up": ["CHEER THEM UP", "Hang in there. Tomorrow has a way of going better."],
	"what_happened": ["WHAT HAPPENED?", "What happened? I have time to listen."],
	"same_here": ["SAME HERE", "I feel the same way, if I am honest."],
	"tell_more": ["TELL ME MORE", "That sounds interesting. Tell me more."],
	"how_start": ["HOW DID YOU START?", "How did you get into that?"],
	"wish_luck": ["WISH THEM LUCK", "I hope it works out. You deserve it."],
	"offer_help": ["OFFER TO HELP", "If you ever need a hand, let me know."],
	"recommend": ["SUGGEST A PLACE", "You should try the Harbor Grill when you get a chance."],
	"agree_go": ["I'LL CHECK IT OUT", "Good call. I will go and have a look."],
	"not_keen": ["NOT MY THING", "That is not really my kind of thing."],
	"ask_memory": ["WHAT DO YOU THINK OF ME?", "Do you remember our talks? What do you make of me?"],
	"ask_followup": ["ANYTHING ELSE?", "Is there anything else on your mind?"],
	"ask_story": ["WHY ARE YOU HERE?", "How did you end up in here?"],
	"ask_time_inside": ["HOW LONG LEFT?", "How long do you have left?"],
	"ask_survive": ["ANY ADVICE?", "Any advice for getting through the days in here?"],
	"ask_yard": ["ABOUT THE YARD", "What do people do out in the yard?"],
	"encourage": ["ENCOURAGE THEM", "Keep your head up. You can make a better start when you get out."],
	"ask_services": ["SERVICES?", "What can I get done here?"],
	"ask_shift": ["HOW'S THE SHIFT?", "How is your shift going?"],
	"ask_schedule": ["WHAT'S NEXT?", "What am I supposed to be doing now, officer?"],
	"ask_my_time": ["MY TIME?", "How long do I have left, officer?"],
	"ask_rules": ["THE RULES", "What gets a man into trouble in here?"],
	"goodbye": ["SAY GOODBYE", "It was good talking to you. See you around."],
}

# Follow-ups offered after each thing the player says.
const NEXT := {
	"ask_wellbeing": ["ans_good", "ans_rough", "ans_busy"],
	"ans_good": ["ask_work", "ask_free_time", "ask_city", "ask_news"],
	"ans_rough": ["ask_news", "ask_free_time", "joke", "about_me"],
	"ans_busy": ["ask_work", "ask_goal", "ask_city"],
	"ask_work": ["how_start", "ask_goal", "compliment", "about_me"],
	"how_start": ["wish_luck", "ask_goal", "about_me"],
	"ask_family": ["tell_more", "same_here", "ask_free_time"],
	"ask_free_time": ["same_here", "tell_more", "recommend", "not_keen"],
	"ask_goal": ["wish_luck", "offer_help", "tell_more"],
	"ask_now": ["ask_work", "tell_more", "ask_wellbeing"],
	"ask_city": ["agree_go", "not_keen", "ask_news"],
	"ask_news": ["tell_more", "ask_city", "joke"],
	"compliment": ["ask_work", "ask_goal", "ask_free_time"],
	"joke": ["ask_wellbeing", "ask_news", "compliment"],
	"about_me": ["ask_city", "ask_work", "ask_free_time"],
	"cheer_up": ["ask_free_time", "ask_family", "ask_city"],
	"what_happened": ["cheer_up", "offer_help", "same_here"],
	"same_here": ["ask_goal", "ask_family", "ask_city"],
	"tell_more": ["wish_luck", "ask_family", "ask_news"],
	"wish_luck": ["ask_free_time", "ask_city", "ask_news"],
	"offer_help": ["ask_city", "ask_now"],
	"recommend": ["ask_free_time", "ask_city"],
	"agree_go": ["ask_news", "ask_now"],
	"not_keen": ["ask_city", "ask_work", "ask_free_time"],
	"ask_story": ["encourage", "ask_time_inside", "tell_more"],
	"ask_time_inside": ["encourage", "ask_survive", "ask_yard"],
	"ask_survive": ["ask_yard", "ask_story", "about_me"],
	"ask_yard": ["ask_survive", "ask_story", "joke"],
	"encourage": ["ask_family", "ask_goal", "ask_time_inside"],
	"ask_services": ["ask_shift", "ask_work", "compliment"],
	"ask_shift": ["ask_services", "wish_luck", "joke"],
	"ask_schedule": ["ask_my_time", "ask_rules", "ask_shift"],
	"ask_my_time": ["ask_rules", "ask_schedule", "ask_shift"],
	"ask_rules": ["ask_schedule", "ask_my_time", "wish_luck"],
}

const OPENERS := {
	"resident": ["ask_wellbeing", "ask_now", "ask_work", "ask_city", "ask_family", "about_me"],
	"guard": ["ask_schedule", "ask_my_time", "ask_rules", "ask_shift", "compliment"],
	"inmate": ["ask_wellbeing", "ask_story", "ask_time_inside", "ask_survive", "ask_yard", "encourage"],
	"attendant": ["ask_services", "ask_shift", "ask_work", "compliment", "ask_city"],
}


static func choice(id: String) -> Dictionary:
	return {"id": id, "label": LINES[id][0], "player_line": LINES[id][1]}


static func persona(npc_id: String) -> Dictionary:
	var seed_value := absi(npc_id.hash())
	return {
		"goal": GOALS[seed_value % GOALS.size()],
		"leisure_activity": HOBBIES[(seed_value / 7) % HOBBIES.size()],
		"family": FAMILIES[(seed_value / 13) % FAMILIES.size()],
	}


static func openers(kind: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id in OPENERS.get(kind, OPENERS.resident):
		result.append(choice(id))
	return result


# Choices after the player said `last`; `asked` holds ids already used this chat.
static func followups(last: String, kind: String, asked: Array) -> Array[Dictionary]:
	var ids: Array = []
	for id in NEXT.get(last, []):
		if not id in asked and ids.size() < 4:
			ids.append(id)
	for id in OPENERS.get(kind, OPENERS.resident):
		if ids.size() >= 4:
			break
		if not id in asked and not id in ids and id != "encourage":
			ids.append(id)
	ids.append("goodbye")
	var result: Array[Dictionary] = []
	for id in ids:
		result.append(choice(id))
	return result


static func _pick(options: Array, context: Dictionary, salt: String) -> String:
	return str(options[absi((str(context.get("name", "")) + salt + str(context.get("day", 0))).hash()) % options.size()])


static func reply(id: String, context: Dictionary) -> String:
	var job := str(context.get("job", "resident")).to_lower()
	var goal := str(context.get("goal", "build a better life"))
	var hobby := str(context.get("leisure_activity", "quiet evenings"))
	var family := str(context.get("family", "They are doing fine"))
	var doing := str(context.get("activity", "out and about"))
	var close: bool = int(context.get("affinity", 0)) >= 3
	var inmate := str(context.get("kind", "")) == "inmate"
	var place := _pick(PLACES, context, "place")
	match id:
		"ask_wellbeing":
			return _pick(["Not bad at all. How about you?", "A little tired, but I am managing. And you?", "Better now that somebody has asked. How are you doing?"], context, id)
		"ans_good":
			return _pick(["Good to hear. Hold on to that feeling.", "Nice. Somebody in this city should be having a good day."], context, id)
		"ans_rough":
			return "I am sorry to hear that. " + ("You know you can talk to me." if close else "Take it one thing at a time. A meal at %s usually helps me." % place)
		"ans_busy":
			return "Same story here. I am trying to %s, and that does not happen by sitting still." % goal
		"ask_work":
			if inmate:
				return "Laundry duty in the mornings. It is not much, but it keeps my head straight."
			return "I work as a %s. %s" % [job, _pick(["Some days are long, but I like it.", "It pays the bills and I meet all sorts.", "I am getting better at it every month."], context, id)]
		"how_start":
			return _pick(["A neighbour took a chance on me and I never looked back.", "I needed money fast, found I was good at it and stayed.", "I learned it from family when I was growing up."], context, id)
		"ask_family":
			return "%s. It means a lot that you ask." % family
		"ask_free_time":
			return "Give me a free hour and it is %s. Do you have anything like that?" % hobby
		"ask_goal":
			return "I want to %s. I am about halfway there, I think." % goal
		"ask_now":
			return "Right now? %s. %s" % [doing.capitalize(), _pick(["I have a few minutes to talk.", "You caught me at a good moment.", "Walk with me if you like."], context, id)]
		"ask_city":
			return "Try %s. %s Have you been there yet?" % [place, _pick(["I was there last week and liked it.", "People speak well of it.", "It is a good place to clear your head."], context, id)]
		"ask_news":
			return _pick(["They say there are gold coins hidden around the streets.", "The courier firms are short of runners. Check your phone if you want quick cash.", "Traffic on the Ringway has been wild this week.", "A few new places opened in the outer districts."], context, id)
		"compliment":
			return "That is kind of you. " + ("Coming from you, I believe it." if close else "You have just improved my day.")
		"joke":
			return _pick(["Ha! That is terrible. I am definitely repeating it.", "Oh no. You should be charged for that one. Good try."], context, id)
		"about_me":
			return "Everybody starts somewhere. My advice is to keep your word; people here remember it."
		"cheer_up":
			return "Thank you. I needed to hear that more than you know."
		"what_happened":
			return "Money has been tight and I have been worried about being able to %s. Talking helps." % goal
		"same_here":
			return "Then we have more in common than I thought. Good to know."
		"tell_more":
			return "Since you ask: %s is what keeps me going, and I still plan to %s." % [hobby, goal]
		"wish_luck":
			return "Thank you. I will tell you how it goes next time we meet."
		"offer_help":
			return "I will remember that. Not many people offer."
		"recommend":
			return "Harbor Grill? I keep meaning to go. You have convinced me."
		"agree_go":
			return "Good. Tell me what you think of it."
		"not_keen":
			return "Fair enough. Everyone has their own taste. What would you rather talk about?"
		"ask_schedule":
			return "It is %s. Follow the bell, do what the board says and we will have no problem." % str(context.get("schedule", "lock-up"))
		"ask_my_time":
			return "%s on the clock. Fight, and I add five minutes to it myself." % str(context.get("my_time", "Some time"))
		"ask_rules":
			return "Fists, for a start. After that, being out when the doors close. Meals at seven, noon and six; locked in from seven in the evening."
		"ask_story":
			if context.has("story"):
				return str(context.story)
			return _pick(["I trusted the wrong people and signed something I should not have.", "One bad night and one bad decision. I have had plenty of time to think about it.", "I drove recklessly and someone got hurt. I am not proud of it."], context, id)
		"ask_time_inside":
			if context.has("term"):
				return str(context.term)
			return "%d weeks, if I behave. I count every morning." % (3 + absi(str(context.get("name", "")).hash()) % 20)
		"ask_survive":
			return "Make your bed, use the yard, eat when the counter opens and keep out of other people's quarrels."
		"ask_yard":
			return "Weights, hoops, walking the fence. It is the closest thing to feeling free in here."
		"encourage":
			return "Thank you. It is good to be spoken to like a person."
		"ask_services":
			return "Step up to the counter when you are ready. The phone app has the full list too."
		"ask_shift":
			if context.has("post") and not str(context.post).is_empty():
				return "The %s shift on the %s post. Long, but someone has to watch you lot." % [str(context.get("shift", "day")), str(context.post)]
			return _pick(["Busy, but steady. No complaints.", "Quiet so far. I will not say that too loudly.", "Long. Your visit is the nicest part of it."], context, id)
		"goodbye":
			return "Take care." if not close else "Take care, my friend. Do not be a stranger."
	return ""
