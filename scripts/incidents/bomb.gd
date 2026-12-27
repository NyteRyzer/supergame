class_name Bomb
extends Incident
## Something is ticking on the pavement. It has to be somewhere else when it stops.

const HIGH := 55.0            # far enough over the street to hurt nobody
var it: Heavy
var _tick := 0.0
var _cold := 0.0
var _last := Vector3.ZERO
var _lamp: MeshInstance3D


func begin() -> void:
	total = 25; note = "Pick it up and get it high into the sky, or into the river"
	it = Heavy.make("barrel", Color.WHITE); add_child(it); for q in it.mid.get_children(): q.queue_free()
	var m := Mesher.new(); var steel := Mesher.col("4a4660"); var red := Mesher.col("d9342b")
	for i in 3: m.prism(Vector3((i - 1) * .44, -.42, 0), Mesher.ngon(10, .21), .84, red, -1, 0, Mesher.col("f2dcc0")); m.prism(Vector3((i - 1) * .44, -.18, 0), Mesher.ngon(10, .225), .10, steel); m.prism(Vector3((i - 1) * .44, .10, 0), Mesher.ngon(10, .225), .10, steel)
	m.box(Vector3(0, -.24, .26), Vector3(.72, .46, .16), steel); m.box(Vector3(0, -.08, .35), Vector3(.52, .22, .03), Mesher.col("1d1830")); m.beam(Vector3(-.3, .22, .2), Vector3(-.44, .45, 0), .03, Mesher.col("ffd23f")); m.beam(Vector3(.3, .22, .2), Vector3(.44, .45, 0), .03, Mesher.col("3a7ca5"))
	it.mid.add_child(m.node()); it.size = Vector3(1.3, .9, .6); it.r = .7
	_lamp = MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .10; s.height = .20; _lamp.mesh = s; _lamp.position = Vector3(0, .34, .26); _lamp.material_override = Fx.paint(Color("ff4a3a")); it.mid.add_child(_lamp)
	it.set_down(pos, 0.0); _last = pos
	for i in 6: person(Plan.sidewalk_near(pos + Vector3(cos(i * 1.05), 0, sin(i * 1.05)) * 11.0), ["cower", "point"][i % 2])


func marks() -> Array: return [it.global_position + Vector3(0, 1.6, 0)] if is_instance_valid(it) else [_last]
func up() -> float: return _last.y - Plan.ground(_last.x, _last.z)
func status() -> String: return ("%d m up" % int(up())) if up() > 6.0 else "Frozen" if _cold > 0.0 else ""


func step(dt: float) -> void:
	if not is_instance_valid(it): _dud(); return          # it went into the water
	_last = it.global_position; pos = _last; it.age = 0.0; _cold -= dt
	if _cold > 0.0: time += dt * .75
	var wait := clampf(time / 30.0, .12, 1.0); _tick += dt
	_lamp.visible = _tick < wait * .5
	if _tick > wait: _tick = 0.0; Sfx.at("tick", _last, 1.0)
	if it.state == Heavy.FLY and up() > HIGH and it.vel.y < 9.0: _bang(true)
	elif it.state == Heavy.HELD: note = "Throw it! %s" % Game.key("light") if up() > HIGH + 5.0 or Plan.is_water(_last.x, _last.z) else "Higher! %d m to go" % int(maxf(HIGH + 5.0 - up(), 1.0)) if up() > 3.0 else "Fly it up out of the street, or out to the river"


func grab_point(p: Vector3) -> Dictionary:
	return {"do": "again", "node": it, "label": "Pick up the bomb"} if is_instance_valid(it) and it.state == Heavy.REST and hero().held == null and p.distance_to(it.global_position) < 3.4 else {}


func chill(o: Vector3, f: Vector3, r: float, _n: float) -> void:
	if not is_instance_valid(it): return
	var to := it.global_position - o
	if to.length() < r and to.normalized().dot(f) > .6:
		if _cold <= 0.0: Game.fx.glints(it.global_position, 8, 1.2, Fx.COLD, .4); Game.fx.word("ice", it.global_position + Vector3(0, 1.4, 0), .9); note = "The clock is freezing up. Move it!"
		_cold = 6.0


func late() -> void: _bang(up() > HIGH - 12.0 or Plan.is_water(_last.x, _last.z))


func _bang(ok: bool) -> void:
	var h := hero(); if h.held == it: h.held = null
	var p := _last; Game.fx.blast(p, 11.0 if ok else 8.0); Game.fx.word("KABOOM!", p + Vector3(0, 5, 0), 3.0); Game.fx.sparks(p, Fx.much(40), 26.0, Color("ffd23f"), Vector3.UP, 180.0); Sfx.play("boom"); h.shake(1.0 if h.center_dist(p) < 60.0 else .4)
	if h.center_dist(p) < 13.0: h.hurt(30.0, p, 22.0)
	it.queue_free(); it = null
	if ok: saved = total; Game.bump("bombs"); cast[0].say("Best fireworks all year!", 4.0)
	else: Foe.blast(p, 9.0, 60.0, 14.0); Game.say("Everyone was behind the tape, but the block has no windows left.", "bad")
	close(ok)


func _dud() -> void:
	saved = total; Game.bump("bombs"); for i in 8: Game.fx.spray(_last + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)), 3.4)
	Game.fx.word("BLUB!", _last + Vector3(0, 6, 0), 2.0); Sfx.at("boom", _last, .5); close(true)


func wrap() -> void:
	if hero().held == it: hero().held = null
	if is_instance_valid(it): it.queue_free()
	super()
