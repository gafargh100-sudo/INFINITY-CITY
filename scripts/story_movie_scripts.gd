extends RefCounted

# The words and staging of each chapter movie. A line with "set" moves the
# scene to a new place with the listed cast. "who" speaks; no "who" means narration.

# "open" points from the actors to the side the camera stands on.
const SETS := {
	"arrival": {"at": Vector3(9.0, 0.1, 19.0), "open": Vector3(-1, 0, 0.1)},
	"cafe": {"at": Vector3(-68.0, 0.1, -75.0), "open": Vector3(1, 0, 0)},
	"market": {"at": Vector3(68.0, 0.1, 45.0), "open": Vector3(-1, 0, 0)},
	"home": {"at": Vector3(65.5, 0.1, 75.0), "open": Vector3(-1, 0, 0)},
	"hospital": {"at": Vector3(-68.0, 0.1, -45.0), "open": Vector3(1, 0, 0)},
	"motors": {"at": Vector3(65.5, 0.1, -15.0), "open": Vector3(-1, 0, 0)},
}


static func has_movie(chapter: int) -> bool:
	return chapter >= 1 and chapter <= 4


static func movie(chapter: int) -> Array:
	match chapter:
		1:
			return [
				{"set": "arrival", "cast": ["musty"], "shot": "sky", "text": "Infinity City. It does not wait for anybody."},
				{"text": "Musty arrives with one bag, a few notes in his pocket, and one phone number.", "shot": "wide"},
				{"who": "musty", "text": "Mama, I have reached. No, I'm fine. Brad is meeting me. Yes, I'm eating."},
				{"who": "musty", "text": "I promised you I would not come back empty handed. I meant it.", "poses": {"musty": "phone"}},
				{"set": "cafe", "cast": ["maya"], "shot": "sky", "text": "Across town, somebody else is counting on today."},
				{"who": "maya", "text": "Yes, I have the rent. All of it. I will bring it before six.", "poses": {"maya": "phone"}},
				{"who": "maya", "text": "And your letter. I haven't opened it yet, Mum. I'm saving it for tonight.", "poses": {"maya": "phone"}},
				{"text": "She is late. She grabs her bags and runs. A brown envelope is sticking out of one of them.", "shot": "wide"},
				{"set": "market", "cast": ["maya"], "shot": "wide", "text": "Somewhere between the café and the plaza, the envelope is gone.", "poses": {"maya": "stretch"}},
				{"who": "maya", "text": "No. No, no. Where is it? It was right here!"},
				{"set": "arrival", "cast": ["musty", "brad"], "shot": "wide", "text": "Back at the plaza, an old friend has been waiting."},
				{"who": "brad", "text": "Look at you. One bag. Same face. I thought you'd lose your nerve.", "poses": {"brad": "wave"}},
				{"who": "musty", "text": "I almost did. You said there was work."},
				{"who": "brad", "text": "There is everything here, if people know your name. Right now, nobody does.", "poses": {"brad": "fold_arms"}},
				{"who": "musty", "text": "Then how do I get them to know it?"},
				{"who": "brad", "text": "One person at a time. Come and find me. We'll start small."},
				{"text": "It will start smaller than either of them expects.", "shot": "sky"},
			]
		2:
			return [
				{"set": "home", "cast": ["daniel"], "shot": "sky", "text": "In a city this size, word still travels."},
				{"who": "daniel", "text": "The new one? Musty? He found a woman's rent money?", "poses": {"daniel": "phone"}},
				{"who": "daniel", "text": "And what did he do with it? ... Hm. Interesting.", "poses": {"daniel": "phone"}},
				{"set": "market", "cast": ["maya", "daniel"], "shot": "wide", "text": "Maya has been talking."},
				{"who": "maya", "text": "He did not have to help me. He doesn't even know me."},
				{"who": "daniel", "text": "People who help strangers either want something, or they're rare.", "poses": {"daniel": "fold_arms"}},
				{"who": "maya", "text": "Then find out which one he is."},
				{"set": "arrival", "cast": ["musty", "brad"], "shot": "wide", "text": "Meanwhile, Musty is learning how Brad thinks."},
				{"who": "brad", "text": "You helped one girl and now you want a medal?", "poses": {"brad": "fold_arms"}},
				{"who": "musty", "text": "I want work. She knows people."},
				{"who": "brad", "text": "Good. Now you're thinking. Just don't become everybody's errand boy."},
				{"who": "musty", "text": "And if somebody needs help?"},
				{"who": "brad", "text": "Ask yourself what it costs you. Then decide."},
				{"set": "home", "cast": ["daniel"], "shot": "close", "who": "daniel", "text": "My phone. Where is my phone? Everything is on that thing. My drivers, my money, everything."},
				{"text": "Trust is not given. Today it gets tested.", "shot": "sky"},
			]
		3:
			return [
				{"set": "hospital", "cast": ["amina"], "shot": "sky", "text": "Old Town Hospital never really sleeps."},
				{"who": "amina", "text": "Another missed appointment. That is the third this week.", "poses": {"amina": "phone"}},
				{"who": "amina", "text": "They didn't forget. They had no way to get here.", "poses": {"amina": "phone"}},
				{"set": "home", "cast": ["grace"], "shot": "wide", "text": "Grace has been waiting two months to see a specialist."},
				{"who": "grace", "text": "If I miss this one, they put me back at the end of the list.", "poses": {"grace": "phone"}},
				{"who": "grace", "text": "Please. I just need somebody who will actually come."},
				{"set": "market", "cast": ["daniel", "musty"], "shot": "wide", "text": "Daniel has seen enough to take a chance."},
				{"who": "daniel", "text": "You brought my phone back. I have something bigger."},
				{"who": "daniel", "text": "These papers go to Doctor Amina. Do it right, and there's steady work."},
				{"who": "musty", "text": "Why me? You have drivers."},
				{"who": "daniel", "text": "I have people who drive. I need one who shows up.", "poses": {"daniel": "fold_arms"}},
				{"set": "arrival", "cast": ["musty"], "shot": "close", "who": "musty", "text": "A week ago nobody here knew my name. Now somebody's health is waiting on it.", "poses": {"musty": "phone"}},
				{"who": "musty", "text": "Mama, I think I'm doing something that matters.", "poses": {"musty": "phone"}},
				{"text": "A favour can be forgiven. A broken promise to the sick cannot.", "shot": "sky"},
			]
		4:
			return [
				{"set": "motors", "cast": ["brad"], "shot": "sky", "text": "Infinity Motors. Where Brad goes to look at things he cannot afford yet."},
				{"who": "brad", "text": "Yes, sir. An executive car, clean papers, delivered this week.", "poses": {"brad": "phone"}},
				{"who": "brad", "text": "My partner and I. Very reliable. No, you won't be disappointed.", "poses": {"brad": "phone"}},
				{"set": "arrival", "cast": ["brad", "musty"], "shot": "wide", "text": "His partner is hearing about this for the first time."},
				{"who": "musty", "text": "Your partner?"},
				{"who": "brad", "text": "Three thousand five hundred, Musty. For one afternoon.", "poses": {"brad": "wave"}},
				{"who": "musty", "text": "Who is the client? Who owns the car?"},
				{"who": "brad", "text": "You sound like the hospital lady. Papers are papers.", "poses": {"brad": "fold_arms"}},
				{"who": "musty", "text": "The hospital lady pays on time, and nobody asks her to lie."},
				{"who": "brad", "text": "The hospital lady won't get you out of one room with a mattress."},
				{"who": "brad", "text": "You came here to become somebody. So did I. Are you in or not?"},
				{"set": "home", "cast": ["musty"], "shot": "close", "who": "musty", "text": "Mama needs the roof fixed before the rains. One deal. Just one.", "poses": {"musty": "phone"}},
				{"text": "That is what everybody says.", "shot": "sky"},
			]
	return []
