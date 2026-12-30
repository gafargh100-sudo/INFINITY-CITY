extends RefCounted
## Builds residents' opening lines from the time of day, what they are doing,
## how well they know the player and what the player is going through.

static func opening_line(profile: Dictionary, activity: String, hour: int, affinity: int, days_since: int, player_name: String, wanted: int, hunger: int) -> String:
	var parts: Array[String] = [_greeting(hour, affinity, player_name)]
	if wanted > 0:
		parts.append("I hear the police are looking for you. Be careful, and don't pull me into it.")
	elif hunger <= 30 and affinity >= 3:
		parts.append("You look starved. Riverside Market has hot meals, go and eat something.")
	elif days_since >= 3 and affinity >= 2:
		parts.append("It's been %d days. I wondered where you had got to." % days_since)
	elif days_since == 0 and affinity >= 2:
		parts.append(["Back again already?", "Twice in one day, I like that.", "Did you forget to tell me something?"].pick_random())
	parts.append(_activity_line(profile, activity))
	if affinity >= 4 and profile.has("goal"):
		parts.append("Between us, I'm still working to %s." % str(profile.goal).to_lower())
	elif affinity <= 1:
		parts.append("I'm a %s, in case you were wondering." % str(profile.get("job", "local resident")).to_lower())
	return " ".join(parts)

static func _greeting(hour: int, affinity: int, player_name: String) -> String:
	var time_of_day := "Good morning" if hour >= 5 and hour < 12 else ("Good afternoon" if hour >= 12 and hour < 17 else "Good evening")
	if affinity >= 4:
		return ["%s, my friend %s!" % [time_of_day, player_name], "%s! Good to see you." % player_name].pick_random()
	if affinity >= 2:
		return "%s, %s." % [time_of_day, player_name]
	return "%s. I don't think we've properly met." % time_of_day

static func _activity_line(profile: Dictionary, activity: String) -> String:
	var lines: Array
	match activity:
		"working":
			lines = ["I'm %s, so I can't stop long." % str(profile.get("work_action", "working")).to_lower(), "Busy shift today.", "Work has me on my feet."]
		"morning errands":
			lines = ["Just running errands before the day gets busy.", "I've got a few things to pick up."]
		"leisure":
			lines = ["I've finally got some time to myself.", "Just unwinding after the day."]
		"family time":
			lines = ["I'm heading home to the family.", "Evenings are for family, you know."]
		_:
			lines = ["Taking it easy around home.", "Nothing urgent, just a quiet moment."]
	return str(lines.pick_random())
