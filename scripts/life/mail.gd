class_name Mail
## Texts from people who know half of your life. You can write back.

# who, what, then two answers and what comes back
const DAILY := [
	["june", "Morning, honey. Pa says the weather is good for flying kites. He winked when he said it.", ["Tell him I'll bring a big one.", "He's already waxing the string."], ["Is he okay?", "He's outside winking at the goat."]],
	["odette", "Whoever has the good camera, bring it back. Whoever has the good photos, bring those too.", ["On my desk by nine.", "I'll believe it at nine."], ["I have neither.", "Then bring coffee."]],
	["priya", "You left your bag in the lab. It has a boot print on it. On the inside.", ["Don't open the side pocket.", "I opened the side pocket. I have questions. I'll wait."], ["Weird!", "SO weird. See you at eight."]],
	["walt", "Ravens game Friday. Bring a coat.", ["Wouldn't miss it.", "You missed the last six. Bring two coats."], ["Might be late.", "Kickoff's at seven. Come in from the top."]],
	["bess", "Got a new roll of the stretchy stuff. Come by the shop.", ["What color?", "Trouble. It comes in trouble."], ["My elbows thank you.", "They should. Those elbows are art."]],
	["rook", "Quiet night. I don't trust it.", ["I'll keep an eye open.", "Keep both. And the mask on."], ["Get some sleep, Sergeant.", "Ha. That's good. You should write for the paper."]],
	["desmond", "Did you see the flier last night? I was in the bathroom. I am always in the bathroom.", ["I'll wave next time. I mean, THEY might.", "What? What does that mean? Call me."], ["You missed a good one.", "Don't tell me. TELL ME."]],
	["june", "There's pie. That's the whole message.", ["On my way.", "Shoes OFF at the porch."], ["Save me a slice.", "I made two. I know you."]],
	["okafor", "Office hours are open. Bring your theory about the bus.", ["It involves a lot of friction.", "Delightful. Bring the friction."], ["What bus?", "The one with your hand prints in it."]],
]


static func send(who: String, text: String, opts := []) -> void:
	var s := Game.s; s.mail.push_front({"id": who, "who": Folk.ALL[who].name if Folk.ALL.has(who) else who, "text": text, "day": s.day, "new": true, "opts": opts, "said": ""}); s.mail = s.mail.slice(0, 24)
	Game.say("%s: %s" % [(s.mail[0].who as String), text]); Sfx.play("text")


static func morning() -> void: var m: Array = DAILY[Game.s.day % DAILY.size()]; send(m[0], m[1], m.slice(2))


## Writes back. They are never long about it.
static func reply(m: Dictionary, i: int) -> void:
	var o: Array = m.opts[i]; m.said = o[0]; m.opts = []; Friends.warm(m.id, "text"); Sfx.play("text")
	Game.get_tree().create_timer(6.0).timeout.connect(func() -> void: if Game.playing: send(m.id, o[1]))
