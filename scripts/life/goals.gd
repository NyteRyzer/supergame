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
	if s.way.has("x"): return {"text": "Waypoint: " + str(s.way.name), "pos": Vector3(s.way.x, Plan.ground(s.way.x, s.way.z) + 4, s.way.z)}
	match int(s.tut):
		0: return {"text": "First day. Walk to %s, or run with %s" % [P[s.path].name, Game.key("fast")], "pos": P[s.path].pos + Vector3(0, 4, 0)} if s.path != "hero" else {}
		2:
			if Game.director.now: return {"text": "Somebody needs help! Suit up with %s, then press %s twice to fly" % [Game.key("suit"), Game.key("jump")] if not Game.hero.suited else "Follow the red marker"}
			return {"text": "Take a walk. Keep an ear on the scanner"}
	var j: Dictionary = s.job
	if j.has("score"): return {"text": "Write the headline at your desk before 5 PM", "pos": P.star.pos + Vector3(0, 4, 0)}
	if j.has("kind"): return {"text": "Photograph " + str(j.place), "pos": _over(j.x, j.z)}
	var wk: bool = (s.day - 1) % 7 < 5
	if wk and s.path == "star" and s.shift_day != s.day and s.hour < 17.0 and s.hour > 6.0: return {"text": "Shift at the Daily Star, 8 to 5", "pos": P.star.pos + Vector3(0, 4, 0)}
	if wk and s.path == "college" and s.class_done != s.day and s.hour < 17.5 and s.hour > 6.0: return {"text": "Class at Metro University, 8 to 5:30", "pos": P.college.pos + Vector3(0, 4, 0)}
	if s.path == "college" and s.hw_due: return {"text": "Homework is waiting on your desk", "pos": P[s.home].pos + Vector3(0, 4, 0)}
	if s.hour > 22.0 or s.hour < 5.0: return {"text": "Getting late. Home and sleep, or one more patrol", "pos": P[s.home].pos + Vector3(0, 4, 0)}
	if Story.ready(): return {"text": Story.teaser()}
	var cheap := 9999; var nm := ""
	for id: String in Rules.bal().powers:
		var c := Rules.power_price(id, Game.tier(id), s.path); if c > 0 and c < cheap: cheap = c; nm = Rules.bal().powers[id].name
	if s.money >= cheap + 60 and nm != "": return {"text": "You can afford an upgrade: %s, on your phone" % nm}
	return {}


static var _tops := {}
## Just above whatever stands there, so the marker is never buried in a building.
static func _over(x: float, z: float) -> Vector3:
	var k := Vector2i(int(x), int(z))
	if not _tops.has(k):
		var hit := Game.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 700, z), Vector3(x, -20, z), 1)); _tops[k] = Vector3(x, (hit.position.y if not hit.is_empty() else Plan.ground(x, z)) + 6.0, z)
	return _tops[k]


static func _inside(s: Dictionary) -> Dictionary:
	var r: String = Game.places.room.kind if Game.places and Game.places.room else ""
	if r == "newsroom" and s.path == "star": return {"text": "Done for today"} if s.shift_day == s.day else {"text": "Write the headline at your desk"} if s.job.has("score") else {"text": "Out to photograph " + str(s.job.place)} if s.job.has("kind") else {"text": "Talk to Odette, the city editor"}
	if r == "lecture" and s.path == "college": return {"text": "Take your seat"} if s.class_done != s.day else {"text": "Class dismissed"}
	if r == "home" and s.hw_due: return {"text": "Homework is on the desk"}
	return {}
