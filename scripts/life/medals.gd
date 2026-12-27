class_name Medals
## Thirty medals for everything you get up to. Each pays once.

# name, what for, counter, how many, cash
const LIST := [
	["First Call", "Answer a call", "saves", 1, 25], ["On Patrol", "Answer 10 calls", "saves", 10, 75], ["City's Finest", "Answer 50 calls", "saves", 50, 250], ["Legend", "Answer 150 calls", "saves", 150, 600],
	["Lawn Chairs", "Put down 25 crooks", "foes", 25, 60], ["Crowd Control", "Put down 200 crooks", "foes", 200, 300], ["Not Today", "Block 10 hits at the last moment", "parries", 10, 80], ["Breeze", "Dodge 10 hits at the last moment", "aces", 10, 80],
	["Strike", "Knock down two with one crook", "strikes", 1, 60], ["League Night", "Bowl over 30 crooks", "bowled", 30, 150], ["Overdriven", "Reach Overdrive 5 times", "overdrives", 5, 120], ["Heavy Lifting", "Throw 30 heavy things", "thrown", 30, 100],
	["Straight Up", "Run up 10 buildings", "wallruns", 10, 60], ["Gargoyle", "Perch on 10 rooftop edges", "perches", 10, 60], ["Frequent Flier", "Fly 100 kilometres", "km", 100, 100], ["Around the World", "Fly 1,000 kilometres", "km", 1000, 400],
	["Rock Star", "Stop a meteor", "meteors", 1, 120], ["Mind the Gap", "Stop a runaway train", "trains", 1, 80], ["Cutting It Fine", "Get rid of a bomb", "bombs", 1, 80], ["Smooth Landing", "Bring down an airliner", "airliner", 1, 150],
	["Cat Person", "Rescue 5 cats", "cats", 5, 80], ["Up and Away", "Return 5 balloons", "balloons", 5, 80], ["Your Biggest Fan", "Reach 1,000 followers", "fans", 1000, 100], ["Household Name", "Reach 10,000 followers", "fans", 10000, 400],
	["Street Food", "Eat at 15 carts", "meals", 15, 60], ["Collector", "Find 12 comic pages", "pages", 12, 120], ["Well Dressed", "Own 8 suits", "suits", 8, 200], ["Postmark", "Find 8 postcards", "cards", 8, 100],
	["Ringmaster", "Set a time on all four sky runs", "runs", 4, 100], ["Team Player", "Call Magpie 5 times", "teamups", 5, 80],
]
static var _t := 0.0


static func has(i: int) -> bool: return i in Game.s.medals


static func step(dt: float) -> void:
	_t -= dt; if _t > 0.0: return
	_t = .7
	for i in LIST.size():
		if has(i) or Daily.count(LIST[i][2]) < LIST[i][3]: continue
		(Game.s.medals as Array).append(i); Game.pay(LIST[i][4], "Medal: " + LIST[i][0]); Game.hud.award(LIST[i][0], LIST[i][1], true); return      # one at a time, so each gets its moment
