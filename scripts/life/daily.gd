class_name Daily
## Three small challenges a day, the same three for everybody. Each pays on the spot, and all three pay a bonus.

# counter, words, how many, pay
const POOL := [
	["foes", "Put down %d crooks", 8, 50], ["parries", "Block %d hits at the last moment", 3, 50], ["aces", "Dodge %d hits at the last moment", 3, 50], ["bowled", "Knock %d crooks over with another crook", 3, 50],
	["thrown", "Throw %d heavy things", 4, 40], ["saves", "Answer %d calls", 4, 60], ["favours", "Do %d small favours", 2, 40], ["wallruns", "Run up %d buildings", 3, 40], ["overdrives", "Reach Overdrive", 1, 60],
	["meals", "Eat at %d food carts", 2, 40], ["pages", "Find a lost comic page", 1, 40], ["autographs", "Sign %d autographs", 2, 40], ["races", "Finish a sky run", 1, 50], ["perches", "Perch on %d rooftop edges", 3, 40], ["km", "Fly %d kilometres", 12, 40], ["spectacular", "Reach a Spectacular streak", 1, 50],
]
const BONUS := 60
static var _t := 0.0


## Any running total, wherever it is kept.
static func count(k: String) -> int:
	var s := Game.s
	match k:
		"saves", "rep", "day", "fans", "money": return int(s[k])
		"pages": return s.pages.size()
		"cards": return s.cards.size()
		"suits": return s.owned.size()
		"runs": return s.runs.size()
	return int(s.log.get(k, 0))


## Which three belong to a day.
static func pick(day: int) -> Array:
	var r := RandomNumberGenerator.new(); r.seed = day * 977 + 31; var a := []
	while a.size() < 3:
		var i := r.randi() % POOL.size(); if not i in a: a.append(i)
	return a


static func roll() -> void:
	var s := Game.s; if int(s.daily.get("day", 0)) == int(s.day): return
	var jobs := []; for i: int in pick(s.day):
		if POOL[i][0] == "pages" and s.pages.size() >= Favours.PAGES: i = 5
		jobs.append([i, count(POOL[i][0]), false])
	s.daily = {"day": int(s.day), "jobs": jobs, "all": false}


## [words, so far, how many, pay, done]
static func today() -> Array:
	roll(); var out := []
	for j: Array in Game.s.daily.jobs:
		var q: Array = POOL[int(j[0])]; out.append([(q[1] as String).replace("%d", str(q[2])), clampi(count(q[0]) - int(j[1]), 0, q[2]) if not j[2] else q[2], q[2], q[3], j[2]])
	return out


static func step(dt: float) -> void:
	_t -= dt; if _t > 0.0 or int(Game.s.tut) < 4: return
	_t = .5; roll(); var left := 0
	for j: Array in Game.s.daily.jobs:
		if j[2]: continue
		var q: Array = POOL[int(j[0])]
		if count(q[0]) - int(j[1]) >= int(q[2]): j[2] = true; Game.pay(int(q[3]), "Daily challenge"); Game.bump("dailies"); Game.hud.award("Challenge done", (q[1] as String).replace("%d", str(q[2])))
		else: left += 1
	if left == 0 and not Game.s.daily.all: Game.s.daily.all = true; Game.pay(BONUS, "All three challenges"); Game.bump("perfect_days"); Game.hud.award("Clean sweep", "All three of today's challenges")
