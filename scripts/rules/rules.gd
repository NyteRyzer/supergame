class_name Rules
## Every number and rule in the game as plain functions: no nodes, no signals, no engine state.
## A port to another engine only needs this file and data/balance.json.

static var _b: Dictionary
static var _s: Dictionary


static func bal() -> Dictionary:
	if _b.is_empty():
		_b = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	return _b


static func suits() -> Dictionary:
	if _s.is_empty():
		_s = JSON.parse_string(FileAccess.get_file_as_string("res://data/suits.json"))
	return _s


# ------------------------------------------------------------------ the mask rule
## $20 each time powers are used without the mask on, and only if a pedestrian saw it.
## since is the time in seconds since the last citation.
static func fine_due(masked: bool, seen_by: int, since: float) -> int:
	if masked or seen_by <= 0 or since < bal().fine.grace:
		return 0
	return int(bal().fine.amount)


## Could a pedestrian at p, facing dir, see something at target? Line of sight is checked separately.
static func in_view(p: Vector3, dir: Vector3, target: Vector3) -> bool:
	var f: Dictionary = bal().fine
	var to := target - p
	var d := to.length()
	if d <= f.hear_range: return true
	if d > f.see_range: return false
	# people notice things overhead, so only the flat direction matters
	var a := Vector2(dir.x, dir.z); var b := Vector2(to.x, to.z)
	if b.length() < 2.0 or a.length() < .001: return true
	return rad_to_deg(absf(a.angle_to(b))) <= f.see_angle


# ------------------------------------------------------------------ money
static func rent(home: String) -> int:
	return int(bal().homes[home].rent)


## Pay for an incident. grade runs 0..1.
static func bounty(kind: String, grade: float, path: String) -> int:
	var base: float = bal().incidents[kind].bounty
	return int(roundf(base * bal().paths[path].bounty * (.6 + .6 * clampf(grade, 0, 1))))


## 0..1 from the share of people safe, how fast, and how badly you were knocked about.
static func incident_grade(saved: float, time_left: float, hurt: float) -> float:
	return clampf(saved * .55 + clampf(time_left, 0, 1) * .3 + (1.0 - clampf(hurt, 0, 1)) * .15, 0, 1)


static func letter(g: float) -> String:
	return "A+" if g >= .95 else "A" if g >= .85 else "B" if g >= .7 else "C" if g >= .5 else "D"


static func shift_pay(photo: float, headline: float, hour: float) -> int:
	var s: Dictionary = bal().star
	var p: float = s.photo * clampf(photo, 0, 1) + s.headline * clampf(headline, 0, 1)
	if photo >= .8 and headline >= .8: p += s.bonus_front_page
	if hour > s.deadline: p *= .5
	return int(roundf(p))


## An editor who trusts you pays a little better: 0.85 to 1.15.
static func trust_factor(trust: float) -> float:
	return .85 + clampf(trust, 0, 100) * .003


static func gpa(marks: Array) -> float:
	if marks.is_empty(): return 0.0
	var t := 0.0
	for m: float in marks: t += m
	return t / marks.size() * 4.0


static func stipend(marks: Array) -> int:
	return int(roundf(bal().college.stipend * gpa(marks.slice(-8)) / 4.0))


# ------------------------------------------------------------------ suits
static func repair_cost(wear: float, suit: String, home: String) -> int:
	if wear < .01: return 0
	var s: Dictionary = bal().suit
	var price: float = suits().suits[suit].price
	var off: float = bal().homes[home].get("repair_off", 0.0)
	return int(ceilf((s.repair_base + price * s.repair_rate) * wear * (1.0 - off)))


static func can_buy(money: int, price: int) -> bool:
	return money >= price


# ------------------------------------------------------------------ powers bought with money
static func powers_at_start() -> Dictionary:
	var d := {}
	for id: String in bal().powers: d[id] = int(bal().powers[id].start)
	return d


## Price of the next tier, or -1 once a power is maxed out.
static func power_price(id: String, tier: int, path := "hero") -> int:
	var cost: Array = bal().powers[id].cost
	if tier >= cost.size(): return -1
	return int(roundf(cost[tier] * (1.0 - bal().paths[path].get("upgrade_off", 0.0)) / 5.0) * 5.0)


static func power(id: String, stat: String, tier: int) -> float:
	var a: Array = bal().powers[id][stat]
	return a[clampi(tier, 0, a.size() - 1)]


static func can_lift(kind: String, strength: int) -> bool:
	return strength >= int(bal().weights.get(kind, 1))


## How hard the city hits back. how is one of the names in the balance sheet.
const DYES := ["main", "second", "accent", "capec"]
## A suit in somebody's own colours: their look carries the dyes, so friends see them too.
static func dyed(id: String, look: Dictionary) -> Dictionary:
	var d: Dictionary = suits().suits[id]; var all: Variant = look.get("dyes", {})
	if not all is Dictionary or not all.get(id) is Dictionary: return d
	d = d.duplicate(); var y: Dictionary = all[id]
	for k: String in DYES: if y.has(k) and Color.html_is_valid(str(y[k])): d[k] = str(y[k])
	if y.has("accent"): d.erase("boot"); d.erase("glove")
	return d


static func hard(how: String, k: String) -> float: return float(bal().difficulty.get(how, bal().difficulty.normal)[k])


# ------------------------------------------------------------------ progress
static func xp_for(level: int) -> int:
	var l: Dictionary = bal().levels
	return int(l.base * pow(l.growth, level - 1))


## Total experience to [level, into this level, needed for the next].
static func level_of(xp: int) -> Array:
	var lv := 1
	while lv < int(bal().levels.max) and xp >= xp_for(lv):
		xp -= xp_for(lv); lv += 1
	return [lv, xp, xp_for(lv)]


static func max_hp(level: int) -> float:
	return bal().hero.hp + (level - 1) * bal().levels.hp


static func damage(base: float, level: int) -> float:
	return base * (1.0 + (level - 1) * bal().levels.damage)


static func top_speed(base: float, level: int) -> float:
	return base * (1.0 + (level - 1) * bal().levels.speed)


# ------------------------------------------------------------------ the day
static func clock_text(h: float) -> String:
	var hh := int(h) % 24; var m := int((h - floorf(h)) * 60.0)
	m -= m % 5
	return "%d:%02d %s" % [12 if hh % 12 == 0 else hh % 12, m, "AM" if hh < 12 else "PM"]


static func weekday(day: int) -> String:
	return ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"][(day - 1) % 7]


## How busy the pavements are, 0..1.
static func crowd(h: float) -> float:
	if h < 5.0 or h >= 23.5: return .15
	if h < 7.0: return .4
	if h < 9.5 or (h >= 12 and h < 13.5) or (h >= 16.5 and h < 19): return 1.0
	if h < 21.0: return .75
	return .4


## Weighted pick of the next incident. r is 0..1; recent kinds are skipped.
static func pick_incident(r: float, recent: Array, heroics: int) -> String:
	var t := 0.0; var pool := {}
	for k: String in bal().incidents:
		if k in recent or bal().incidents[k].weight <= 0: continue
		if k == "machine" and heroics < 3: continue
		if k == "robbery" and heroics < 1: continue
		if k == "airliner" and heroics < 5: continue
		if k in ["bomb", "train"] and heroics < 1: continue
		if k in ["jets", "meteor"] and heroics < (2 if k == "jets" else 4): continue
		pool[k] = float(bal().incidents[k].weight); t += pool[k]
	r *= t
	for k: String in pool:
		r -= pool[k]
		if r <= 0: return k
	return "mugging"
