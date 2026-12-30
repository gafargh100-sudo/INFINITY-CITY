extends RefCounted

# Ten temperaments. Each decides how someone walks, greets you, takes a punch and
# behaves when they see one thrown. A person keeps the same temperament forever.
#
# hit:     "fight", "flee" or "report" (get away, then call the police)
# witness: "flee", "report", "intervene" or "watch"

const TYPES := {
	"friendly": {"walk": 1.0, "hit": "flee", "witness": "watch", "label": "friendly and sociable",
		"greet": ["Hey! Good to see a new face.", "Hi there! How is your day going?"]},
	"reserved": {"walk": 0.9, "hit": "flee", "witness": "flee", "label": "quiet and reserved",
		"greet": ["Oh. Hello.", "...Yes?"]},
	"confident": {"walk": 1.1, "hit": "fight", "witness": "watch", "label": "confident and outgoing",
		"greet": ["What's good? Talk to me.", "You picked the right person to ask."]},
	"cautious": {"walk": 1.0, "hit": "report", "witness": "report", "label": "cautious and suspicious",
		"greet": ["Do I know you?", "Keep it quick. I don't stop for strangers."]},
	"aggressive": {"walk": 1.05, "hit": "fight", "witness": "watch", "label": "aggressive and confrontational",
		"greet": ["What do you want?", "You're in my way."]},
	"helpful": {"walk": 1.0, "hit": "flee", "witness": "intervene", "label": "helpful and compassionate",
		"greet": ["Hello. Do you need a hand with anything?", "You all right? You look like you're searching."]},
	"business": {"walk": 1.15, "hit": "report", "witness": "report", "label": "business-minded",
		"greet": ["Time is money, but go on.", "Good day. Are you buying, selling or asking?"]},
	"hardworking": {"walk": 1.1, "hit": "fight", "witness": "report", "label": "hardworking",
		"greet": ["Morning. I've got a shift, so briefly.", "Hello. Busy day, as usual."]},
	"carefree": {"walk": 1.2, "hit": "flee", "witness": "watch", "label": "carefree and adventurous",
		"greet": ["Heyy! Where are we off to?", "Life's short. What's the plan?"]},
	"troublemaker": {"walk": 1.0, "hit": "fight", "witness": "watch", "label": "a troublemaker",
		"greet": ["Spare something?", "I didn't do it, whatever it was."]},
}

static func type_of(npc_id: String) -> String:
	return TYPES.keys()[absi((npc_id + ":temper").hash()) % TYPES.size()]

static func of(npc_id: String) -> Dictionary:
	return TYPES[type_of(npc_id)]

## What they say when you walk up, shaped by what they remember about you.
static func greeting(npc_id: String, memory: String, affinity: int) -> String:
	var temper := type_of(npc_id)
	if memory == "hurt":
		return "You again. You hit me. Stay back." if temper in ["aggressive", "confident", "troublemaker"] else "Please... don't hurt me again."
	if memory == "kind":
		return "It's you! Thanks again for the drink."
	if affinity >= 3:
		return "There you are again! How have you been?"
	var lines: Array = TYPES[temper].greet
	return lines[absi(npc_id.hash() + affinity) % lines.size()]
