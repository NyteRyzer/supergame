class_name Traffic
extends Node3D
## Cars on the grid near the player, stand-ins for parked ones, and anything heavy on wheels.

const LANE := 2.3
var cars: Array[Car] = []
var proxies := {}             # scenery id to Car
var count := 17
var _t := 0.0
var clock := 0.0              # seconds into the traffic lights' round


func _focus() -> Vector3:
	return Game.hero.global_position if Game.hero else Vector3.ZERO


## What a car sees at the crossing by p, driving along the avenue (z) or the street (x): 2 green, 1 amber, 0 red.
static func light(t: float, p: Vector3, along_z: bool) -> int:
	var q := fposmod(t + (floorf(p.x / Plan.PITCH) + floorf(p.z / Plan.PITCH)) * 3.0 + (9.0 if along_z else 0.0), 18.0)
	return 2 if q < 7.0 else 1 if q < 8.6 else 0


## Is the car coming up to a line it has to wait at?
func held(c: Car) -> bool:
	if c.has_meta("highway") or c.state != Car.DRIVE: return false
	var f := c.fwd(); var n := c.nose(); var z := absf(f.z) > absf(f.x)
	if absf(f.z if z else f.x) < .96 or not Plan.in_city(n): return false
	var mid := Vector3((floorf(n.x / Plan.PITCH) + .5) * Plan.PITCH, 0, (floorf(n.z / Plan.PITCH) + .5) * Plan.PITCH)
	var gap := (mid - n).dot(f) - 9.2
	return gap > -.6 and gap < 1.5 + c.speed * c.speed / 26.0 and light(clock, mid, z) < 2


func _process(dt: float) -> void:
	clock = fposmod(clock + dt, 18.0); RenderingServer.global_shader_parameter_set("u_signal", clock)


func _physics_process(dt: float) -> void:
	if Game.hero == null or Game.hero.indoors: return
	for i in range(cars.size() - 1, -1, -1):
		if not is_instance_valid(cars[i]) or cars[i].dead: cars.remove_at(i)
	_t -= dt
	if _t < 0.0: _t = .35; _fill(); _stand_ins()
	for c: Car in cars.duplicate():
		if c.dead or c.is_queued_for_deletion(): continue
		c.step(dt)
		if c.way.size() < 2 and (c.state == Car.DRIVE or (c.state == Car.RUNAWAY and not c.has_meta("straight"))): _route(c)
		if c.state == Car.RUNAWAY: _plough(c)
	_catching(dt)


# ------------------------------------------------------------------ the grid
static func _line(i: int) -> float: return (i + .5) * Plan.PITCH


static func road_open(a: Vector2i, d: Vector2i) -> bool:
	var b := a + d
	if b.x < -Plan.NX - 1 or b.x > Plan.NX or b.y < -Plan.NZ - 1 or b.y > Plan.NZ: return false
	if d.x != 0 and mini(a.x, b.x) == Plan.RIVER - 1 and not (_line(a.y) in Plan.BRIDGES): return false
	return true


func _route(c: Car) -> void:
	var at: Vector2i = c.get_meta("node"); var d: Vector2i = c.get_meta("dir")
	if c.has_meta("highway"): c.way.append(c.global_position + c.fwd() * 200.0); return
	var opts := []
	for q: Vector2i in [d, d, d, Vector2i(-d.y, d.x), Vector2i(d.y, -d.x)]:
		if road_open(at, q): opts.append(q)
	if opts.is_empty(): opts = [-d]
	var n: Vector2i = opts[randi() % opts.size()]
	var o := Vector3(_line(at.x), 0, _line(at.y)); var side := Vector3(-n.y, 0, n.x) * LANE; var nd := Vector3(n.x, 0, n.y)
	c.way.append(o + side + nd * 9.0)
	var b := at + n
	c.way.append(Vector3(_line(b.x), 0, _line(b.y)) + side - nd * 9.0)
	c.set_meta("node", b); c.set_meta("dir", n)


