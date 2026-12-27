class_name Incident
extends Node3D
## One emergency. Subclasses set the scene in begin(), run it in step(), and call close() once.

var kind := "mugging"
var pos := Vector3.ZERO       # where the marker points
var limit := 100.0
var time := 100.0
var saved := 0
var total := 1
var over := false
var arrived := false
var age := 0.0
var hits := 0.0               # health lost since arriving
var note := ""                # what to do, shown under the title
var cast: Array[Person] = []
var foes: Array[Foe] = []
var _hp := 0.0
var _idle := 0.0              # seconds since anybody landed anything
var _sum := 0.0


func hero() -> Hero: return Game.hero
func title() -> String: return Rules.bal().incidents[kind].name
func begin() -> void: pass
func step(_dt: float) -> void: pass
func status() -> String: return ""
func marks() -> Array: return [pos]


func person(p: Vector3, state: String, yaw := 0.0) -> Person:
	var w := Game.crowd.cast(p, state, yaw); cast.append(w); return w


func foe(k: String, p: Vector3, yaw := 0.0) -> Foe:
	p.y = Plan.ground(p.x, p.z)
	var f := Foe.spawn(Game.director, k, p, yaw); foes.append(f); f.net_id = foes.size(); return f


## Did that settle the fight?
func last_one() -> bool: return false


func foes_left() -> int:
	var n := 0
	for f: Variant in foes:
		if is_instance_valid(f) and not f.down: n += 1
	return n


func run(dt: float) -> void:
	if over: return
	age += dt
	var h := hero()
	if not arrived and h.center_dist(pos) < 55.0: arrived = true; _hp = h.hp; Game.director.arrived.emit(self)
	if arrived and h.hp < _hp: hits += _hp - h.hp
	_hp = h.hp
	if holds_clock():
		if h.center_dist(pos) > 210.0: close(false); return       # you left
		_round_up(dt)
	else: time -= dt
	if time <= 0.0: late(); return
	step(dt)


## A fight has no clock, so nobody in it may be out of reach for good. After a while with no blow landed, whoever
## is left comes out into the street next to the hero.
func _round_up(dt: float) -> void:
	var sum := _hp; var h := hero()
	for f: Variant in foes:
		if is_instance_valid(f) and not f.down: sum += f.hp
	_idle = _idle + dt if is_equal_approx(sum, _sum) and h.mode != Hero.KO and h.suited else 0.0; _sum = sum
	if _idle < 30.0 or Net.guest(): return
	_idle = 0.0; var n := 0
	for f: Variant in foes:
		if not is_instance_valid(f) or f.down or h.gripped == f: continue
		var q := Director.street(h.global_position) + Vector3(n % 3 - 1, 0, n / 3) * 1.6; q.y = Plan.ground(q.x, q.z) + (2.5 if f.c.has("fly") else .1); n += 1
		if f.state == Foe.HELD: f.let_go(Vector3.ZERO)
		Game.fx.puff(f.center(), 5); f.global_position = q; f.reset_physics_interpolation(); f.vel = Vector3.ZERO; f.mark = h; f._go(Foe.STUN); Game.fx.puff(q + Vector3(0, 1, 0), 5)


## Fights stop the clock once you are there.
func holds_clock() -> bool: return false
func late() -> void: close(false)


func close(ok: bool) -> void:
	if over: return
	over = true
	Game.director.settle(self, ok)


func wrap() -> void:
	for w in cast:
		if is_instance_valid(w):
			w.free = true
			if w.state in ["hands", "help", "cower", "falling", "carried"]: w.state = "cheer"; w.t = 0.0
	for f: Variant in foes:
		if is_instance_valid(f) and not f.down: f.mark = null; f._go(Foe.FLEE)
	Game.expire(self, 20.0)


func grab_point(_p: Vector3) -> Dictionary: return {}
func grabbed(_t: Dictionary) -> void: pass
func delivered(_w: Node3D, _p: Vector3) -> void: pass
func gust(_o: Vector3, _f: Vector3, _r: float) -> void: pass
func chill(_o: Vector3, _f: Vector3, _r: float, _n: float) -> void: pass
func heat(_p: Vector3, _dt: float) -> void: pass
func vehicle_stopped(_c: Car) -> void: pass
func vehicle_gone(_c: Car) -> void: pass
func holding() -> bool: return false
func view() -> float: return 0.0      # how much further back the camera stands while something is being held


# ------------------------------------------------------------------ shared cities
func snapshot() -> Array:
	var a := []
	for f: Variant in foes:
		if is_instance_valid(f): a.append(f.snap())
	return [time, saved, status(), note, title(), a]


func follow(_s: Array) -> void: pass


func told(e: Array) -> void:
	if e.size() < 3: return
	for f: Variant in foes:
		if not is_instance_valid(f) or f.net_id != int(e[1]): continue
		match e[0]:
			"hit": if e.size() >= 6: f.hit(clampf(float(e[2]), 0, 400), (e[3] as Vector3).limit_length(60), bool(e[4]), str(e[5]))
			"burn": f.burn(clampf(float(e[2]), 0, 40))
			"daze": f.daze(clampf(float(e[2]), 0, 8))
			"ice": f.freeze(clampf(float(e[2]), 0, 1))
		return


# ------------------------------------------------------------------ finding a place in the city
## A pavement spot a few blocks from the hero.
static func spot(near := 170.0, far := 520.0) -> Vector3:
	var c := Game.hero.global_position; c.x = clampf(c.x, -820, 820); c.z = clampf(c.z, -640, 640)
	for i in 40:
		var a := randf() * TAU; var r := randf_range(near, far); var p := Vector3(c.x + cos(a) * r, 0, c.z + sin(a) * r)
		if absf(p.x) > 870.0 or absf(p.z) > 700.0 or Plan.block_at(p).x == Plan.RIVER: continue
		if Plan.district(Plan.block_at(p)) in ["river", "park", "memorial", "pier", "star", "bank"]: continue
		return Plan.sidewalk_near(p)
	return Plan.sidewalk_near(c + Vector3(200, 0, 0))


## A tall wall facing a street: {p: foot of the wall, n: facing, h: height}.
static func wall(low: float, high: float) -> Dictionary:
	var sp := Game.world.get_world_3d().direct_space_state
	for i in 60:
		var b := Plan.block_at(spot(140.0, 560.0)); var c := Plan.block_center(b); var q := randi() % 4
		var n: Vector3 = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][q]; var side := n.cross(Vector3.UP)
		var o := c + n * 41.0 + side * randf_range(-18, 18)
		var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(o + Vector3(0, low, 0), o - n * 22.0 + Vector3(0, low, 0), 1))
		if hit.is_empty() or hit.normal.dot(n) < .95 or absf((hit.position - c).dot(n)) < 24.0: continue
		var up := sp.intersect_ray(PhysicsRayQueryParameters3D.create(hit.position - n * 1.2 + Vector3(0, high + 60.0 - low, 0), hit.position - n * 1.2 - Vector3(0, low, 0), 1))
		var top: float = up.position.y if not up.is_empty() else 0.0
		var ok := top > low + 3.0 and top < high
		for s: float in [-6.0, 6.0]:      # wide enough on both sides
			var h2 := sp.intersect_ray(PhysicsRayQueryParameters3D.create(o + side * s + Vector3(0, low, 0), o + side * s - n * 22.0 + Vector3(0, low, 0), 1))
			if h2.is_empty() or absf((h2.position - hit.position).dot(n)) > .3: ok = false
		if ok: return {"p": Vector3(hit.position.x, Plan.CURB, hit.position.z), "n": n, "h": top}
	return {}
