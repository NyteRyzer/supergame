class_name FirstFlight
extends Node3D
## The first minute outdoors: suit up, get off the ground, and follow a line of rings over the streets to where the day starts.

var rings: Array[Node3D] = []
var at := 0
var _t := 0.0
var _boosted := false
var _open := 0.0              # how long the lesson has been waiting
var _idle := 0.0              # and how long since anything was done about it
var _step := -1               # which instruction is up


## Still to be done? It belongs to the first morning only, and walking to work instead is fine too.
func wanted() -> bool:
	var s := Game.s; return Game.playing and not s.log.has("flown") and (int(s.tut) == 0 or (int(s.tut) == 2 and s.path == "hero" and int(s.saves) == 0)) and not Net.online()


func goal() -> Dictionary:
	if not rings.is_empty(): return {"text": "Follow the rings: %d of %d" % [at + 1, rings.size()], "pos": rings[at].position}
	var s := Game.s; return {"text": "First day at %s. You could take the bus. Or you could fly" % Plan.PLACES[s.path].name, "pos": Goals._over(bound_for().x, bound_for().z)} if s.path != "hero" else {"text": "A whole city, and it needs a hero. Learn to fly it"}


## The one instruction that matters now.
func _teach(h: Hero) -> void:
	var k := Game.key; var kb := not Game.pad and not Game.touch
	var n := 0 if not h.suited else 1 if h.mode != Hero.FLY else 2 if at < 1 else 3 if at < 2 else 4
	var words: String = ["%s to look, %s to walk. Press %s to put on the suit." % [k.call("look"), k.call("move"), k.call("suit")], "Press %s twice to fly." % k.call("jump"), "You fly where you look: hold %s. %s climbs, %s sinks." % ["W" if kb else k.call("move"), k.call("jump"), k.call("sink")],
		"Hold %s to go fast." % k.call("fast"), ("Now tap %s twice and hold it. Hang on!" % k.call("fast")) if kb else "Now hold %s. Hang on!" % k.call("dodge")][n]
	if n != _step: _step = n; Game.hud.hint_t = 0.0
	if h.boost_k > .5: _boosted = true
	if n == 4 and _boosted: Game.hud.hint_t = 0.0; return
	if Game.hud.hint_t < .5 or Game.hud.hint != words: Game.hud.hint = words; Game.hud.hint_t = 1.0


## Where the line ends: work, class, or the middle of town for somebody with nowhere to be.
static func bound_for() -> Vector3:
	var s := Game.s; return Plan.PLACES[s.path].pos if s.path != "hero" else Vector3(44, 0, 44)


static func _road(v: float) -> float: return roundf((v - 44.0) / 88.0) * 88.0 + 44.0


## Up over the nearest avenue, along it, round the corner and down the street the place is on: never through a building.
static func course(from: Vector3, to: Vector3) -> Array[Vector3]:
	var way: Array[Vector3] = []
	if not Plan.in_city(from): way = [from, from + Vector3(620, 0, 40)]
	else: var ax := _road(from.x); var fz := _road(from.z); var sz := _road(to.z); way = [Vector3(from.x, 0, fz), Vector3(ax, 0, fz), Vector3(ax, 0, sz), Vector3(to.x, 0, sz)]
	var total := 0.0; for i in way.size() - 1: total += way[i].distance_to(way[i + 1])
	var n := clampi(roundi(total / 95.0), 5, 9); var out: Array[Vector3] = []
	for k in n:
		var d := lerpf(minf(34.0, total * .2), total, float(k) / (n - 1)); var p := way[-1]
		for i in way.size() - 1:
			var l := way[i].distance_to(way[i + 1])
			if d <= l: p = way[i].lerp(way[i + 1], d / maxf(l, .01)); break
			d -= l
		var u := float(k) / (n - 1); p.y = maxf(Plan.ground(p.x, p.z), 0.0) + 15.0 + sin(u * PI) * 50.0 + u * 6.0; out.append(p)
	return out


func _physics_process(dt: float) -> void:
	if not wanted():
		if not rings.is_empty(): clear()
		return
	var h := Game.hero; _t += dt
	if h.indoors or Game.hud == null: return
	if h.frozen or Game.hud.modal: return
	_open += dt; Game.director.next = maxf(Game.director.next, 5.0)
	_idle += dt      # not interested, or lost: the day goes on without it
	if Game.director.now or (_open > 90.0 and Game.s.path == "hero") or _idle > (45.0 if not rings.is_empty() else 120.0): Game.s.log["flown"] = 1; Game.hud.hint_t = 0.0; clear(); return      # somebody needs help: the rest can be learned on the way
	_teach(h)
	if _swing > 0.0 and at == 0 and not rings.is_empty(): _swing -= dt; var d := rings[0].position - h.chest(); h.eye.yaw = lerp_angle(h.eye.yaw, atan2(-d.x, -d.z), 1.0 - exp(-4.0 * dt)); h.eye.pitch = lerpf(h.eye.pitch, .12, 1.0 - exp(-4.0 * dt))
	if rings.is_empty():
		if h.mode == Hero.FLY: _lay(h)
		return
	for i in rings.size(): rings[i].scale = Vector3.ONE * (1.0 + (.08 * sin(_t * 8.0) if i == at else -.18))
	var hit := -1
	for i in range(at, rings.size()): if h.chest().distance_to(rings[i].position) < 12.5 + h.velocity.length() * dt * .5: hit = i; break      # cutting a corner is allowed
	if hit < 0: return
	_idle = 0.0; while at < hit: rings[at].visible = false; at += 1
	Game.fx.ring(rings[at].position, 9.0, Color("ffd23f")); Game.fx.say_burst(["NICE!", "YES!", "WHOA!", "LOOK AT THAT!", "WOO!", "HA!"][at % 6], rings[at].position + Vector3(0, 3, 0), 1.5); rings[at].visible = false; at += 1; Sfx.play("ring"); Game.rumble(.2, .4, .12)
	if at >= rings.size(): _done()


## The view swings round to the first ring by itself.
var _swing := 0.0
func _lay(h: Hero) -> void:
	at = 0; _idle = 0.0; _swing = .9; var pts := course(h.global_position, bound_for())
	for i in pts.size():
		var g := Races._ring(9.5, Color("ffd23f")); add_child(g); g.position = pts[i]; var to := pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]; g.rotation.y = atan2(to.x, to.z); rings.append(g)


func _done() -> void:
	Game.s.log["flown"] = 1; Game.s.log["tip_move"] = 1; Game.s.log["tip_fly"] = 1; Game.hud.hint_t = 0.0; clear(); Game.pay(40, "First flight"); Sfx.play("win"); Game.hud.banner = "You can fly!"; Game.hud.banner_t = 0.0
	if Game.s.path == "hero": Game.director.next = 2.0
	Game.save()


func clear() -> void:
	for g in rings: g.queue_free()
	rings.clear(); at = 0