func _fill() -> void:
	var f := _focus(); var high := f.y > 170.0; var n := 0
	for c: Car in cars.duplicate():
		if c.state == Car.RUNAWAY or c.has_meta("keep"): continue
		n += 1
		if c.global_position.distance_to(Vector3(f.x, 0, f.z)) > 230.0 or high: c.queue_free(); cars.erase(c)
	if high: return
	if f.x < -960.0:
		if absf(f.z - Plan.HIGHWAY_Z) < 260.0 and f.x > Plan.TOWN.x + 300.0 and n < 6: _spawn_highway(f)
		return
	if n >= int(count * [.7, 1.0, 1.4][clampi(Game.opts.quality, 0, 2)]) or not Plan.in_city(f): return
	for tries in 4:
		var i := floori(f.x / Plan.PITCH) + randi_range(-2, 1); var j := floori(f.z / Plan.PITCH) + randi_range(-2, 1)
		var d: Vector2i = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)][randi() % 4]
		var a := Vector2i(i, j)
		if a.x < -Plan.NX - 1 or a.x > Plan.NX or a.y < -Plan.NZ - 1 or a.y > Plan.NZ or not road_open(a, d): continue
		var nd := Vector3(d.x, 0, d.y); var p := Vector3(_line(a.x), 0, _line(a.y)) + nd * randf_range(16, 70) + Vector3(-d.y, 0, d.x) * LANE
		if p.distance_to(f) < 55.0 or _crowded(p): continue
		var r := randf(); var k := "sedan" if r < .36 else "coupe" if r < .56 else "taxi" if r < .78 else "van" if r < .90 else "bus" if r < .95 else "police"
		var c := add_car(k, p, atan2(-nd.x, -nd.z), Color.WHITE if k in ["taxi", "bus", "police"] else Color(Scatter.PAINT[randi() % Scatter.PAINT.size()]))
		c.set_meta("node", a + d); c.set_meta("dir", d); c.way = [Vector3(_line(a.x + d.x), 0, _line(a.y + d.y)) + Vector3(-d.y, 0, d.x) * LANE - nd * 9.0]; c.speed = 8.0
		return


func _spawn_highway(f: Vector3) -> void:
	var s := 1.0 if randf() < .5 else -1.0; var p := Vector3(clampf(f.x + s * randf_range(90, 200), Plan.TOWN.x + 400.0, -960.0), 0, Plan.HIGHWAY_Z + (LANE if randf() < .5 else -LANE))
	if _crowded(p): return
	var east := p.z > Plan.HIGHWAY_Z
	var c := add_car(["sedan", "coupe", "van", "bus"][randi() % 4], p, -PI * .5 if east else PI * .5, Color(Scatter.PAINT[randi() % Scatter.PAINT.size()])); c.set_meta("highway", true); c.set_meta("node", Vector2i.ZERO); c.set_meta("dir", Vector2i.ZERO); c.top = 24.0; c.speed = 20.0; c.way = [p + c.fwd() * 200.0]


func add_car(k: String, p: Vector3, yaw: float, tint := Color.WHITE) -> Car:
	var c := Car.make(k, tint); c.yaw = yaw; add_child(c); c.global_position = p; c.rotation.y = yaw; c.reset_physics_interpolation(); cars.append(c)
	return c


func _crowded(p: Vector3) -> bool:
	for c in cars:
		if is_instance_valid(c) and c.global_position.distance_to(p) < 14.0: return true
	return false


