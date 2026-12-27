class_name Folk
## The people who know you, and where they are at every hour of the day.

const ALL := {
	"odette": {"name": "Odette Marsh", "job": "City editor", "look": {"body": "cf", "skin": 4, "hair": "bob", "hairc": 5, "top": "blazer", "topc": "c23b5a", "bottom": "jeans", "bottomc": "3a3340", "shoes": "2b2737", "extra": ["glasses"]},
		"day": [[7, "newsroom", "talk", Vector3(4.6, 0, -2.6), 180], [12, "out", "sit", Vector3(6, 0, 131), 0], [13, "newsroom", "talk", Vector3(4.6, 0, -2.6), 180], [20, "", "", Vector3.ZERO, 0]],
		"say": ["Deadline is five. Not five-ish.", "If your mother says she loves you, get a second source.", "Whoever that flying person is, I want them above the fold.", "Your shoes are smoking. Is that a new thing?"]},
	"desmond": {"name": "Desmond Quill", "job": "Sports desk", "look": {"body": "cm", "skin": 2, "hair": "curls", "hairc": 1, "top": "hoodie", "topc": "3a5f9a", "bottom": "jeans", "bottomc": "35507a", "shoes": "f0eee6", "extra": []},
		"day": [[8, "newsroom", "type", Vector3(-3.3, 0, .55), 0], [12, "out", "stand", Vector3(97, 0, 36.6), 30], [13, "newsroom", "type", Vector3(-3.3, 0, .55), 0], [18, "out", "cheer", Vector3(-352, 0, 403), 0], [22, "", "", Vector3.ZERO, 0]],
		"say": ["Ravens by fourteen. Write it down.", "You missed the staff photo again. Third year running.", "I timed the hero once. Faster than the crosstown bus, which is not saying much."]},
	"okafor": {"name": "Prof. Linus Okafor", "job": "Structures and Forces", "look": {"body": "cm", "skin": 5, "hair": "afro", "hairc": 5, "top": "suit", "topc": "5b6b4a", "tiec": "f2b632", "bottom": "jeans", "bottomc": "4a4238", "shoes": "8a4b25", "extra": ["glasses", "beard"]},
		"day": [[8, "lecture", "talk", Vector3(-1.6, 0, -3.6), 180], [18, "out", "stand", Vector3(-522, 0, -300), 160], [20, "", "", Vector3.ZERO, 0]],
		"say": ["A cape adds drag, you know. Hypothetically.", "Somebody held up the Halden Tower. I would like to see their free-body diagram.", "You are late again. Traffic, I assume. At four hundred feet."]},
	"priya": {"name": "Priya Vance", "job": "Lab partner", "look": {"body": "cf", "skin": 3, "hair": "ponytail", "hairc": 0, "top": "jacket", "topc": "f2b632", "underc": "2f8f8a", "bottom": "jeans", "bottomc": "35507a", "shoes": "c23b2e", "extra": ["backpack"]},
		"day": [[8, "lecture", "sit", Vector3(1.55, 0, 1.0), 0], [17, "out", "film", Vector3(-534, 0, -306), 200], [21, "", "", Vector3.ZERO, 0]],
		"say": ["I saved you a seat. And the notes. And an excuse.", "You smell like jet fuel. New shampoo?", "If you ever want to talk about the thing you never talk about, I'm around."]},
	"bess": {"name": "Bess Rivet", "job": "Tailor", "look": {"body": "cf", "skin": 0, "hair": "buns", "hairc": 4, "top": "shirt", "topc": "2f8f8a", "bottom": "skirt", "bottomc": "3a3340", "shoes": "2b2737", "extra": ["glasses"]},
		"day": [[7, "tailor", "talk", Vector3(3.2, 0, -2.0), 180], [22, "tailor", "type", Vector3(3.2, 0, -2.0), 180]],
		"say": ["Capes are dry clean only. Bullets are extra.", "I never ask who it's for. I only ask how they move their arms.", "Reinforced elbows. Trust me."]},
	"june": {"name": "Ma (June)", "job": "Tamarack", "look": {"body": "cf", "skin": 1, "hair": "buns", "hairc": 5, "top": "shirt", "topc": "c23b5a", "bottom": "jeans", "bottomc": "35507a", "shoes": "8a4b25", "extra": []},
		"day": [[6, "farmhouse", "talk", Vector3(3.4, 0, -2.6), 180], [10, "out", "stand", Vector3(-5682, 0, -52), 140], [12, "farmhouse", "talk", Vector3(3.4, 0, -2.6), 180], [22, "", "", Vector3.ZERO, 0]],
		"say": ["You're flying too low over the henhouse, honey.", "I read about the bus. Did you eat?", "Your cape is on the line. I got the soot out.", "There's a plate in the oven. There is always a plate in the oven."]},
	"walt": {"name": "Pa (Walt)", "job": "Tamarack", "look": {"body": "cm", "skin": 1, "hair": "cap", "hatc": "3f7a4f", "hairc": 5, "top": "jacket", "topc": "8a5a3a", "underc": "e9e4d6", "bottom": "jeans", "bottomc": "35507a", "shoes": "5a3a24", "extra": ["beard"]},
		"day": [[5, "out", "stand", Vector3(-5706, 0, -44), 200], [18, "farmhouse", "sit", Vector3(.4, 0, .9), 0], [23, "", "", Vector3.ZERO, 0]],
		"say": ["Held the barn up myself once. Well. The barn door.", "Fence is down again. You wouldn't have flown through it?", "Proud of you, kid. Wipe your feet."]},
	"rook": {"name": "Sgt. Imelda Rook", "job": "Ninth Precinct", "look": {"body": "cf", "skin": 3, "hair": "cap", "hatc": "26324f", "hairc": 0, "top": "shirt", "topc": "35507a", "bottom": "jeans", "bottomc": "26324f", "shoes": "2b2737", "extra": []},
		"day": [[6, "out", "talk", Vector3(-83, 0, -51), 180], [23, "", "", Vector3.ZERO, 0]],
		"say": ["Mask on, mouth shut, paperwork clean. We get along fine.", "Twenty dollars. The code says any use of powers with the face showing.", "Scanner's busy tonight. Isn't it always."]},
}


## [place, pose, position, facing] for someone at an hour, or [] when they are asleep.
static func now(id: String, hour: float) -> Array:
	var best: Array = []
	for r: Array in ALL[id].day: if hour >= r[0]: best = r
	return [best[1], best[2], best[3], best[4]] if not best.is_empty() and best[1] != "" else []


static func line(id: String) -> String:
	var l: Array = ALL[id].say
	return l[Game.bump("talk_" + id) % l.size()]
