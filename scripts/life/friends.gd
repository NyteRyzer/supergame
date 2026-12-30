class_name Friends
## What people say, what you say back, and what comes of it. One good talk a day brings somebody closer, and close friends help.

const STEPS := [1, 3, 5, 8, 12]
const NAMES := ["Stranger", "Familiar face", "Friendly", "Good friend", "Close friend", "Family"]
# what each is worth at two hearts and at four
const PERKS := {
	"odette": ["Shifts pay 10% more", "Shifts pay 20% more"], "desmond": ["He talks you up: 5 new followers a day", "He talks you up: 15 new followers a day"], "okafor": ["5 more seconds on every question", "10 more seconds on every question"],
	"priya": ["Homework counts for more", "Homework counts for a lot more"], "bess": ["Repairs cost 15% less", "Repairs cost 30% less"], "june": ["$15 in an envelope every morning", "$30 in an envelope every morning"],
	"walt": ["He mends a little of your suit when you talk", "He mends a lot of your suit when you talk"], "rook": ["Tears up one ticket a day", "Tears up two tickets a day"],
}
# what they say, then your answers: [words, what they say to that, whether it went down well]
const CHATS := {
	"odette": [
		["Deadline is five. Not five-ish. What have you got for me?", ["Something true.", "That's the only kind I print. Sit down, you look windblown.", true], ["What do you need?", "Verbs. Nobody brings me verbs.", true], ["Five-ish?", "Out.", false]],
		["Whoever that flying person is, I want them above the fold. You ever get close?", ["Closer than most.", "Hm. Your notes smell like cloud. Keep getting close.", true], ["They seem shy.", "Shy people don't wear capes.", false], ["Maybe they'd like some privacy.", "Everybody would. I respect it. I also print newspapers.", true]],
		["I started on obituaries. You learn who people were by who shows up.", ["Who should show up to mine?", "Not yours. You're not allowed. I need copy.", true], ["Cheerful.", "It is, when the room is full.", false]],
		["Your shoes are smoking. Is that a new thing?", ["Hot sidewalk.", "In March. Fine. I never saw it.", true], ["What shoes?", "A reporter who lies badly. How refreshing.", true]],
	],
	"desmond": [
		["Ravens by fourteen. Write it down.", ["By twenty.", "TWENTY! This is why I like you.", true], ["I missed the game.", "You miss every game. Where do you GO?", false], ["What's a Raven?", "I'm going to pretend you have a fever.", false]],
		["You missed the staff photo again. Third year running.", ["Dentist.", "Three years of dentist. You must have shark teeth.", false], ["Draw me in.", "Already did. You're holding a trophy. Don't fight it.", true]],
		["I timed the hero once. Faster than the crosstown bus, which is not saying much.", ["You should see the takeoff.", "You've SEEN one? Tell me everything. Start with the hair.", true], ["What was the time?", "Four seconds from the bank to the bridge. I dropped my sandwich.", true]],
		["My niece wants a cape for her birthday. What color would you say?", ["Orange. It shows up in fog.", "That is weirdly practical. She'll love it.", true], ["Get her a book.", "A book ABOUT capes. Compromise.", true], ["No capes.", "You are no fun at parties. If you came to parties.", false]],
	],
	"okafor": [
		["A cape adds drag, you know. Hypothetically.", ["Not if it trails the wake.", "...That is correct. Where did you read that?", true], ["It looks good, though.", "Aesthetics are not on the exam. Regrettably.", true]],
		["Somebody held up the Halden Tower. I would like to see their free-body diagram.", ["One big arrow, pointing up.", "Ha! Full marks. Half marks. Show your work.", true], ["Were you scared?", "I was in the elevator. I was calculating very quickly.", true]],
		["You are late again. Traffic, I assume. At four hundred feet.", ["Professor, I...", "I did not say anything. I am an old man with excellent binoculars.", true], ["The bus broke down.", "Yes. I saw somebody carrying it.", false]],
		["Bridges do not fall because of weight. They fall because nobody checked the small bolts.", ["I'll check the bolts.", "I believe you would. In person.", true], ["Is that on the exam?", "Everything is on the exam. That is what exams are for.", false]],
	],
	"priya": [
		["I saved you a seat. And the notes. And an excuse.", ["What was the excuse?", "Goat allergy. Commit to it.", true], ["You're the best.", "I accept payment in dumplings.", true]],
		["You smell like jet fuel. New shampoo?", ["It's called Runway.", "That is a terrible joke and I'm writing it down.", true], ["Long story.", "You have nine of those. I'm keeping a list.", false]],
		["If you ever want to talk about the thing you never talk about, I'm around.", ["Someday. I mean it.", "Okay. Someday's fine. I'm not going anywhere.", true], ["What thing?", "That thing. Right there. That face.", false], ["Thank you, Priya.", "Any time. Eat something.", true]],
		["I ran the numbers on the hero. Whoever it is should be starving. All the time.", ["They probably are.", "I made extra. It's in the blue box. Don't ask me why I made extra.", true], ["Maybe they photosynthesize.", "Ooh. Put that in the lab book.", true]],
	],
	"bess": [
		["Capes are dry clean only. Bullets are extra.", ["What about lava?", "Lava is a whole new cape, sweetheart.", true], ["Can you hide a pocket?", "I can hide four. You'll find three.", true]],
		["I never ask who it's for. I only ask how they move their arms.", ["Up, mostly.", "Gussets, then. Big ones.", true], ["It's for a friend.", "It always is. Tell your friend to stand up straight.", false]],
		["My grandmother sewed parachutes. Same job, really. You trust the stitch and you jump.", ["She'd like your work.", "She'd say the hem is crooked. Then she'd cry. Thank you.", true], ["Did any fail?", "Not one. Why do you think I'm this insufferable?", true]],
		["Somebody came in for a skull mask. I sold him a scarf.", ["Good call.", "He looked so much friendlier. Bought two.", true], ["You lost a sale.", "I gained a night's sleep.", false]],
	],
	"june": [
		["You're flying too low over the henhouse, honey.", ["Sorry, Ma.", "They laid sideways for a week. Come here, you've got bugs in your hair.", true], ["I was saying hello.", "Say it from the porch. With shoes on.", true]],
		["I read about the bus. Did you eat?", ["I ate.", "A sandwich isn't eating. Sit.", false], ["Not since yesterday.", "Lord. Sit down. No, sit DOWN.", true]],
		["You don't have to catch everybody, you know. I know you'll try.", ["I have to try.", "I know. I just want it said out loud in this kitchen.", true], ["What if I miss?", "Then you come home and you tell me, and we have pie.", true]],
		["Your father won't say it, so I will. He keeps every front page. In the good drawer.", ["The good drawer?", "Moved the silver out and everything.", true], ["Even page nine?", "Especially page nine. He says the crossword's better.", true]],
	],
	"walt": [
		["Held the barn up myself once. Well. The barn door.", ["That's where I get it.", "Heh. Don't tell your mother. She held the other end.", true], ["Was it heavy?", "Heavier every year I tell it.", true]],
		["Fence is down again. You wouldn't have flown through it?", ["I'll fix it.", "I know you will. Take the long way round and close the gate.", true], ["It was the goat.", "Goat says it was you. Goat's got no reason to lie.", false]],
		["Folks ask what you do in the city. I say you help out.", ["That's about right.", "Best job there is. Doesn't pay. Never did.", true], ["Tell them I'm a reporter.", "I'll tell them you write things down after.", true]],
		["When you were six you jumped off the silo. I about died. You didn't.", ["I remember the grass.", "I remember the hole. We planted a maple in it.", true], ["Were you angry?", "Scared looks just like angry on a man my age.", true]],
	],
	"rook": [
		["Mask on, mouth shut, paperwork clean. We get along fine.", ["Yes, Sergeant.", "See? Nobody has to write anything down.", true], ["What paperwork?", "The kind I do at midnight because somebody parked a bus on a bank.", false]],
		["Twenty dollars. The code says any use of powers with the face showing.", ["Fair is fair.", "Huh. Most people argue. Coffee's on me.", true], ["Who wrote that code?", "A man who got landed on.", true]],
		["Quiet night. I don't trust it.", ["I'll take a lap.", "I didn't hear that. North side's been jumpy.", true], ["Enjoy it.", "I'll enjoy it when I retire. In a lighthouse.", false]],
		["Twenty-two years. You know what I've learned? Most people run toward it.", ["Toward what?", "The noise. To help. It never makes the paper. You could fix that.", true], ["Not away?", "Go stand on a corner next time and count. You'll feel better.", true]],
	],
}