## Anything in the road just ahead.
func blocked(c: Car) -> bool:
	var f := c.fwd(); var n := c.nose(); var look := 3.0 + c.speed * .8
	var h := Game.hero
	if h.global_position.y < 3.0 and _ahead(n, f, h.global_position, look, 1.6): return true
	for o in cars:
		if o != c and is_instance_valid(o) and _ahead(n, f, o.global_position, look + o.size.z * .5, 1.9): return true
	for e in Foe.all:
		if not e.down and _ahead(n, f, e.global_position, look, 1.6): return true
	for q in Heavy.all:
		if q.state == Heavy.REST and _ahead(n, f, q.global_position, look, 2.0): return true
	return Game.crowd != null and Game.crowd.in_road(n, f, look)


static func _ahead(n: Vector3, f: Vector3, p: Vector3, l: float, w: float) -> bool:
	var to := p - n; var k := to.dot(f)
	return k > -.5 and k < l and (to - f * k).length() < w


## Solid stand-ins for parked cars close enough to bump into or pick up.
func _stand_ins() -> void:
	var sc := Game.world.scatter; var want := sc.cars_near(_focus(), 26.0).slice(0, 14)
	for id: int in proxies.keys():
		if not id in want or not is_instance_valid(proxies[id]):
			if is_instance_valid(proxies[id]): proxies[id].queue_free()
			proxies.erase(id)
	for id: int in want:
		if proxies.has(id): continue
		var it: Dictionary = sc.items[id]; var c := Car.make(it.kind, it.tint, false); c.id = id; c.state = Car.PARKED; add_child(c); c.global_transform = it.xf; c.reset_physics_interpolation(); c.yaw = it.xf.basis.get_euler().y; proxies[id] = c


# ------------------------------------------------------------------ the hero and cars
func _all() -> Array:
	var a := []
	for c: Variant in cars: a.append(c)
	for c: Variant in proxies.values(): a.append(c)
	return a.filter(func(c: Variant) -> bool: return is_instance_valid(c) and not c.dead)


func nearest(p: Vector3, r: float) -> Car:
	var b: Car = null
	for c: Car in _all():
		if c.has_meta("nolift"): continue
		var q := c.global_transform.affine_inverse() * p; var e := c.size * .5
		var d := Vector3(maxf(absf(q.x) - e.x, 0), clampf(absf(q.y) - c.size.y, 0, 9), maxf(absf(q.z) - e.z, 0)).length()
		if d < r * .5 and d < r: r = d * 2.0 + .001; b = c
	return b


## A getaway car close enough to fly into.
func fleeing(p: Vector3, r: float) -> Car:
	for c: Car in _all():
		if c.state == Car.RUNAWAY and c.smash_on and not c.dead and c.global_position.distance_to(p) < r: return c
	return null


func smashable(p: Vector3, f: Vector3, r: float) -> Car:
	var c := nearest(p + f, r)
	return c if c and c.smash_on and c.global_position.distance_to(p) < 6.0 else null


## Shockfront pushes cars once it is strong enough, and always bowls over small things.
func gust(o: Vector3, f: Vector3, reach: float, pw: float) -> void:
	for c: Car in _all():
		var to := c.global_position + Vector3(0, .8, 0) - o; var d := to.length()
		if d < reach * .8 and to.normalized().dot(f) > .6 and pw >= 1.6: c.smash(f * 13.0 + Vector3(0, 7, 0), pw)
		elif d < reach and to.normalized().dot(f) > .6 and c.state != Car.PARKED:
			c.speed *= .2
			if c.state == Car.DRIVE: c.state = Car.STOPPED; c.wait = 3.0
			elif c.state == Car.RUNAWAY and c.kind != "bus":
				c.state = Car.STOPPED; c.wait = 9999.0
				if Game.director: Game.director.vehicle_stopped(c)
	var sc := Game.world.scatter
	for i in 5:
		var id := sc.near(o + f * reach * randf_range(.2, .8) + Vector3(randf_range(-5, 5), -1.3, randf_range(-5, 5)), 5.0, false)
		if id < 0 or not sc.items[id].kind in ["trash", "newsbox", "mailbox", "bench", "crate", "barrel"]: continue
		var it: Dictionary = sc.take(id); var h := Heavy.make(it.kind, it.tint, id); Game.world.add_child(h); h.global_position = it.xf.origin + Vector3(0, .6, 0); h.throw(f * randf_range(9, 16) + Vector3(0, 7, 0), .3)


