class_name Scoop
extends Node3D
## What the Star sends you to photograph: where to stand, what to point at, and the scene itself when there was trouble.

# the middle of it, how far it reaches, and a good spot to stand
const SIGHT := {
	"Halden Bridge": [Vector3(440, 24, 44), 27.0, Vector3(405.5, 0, 116)], "Boardwalk Pier": [Vector3(874, 23, 606), 21.0, Vector3(912, 0, 666)], "Founders Park": [Vector3(0, 7.5, -440), 7.5, Vector3(0, 0, -416)],
	"The Drum": [Vector3(-352, 14, 440), 33.0, Vector3(-290, 0, 386)], "Harborview": [Vector3(704, 66, -88), 56.0, Vector3(618, 0, -40)],
}
static var picture: Image       # the last one you filed
var _set: Node3D
var _for := {}
var _cast: Array[Person] = []


static func job() -> Dictionary: var j: Dictionary = Game.s.job; return j if j.get("kind", "") == "photo" else {}


## The middle of the subject and how big it is.
static func subject() -> Array:
	var j := job(); if j.is_empty(): return []
	if SIGHT.has(j.place) and j.story == "sight": return [SIGHT[j.place][0], SIGHT[j.place][1]]
	var c := Vector3(j.get("cx", j.x), 0, j.get("cz", j.z)); return [c + Vector3(0, Plan.ground(c.x, c.z) + 1.7, 0), 4.2]


## Sets up where to go for an assignment: a sight, or the street where it happened.
static func send(s: Dictionary, story: String, place: String, at := Vector3.ZERO) -> void:
	var c := at; var stand: Vector3
	if story == "sight": c = SIGHT[place][0]; stand = SIGHT[place][2]
	else: stand = c + _along(c) * 11.0
	s.job = {"kind": "photo", "story": story, "place": place, "x": stand.x, "z": stand.z, "cx": c.x, "cz": c.z, "r": 18.0}


## Out from the buildings, and along the pavement.
static func _out(p: Vector3) -> Vector3: var d := p - Plan.block_center(Plan.block_at(p)); return Vector3(signf(d.x), 0, 0) if absf(d.x) > absf(d.z) else Vector3(0, 0, signf(d.z))
static func _along(p: Vector3) -> Vector3: var o := _out(p); var a := o.cross(Vector3.UP); return a if a.dot(Plan.block_center(Plan.block_at(p)) - p) >= 0.0 else -a


## How much of the subject can be seen from somewhere, 0 to 1.
static func seen(from: Vector3, c: Vector3, r: float, right := Vector3.ZERO) -> float:
	var sp := Game.world.get_world_3d().direct_space_state; var n := 0; var d := from.distance_to(c)
	if right == Vector3.ZERO: right = (c - from).cross(Vector3.UP).normalized()
	for o: Vector3 in [Vector3.ZERO, right * r * .5, -right * r * .5, Vector3(0, r * .5, 0), Vector3(0, -r * .35, 0)]:
		var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(from, c + o, 1)); if hit.is_empty() or from.distance_to(hit.position) > d - r * 1.1: n += 1
	return n / 5.0


## Close enough, far enough, and nothing in the way.
static func can_shoot(h: Hero) -> bool:
	var q := subject(); if q.is_empty(): return false
	var d := h.global_position.distance_to(q[0]); return d > q[1] * 1.05 and d < minf(q[1] * 8.0, 170.0) and seen(h.global_position + Vector3(0, 1.62, 0), q[0], q[1]) >= .4


## Near enough, but something is in the way.
static func blind(h: Hero) -> bool: var j := job(); return not j.is_empty() and Vector2(j.x - h.global_position.x, j.z - h.global_position.z).length() < 30.0 and h.mode == Hero.WALK and not can_shoot(h)


