class_name Goals
## What to do next, in one line. The first day is a short guided story; after that it reads your life.

static func reached(what: String) -> void:
	var s := Game.s
	match int(s.tut):
		0: if what in ["star", "college"] and what == s.path: s.tut = 1
		1: if what == "work": s.tut = 2
	Game.save()


## The first rescue ends the guided part: from here on it is your life.
static func first_save() -> void:
	Game.s.tut = 4; Mail.send("june", "Saw you on the news. Well, saw a cape. Call your mother.")
	Game.say("The city is yours. Open the phone with %s for work, powers, suits and the scanner." % Game.key("phone"), "good")


static func left(_place: String) -> void:
	if int(Game.s.tut) == 2 and Game.director.now == null: Game.director.call_out("mugging", Plan.sidewalk_near(Game.hero.global_position + Vector3(150, 0, 130)))


static func now() -> Dictionary:
	var s := Game.s; var P := Plan.PLACES
	if Game.places and Game.places.races.on >= 0: return Game.places.races.goal()
	if Game.hero.indoors: return _inside(s)
	if Game.places and Game.places.first.wanted() and Game.director.now == null: return Game.places.first.goal()
	if s.way.has("x"): return {"text": "Waypoint: " + str(s.way.name), "pos": Vector3(s.way.x, Plan.ground(s.way.x, s.way.z) + 4, s.way.z)}
	match int(s.tut):
		0: return {"text": "First day. Go in to %s" % P[s.path].name, "pos": P[s.path].pos + Vector3(0, 4, 0)} if s.path != "hero" else {}
		2:
			if Game.director.now: return {"text": "Somebody needs help! Suit up with %s, then press %s twice to fly" % [Game.key("suit"), Game.key("jump")] if not Game.hero.suited else "%s at %s. Follow the red marker" % [Game.director.now.title(), Plan.corner(Game.director.now.pos)]}
			return {"text": "Have a look around. The scanner will ring any moment"}
	var j: Dictionary = s.job
	if j.has("score"): return {"text": "Write the headline at your desk before 5 PM", "pos": P.star.pos + Vector3(0, 4, 0)}
	if j.has("kind"): return {"text": "Photograph %s%s" % [j.place, ". No clear view from here: follow the marker" if Scoop.blind(Game.hero) else ""], "pos": _over(j.x, j.z)}
	var wk: bool = (s.day - 1) % 7 < 5
	if wk and s.path == "star" and s.shift_day != s.day and s.hour < 17.0 and s.hour > 6.0: return {"text": "Shift at the Daily Star, 8 to 5", "pos": P.star.pos + Vector3(0, 4, 0)}
	if wk and s.path == "college" and s.class_done != s.day and s.hour < 17.5 and s.hour > 6.0: return {"text": "Class at Metro University, 8 to 5:30", "pos": P.college.pos + Vector3(0, 4, 0)}
	if s.path == "college" and s.hw_due: return {"text": "Homework is waiting on your desk", "pos": P[s.home].pos + Vector3(0, 4, 0)}
	if s.hour > 22.0 or s.hour < 5.0: return {"text": "Getting late. Home and sleep, or one more patrol", "pos": P[s.home].pos + Vector3(0, 4, 0)}
	if Story.ready(): return {"text": Story.teaser()}
	var cheap := 9999; var nm := ""
	for id: String in Rules.bal().powers:
		var c := Rules.power_price(id, Game.tier(id), s.path); if c > 0 and c < cheap: cheap = c; nm = Rules.bal().powers[id].name
	if s.money >= cheap + 60 and nm != "" and int(s.hour) % 4 < 2: return {"text": "You can afford an upgrade: %s, on your phone" % nm}
	return _spare(s) if Game.director.now == null or not Game.director.tracking else {}


## Nothing you have to do: something you might like to, changed every two hours.
static func _spare(s: Dictionary) -> Dictionary:
	var p := Game.hero.global_position; var k := (int(s.hour) / 2 + int(s.day)) % 3
	if k == 0:
		var best := ""; var far := 2400.0
		for n: String in Plan.SIGHTS: if not n in s.cards: var d: float = Plan.SIGHTS[n].distance_to(p); if d < far: far = d; best = n
		if best != "": return {"text": "Free time. See the sights: " + best, "pos": _over(Plan.SIGHTS[best].x, Plan.SIGHTS[best].z)}
	if k == 1:
		var best := -1; var far := 2400.0
		for i in Races.RUNS.size(): if int(s.log.get("medal%d" % i, 3)) > 0: var d: float = Races.RUNS[i].at.distance_to(p); if d < far: far = d; best = i
		if best >= 0: var a: Vector3 = Races.RUNS[best].at; return {"text": "Free time. Try a sky run: " + Races.RUNS[best].name, "pos": Vector3(a.x, Plan.ground(a.x, a.z) + 3.6, a.z)}
	var c := int(s.chapter)
	if c < Story.AT.size() and int(s.saves) < Story.AT[c]: var n: int = Story.AT[c] - int(s.saves); return {"text": "Patrol the city. %d more %s until something big turns up" % [n, "rescue" if n == 1 else "rescues"]}
	return {"text": "The city is quiet. Fly around, help somebody, find a lost page"}


static var _tops := {}
## Just above whatever stands there, so the marker is never buried in a building.
static func _over(x: float, z: float) -> Vector3:
	var k := Vector2i(int(x), int(z))
	if not _tops.has(k):
		var hit := Game.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 700, z), Vector3(x, -20, z), 1)); _tops[k] = Vector3(x, (hit.position.y if not hit.is_empty() else Plan.ground(x, z)) + 6.0, z)
	return _tops[k]


static func _inside(s: Dictionary) -> Dictionary:
	var r: String = Game.places.room.kind if Game.places and Game.places.room else ""
	if r == "newsroom" and s.path == "star": return {"text": "Paper's put to bed. Head outside: the rest of the day is yours"} if s.shift_day == s.day else {"text": "Write the headline at your desk"} if s.job.has("score") else {"text": "Out to photograph " + str(s.job.place)} if s.job.has("kind") else {"text": "Talk to Odette, the city editor"}
	if r == "lecture" and s.path == "college": return {"text": "Take your seat"} if s.class_done != s.day else {"text": "Class dismissed. The rest of the day is yours"}
	if r == "home" and s.hw_due: return {"text": "Homework is on the desk"}
	return {}