## A runaway shoves lesser traffic out of its way.
func _plough(c: Car) -> void:
	if c.speed < 6.0: return
	for o in cars:
		if o != c and is_instance_valid(o) and not o.dead and o.smash_on and o.global_position.distance_to(c.nose()) < 3.2 + o.size.z * .3:
			var side := (o.global_position - c.global_position).cross(Vector3.UP).normalized()
			o.smash(c.fwd() * 8.0 + side * 6.0 + Vector3(0, 5, 0), .4)


func quake(p: Vector3, reach: float, pw: float) -> void:
	for c: Car in _all():
		var to := c.global_position - p; var d := to.length()
		if d < reach and pw >= 1.6: c.smash(to.normalized() * 7.0 + Vector3(0, 11, 0), pw)
		elif d < reach + 12.0 and c.state == Car.DRIVE: c.speed = 0; c.state = Car.STOPPED; c.wait = 4.0


func chill(o: Vector3, f: Vector3, reach: float, n: float) -> void:
	for c in cars:
		if not is_instance_valid(c): continue
		var to := c.global_position - o
		if to.length() > reach or to.normalized().dot(f) < .8: continue
		c.cold = minf(c.cold + n * .8, 1.6)
		if randf() < .1: Game.fx.puff(c.global_position + Vector3(0, .4, 0), 1, Color("dff6fb"), .5, 1.0)
		if c.state == Car.RUNAWAY and c.cold > .95 and c.speed < 2.0:
			c.state = Car.STOPPED; c.wait = 9999.0
			if Game.director: Game.director.vehicle_stopped(c)


## Stand in front with your guard up and a moving vehicle has a very bad day.
func _catching(dt: float) -> void:
	var h := Game.hero; var any := false
	for c: Car in _all():
		var n := c.nose(); var to := h.global_position - n; to.y = 0
		if not c.caught:
			if h.blocking and c.speed > 4.0 and h.global_position.y < c.global_position.y + 2.5 and to.length() < 2.4 + c.speed * dt * 2 and to.dot(c.fwd()) > -1.0:
				c.caught = true; c.state = Car.RUNAWAY if c.state == Car.RUNAWAY else Car.STOPPED; h.power("strength"); h.shake(.9); h.eye.impact(); Game.fx.word("SKREEEE!", n + Vector3(0, 2.4, 0), 1.5); Sfx.play("skid"); Sfx.play("crash"); Game.bump("caught")
		if c.caught:
			any = c.speed > .3
			var decel := 9.0 + 7.0 * Game.stat("strength", "damage")
			c.speed = move_toward(c.speed, 0.0, decel * dt); c.global_position += c.fwd() * c.speed * dt
			h.global_position = Vector3(n.x, Plan.ground(n.x, n.z), n.z) + c.fwd() * (.55 + c.speed * dt); h.velocity = Vector3.ZERO; h.mode = Hero.WALK
			h.yaw = c.yaw + PI; h.rotation.y = h.yaw; h.bracing = 1.0
			for s: float in [-1.0, 1.0]:
				if randf() < dt * 30: Game.fx.puff(h.global_position + Vector3(s * .3, .1, 0), 2, Color("d8cfc4"), .5, 3.0)
			if c.speed <= .3:
				c.caught = false; c.wait = 8.0; h.bracing = 0.0
				if c.state == Car.RUNAWAY: c.state = Car.STOPPED; c.wait = 9999.0
				if c.has_meta("incident") and Game.director: Game.director.vehicle_stopped(c)
				if Game.crowd: Game.crowd.wow(h.global_position, 40.0)
	if not any and h.bracing > 0.0 and not (Game.director and Game.director.holding()): h.bracing = 0.0