static func points(id: String) -> int: return int(Game.s.log.get("bond_" + id, 0))
static func level(id: String) -> int: var p := points(id); return STEPS.filter(func(v: int) -> bool: return p >= v).size()
static func perk(id: String) -> int: var l := level(id); return 2 if l >= 4 else 1 if l >= 2 else 0


## Brings somebody closer. Once a day for talking, once for writing.
static func warm(id: String, how := "talk") -> bool:
	var s := Game.s; var k := "met_%s_%s" % [how, id]; if not CHATS.has(id) or int(s.log.get(k, 0)) == int(s.day): return false
	var was := level(id); var had := perk(id); s.log[k] = int(s.day); s.log["bond_" + id] = points(id) + 1; var now := level(id)
	if now > was: Game.say("%s: %s" % [Folk.ALL[id].name, NAMES[now]] + (". " + PERKS[id][perk(id) - 1] if perk(id) > had else ""), "level"); Sfx.play("level")
	return true


## A turn of talk: what they say, your answer, and theirs. Resolves when it is over.
static func chat(id: String) -> void:
	var c: Array = CHATS[id][(Game.bump("talk_" + id) - 1) % CHATS[id].size()]; var opts := c.slice(1); var r := await Screen.ask(Folk.ALL[id].name, c[0], opts.map(func(o: Array) -> String: return o[0]), id)
	if r < 0: return
	var o: Array = opts[r]
	if o[2]: warm(id)
	await Screen.ask(Folk.ALL[id].name, o[1], [["See you", "Talk soon", "Take care"][Game.s.day % 3]], id)


