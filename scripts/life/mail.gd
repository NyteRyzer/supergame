class_name Mail
## Texts from people who know half of your life.

const DAILY := [
	["june", "Morning, honey. Pa says the weather is good for flying kites. He winked when he said it."], ["odette", "Whoever has the good camera, bring it back. Whoever has the good photos, bring those too."], ["priya", "You left your bag in the lab. It has a boot print on it. On the inside."],
	["walt", "Ravens game Friday. Bring a coat."], ["bess", "Got a new roll of the stretchy stuff. Come by the shop."], ["rook", "Quiet night. I don't trust it."], ["desmond", "Did you see the flier last night? I was in the bathroom. I am always in the bathroom."], ["june", "There's pie. That's the whole message."], ["okafor", "Office hours are open. Bring your theory about the bus."],
]


static func send(who: String, text: String) -> void:
	var s := Game.s; s.mail.push_front({"who": Folk.ALL[who].name if Folk.ALL.has(who) else who, "text": text, "day": s.day, "new": true}); s.mail = s.mail.slice(0, 24)
	Game.say("%s: %s" % [(s.mail[0].who as String), text if text.length() < 70 else text.left(67) + "..."]); Sfx.play("text")


static func morning() -> void:
	var m: Array = DAILY[Game.s.day % DAILY.size()]; send(m[0], m[1])