func _physics_process(_dt: float) -> void:
	var j := job(); var h := Game.hero
	if _set and (j != _for or h.center_dist(_set.global_position) > 320.0): strike()
	if _set == null and not j.is_empty() and j.story != "sight" and not h.indoors and Vector2(j.get("cx", j.x) - h.global_position.x, j.get("cz", j.z) - h.global_position.z).length() < 240.0: _dress(j)


func strike() -> void:
	for w in _cast: if is_instance_valid(w): w.dress(Person.random_look(w.who)); w.free = true
	_cast.clear(); _set.queue_free(); _set = null


## The street an hour later: a patrol car, the sergeant, somebody in cuffs, and whatever is left of the trouble.
func _dress(j: Dictionary) -> void:
	_for = j; _set = Node3D.new(); add_child(_set); var p := Vector3(j.get("cx", j.x), 0, j.get("cz", j.z)); p.y = Plan.ground(p.x, p.z); _set.global_position = p; var o := _out(p); var a := _along(p); var ya := atan2(-a.x, -a.z)
	var put := func(nm: String, q: Vector3, rot: Vector3, k := Color.WHITE) -> void: var m := Mesher.prop_node(nm, k); _set.add_child(m); m.global_position = q; m.rotation = rot
	put.call("police", p + o * 5.4 - a * 1.5 - Vector3(0, .15, 0), Vector3(0, ya, 0))
	for i in 4: var cone := Mesher.new(); cone.prism(Vector3.ZERO, Mesher.ngon(8, .26), .72, Mesher.col("f2703a"), -1, 0, Color(0, 0, 0, 0), .12); cone.box(Vector3.ZERO, Vector3(.6, .06, .6), Mesher.col("26202f")); var n := cone.node(); _set.add_child(n); n.global_position = p + a * (3.4 if i % 2 else -3.4) + o * (1.9 if i < 2 else -1.6)
	var tape := Mesher.new(); for s: float in [-3.4, 3.4]: tape.beam(a * s + o * 1.9 + Vector3(0, .66, 0), a * s - o * 1.6 + Vector3(0, .66, 0), .07, Mesher.col("ffd23f"))
	_set.add_child(tape.node())
	match j.story:
		"getaway": put.call("coupe", p - a * 1.2 + Vector3(0, 1.45, 0), Vector3(0, ya + .7, PI), Color("d9483b"))
		"bus": put.call("bus", p + o * 5.4 - a * 13.0 - Vector3(0, .15, 0), Vector3(0, ya, 0))
		"meteor", "machine", "raid3":
			var rock := Mesher.new(); for i in 7: var b := i * TAU / 7.0; rock.prism(Vector3(cos(b), 0, sin(b)) * (.7 + (i % 3) * .3), Mesher.ngon(5, .55 + (i % 2) * .25), .5 + (i * 7 % 5) * .28, Mesher.col("4a4364" if j.story == "meteor" else "8a93a6"), -1, 0, Color(0, 0, 0, 0), .5)
			rock.prism(Vector3.ZERO, Mesher.ngon(6, .5), .9, Mesher.col("ff9a4a", Mesher.GLOW), -1, 0, Color(0, 0, 0, 0), .3); var n := rock.node(); _set.add_child(n); n.global_position = p - a * .9
	_cast = [Game.crowd.cast(p + a * 1.5 + o * .4, "talk", ya), Game.crowd.cast(p + a * .1 + o * .7, "hands", ya), Game.crowd.cast(p - o * 1.2 + a * 2.2, "film", ya + PI)]; _cast[0].dress(Folk.ALL.rook.look)


## Files a picture: small enough to print, and kept for next time.
static func keep(im: Image) -> void:
	if im == null: return
	picture = im; if not Game.quiet: im.save_png("user://front.png")


static func texture() -> Texture2D:
	if picture == null and FileAccess.file_exists("user://front.png"): picture = Image.load_from_file("user://front.png")
	return ImageTexture.create_from_image(picture) if picture else null