# ------------------------------------------------------------------ what friends are for
static func shift(n: int) -> int: return int(n * (1.0 + .1 * perk("odette")))
static func repair(n: int) -> int: return int(ceilf(n * (1.0 - .15 * perk("bess"))))
static func quiz_time() -> float: return 5.0 * perk("okafor")
static func homework() -> float: return .2 + .1 * perk("priya")


## Rook makes a ticket disappear.
static func forgives() -> bool:
	var s := Game.s; if int(s.log.get("torn_day", 0)) != int(s.day): s.log["torn_day"] = int(s.day); s.log["torn"] = 0
	if int(s.log.torn) >= perk("rook"): return false
	s.log.torn = int(s.log.torn) + 1; return true


static func morning() -> void:
	if perk("june") > 0: Game.pay(15 * perk("june"), "An envelope from Ma")
	if perk("desmond") > 0: Game.s.fans += [0, 5, 15][perk("desmond")]


## Five little hearts for a card.
class Hearts extends Control:
	var n := 0
	func _init(k: int) -> void: n = k; custom_minimum_size = Vector2(132, 24); mouse_filter = Control.MOUSE_FILTER_IGNORE; size_flags_vertical = Control.SIZE_SHRINK_CENTER
	func _draw() -> void:
		for i in 5:
			var c := Vector2(14 + i * 26, 11); var p := PackedVector2Array()
			for a in 22: var u := a * TAU / 22.0; p.append(c + Vector2(16.0 * pow(sin(u), 3.0), -(13.0 * cos(u) - 5.0 * cos(2 * u) - 2.0 * cos(3 * u) - cos(4 * u))) * .66)
			draw_colored_polygon(p, Ink.RED if i < n else Color("e4d9c2")); p.append(p[0]); draw_polyline(p, Ink.LINE, 2.5, true)
