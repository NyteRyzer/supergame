class_name Foe
extends Node3D
## A crook or a rogue machine. Simple movement, a readable wind-up before every attack, and a big fall.

enum { IDLE, CHASE, WIND, HIT, STUN, FLUNG, DOWN, HELD, ICE, FLEE }
const KINDS := {
	"thug": {"hp": 46, "speed": 5.2, "dmg": 9, "range": 1.7, "wind": .55, "reach": .45},
	"gun": {"hp": 38, "speed": 4.6, "dmg": 6, "range": 22.0, "wind": .85, "reach": .45},
	"big": {"hp": 150, "speed": 3.6, "dmg": 20, "range": 2.6, "wind": .95, "reach": .8},
	"drone": {"hp": 60, "speed": 11.0, "dmg": 8, "range": 26.0, "wind": .9, "reach": .9, "fly": 6.0, "scene": "EyeDrone", "tex": "machines", "scale": 1.3},
	"jet": {"hp": 44, "speed": 9.5, "dmg": 6, "range": 24.0, "wind": .95, "reach": .5, "fly": 12.0},
	"meteor": {"hp": 290, "speed": 0.0, "dmg": 0, "range": 0.0, "wind": 1.0, "reach": 4.4, "fly": 0.0, "inert": true},
	"shell": {"hp": 130, "speed": 8.0, "dmg": 18, "range": 3.4, "wind": .8, "reach": 1.4, "scene": "QuadShell", "tex": "machines", "scale": 1.5},
	"boss": {"hp": 720, "speed": 6.0, "dmg": 26, "range": 7.0, "wind": 1.0, "reach": 3.2, "scene": "Trilobite", "tex": "machine_large", "scale": 3.6},
}
const LOOKS := 16
const JACKETS := ["3b3550", "5a3a4a", "2f4a4a", "4a4a5e", "6a4030"]
static var all: Array[Foe] = []
static var _slots := 0          # how many may attack at once

var kind := "thug"
var c := {}
var hp := 40.0
var full := 40.0
var state := IDLE
var t := 0.0
var vel := Vector3.ZERO
var down := false
var metal := false
var reach := .45
var ice := 0.0
var rig: Rig
var anim: AnimationPlayer
var body: Node3D
var home := Vector3.ZERO
var mark: Node3D             # what they are after: the hero, or a victim
var post := ""               # idle pose: "rob", "guard"
var net_id := 0
var _slot := false
var _yaw := 0.0
var _gait := 0.0
var _t := randf() * 9.0
var _bar: Node3D
var _line: MeshInstance3D
var _wait := 0.0
var _mat: ShaderMaterial
var _strafe := 1.0
var _round := 0.0            # which way they are going round something, in radians
var _round_t := 0.0
var _jam := 0.0              # how long they have been getting nowhere
var _hop: Array = []         # over something: [from, to, how high, how long, how far through]
var _shots := 0
var _iced: MeshInstance3D
var _heat := 0.0
var _armed := true
var puppet := false          # moved by the host of a shared city
var dazed := 0.0             # cannot see until this moment, on its own clock
var _bowled: Array = []      # who this one has already knocked over on the way
var _to := Vector3.ZERO
var _to_yaw := 0.0


static func spawn(parent: Node, k: String, p: Vector3, yaw := 0.0, sd := 0) -> Foe:
	var f := Foe.new(); f.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON; f.kind = k; f.c = KINDS[k]; f.hp = f.c.hp * (1.0 + .05 * (Game.level() - 1)) * Game.hard("foe"); f.full = f.hp; f.reach = f.c.reach; f.home = p; f._yaw = yaw
	parent.add_child(f); f.global_position = p; f.rotation.y = yaw
	f._build(sd if sd else randi()); f.reset_physics_interpolation()
	all.append(f)
	return f


func _exit_tree() -> void:
	all.erase(self); _free_slot()


## A machine or a crook that only acts, for scenes.
static func dummy(k: String) -> Foe: var f := Foe.new(); f.kind = k; f.c = KINDS[k]; f.reach = f.c.reach; f.hp = 1.0; f.full = 1.0; f.set_process(false); f.set_physics_process(false); return f
func dress_up() -> void: _build(7); set_process(false); set_physics_process(false)


## One of sixteen looks: [body, pieces]. Few enough to have them all ready before a fight.
static func outfit(k: String, sd: int) -> Array:
	var r := RandomNumberGenerator.new(); r.seed = posmod(sd, LOOKS)
	var l := {"skin": r.randi() % 6, "hair": ["beanie", "buzz", "short", "cap", "none"][r.randi() % 5], "hairc": r.randi() % 5, "hatc": JACKETS[r.randi() % 5], "top": ["jacket", "hoodie", "jacket"][r.randi() % 3], "topc": JACKETS[r.randi() % 5], "underc": "d9d2c4", "bottom": "jeans", "bottomc": ["2f3550", "3a3340", "4a4a4a"][r.randi() % 3], "shoes": "2b2737", "maskc": ["b8332a", "2c2738", "d8a83a"][r.randi() % 3], "extra": ["m_bandana"] if r.randf() < .6 else ["m_balaclava"]}
	if "m_balaclava" in l.extra: l.hair = "none"
	return ["big" if k == "big" else ["cm", "cm", "cf"][r.randi() % 3], Parts.civilian(l)]


func _build(sd: int) -> void:
	metal = c.has("scene") or c.has("inert")
	if c.has("inert"): _rock(); return
	if metal:
		body = (load("res://assets/enemies/%s.gltf" % c.scene) as PackedScene).instantiate(); body.scale = Vector3.ONE * c.scale; body.rotation.y = PI; add_child(body)
		_mat = ShaderMaterial.new(); _mat.shader = load("res://shaders/machine.gdshader"); _mat.set_shader_parameter("map", load("res://assets/enemies/%s.png" % c.tex))
		for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false): m.material_override = _mat
		anim = body.find_children("*", "AnimationPlayer", true, false)[0]
		for a in ["Idle", "Run", "Walk"]:
			if anim.has_animation(a): anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		anim.play("Idle")
		return
	rig = Rig.new(); add_child(rig); body = rig; var o := outfit(kind, sd)
	rig.setup(o[0], o[1]); rig.expression("angry"); rig.fist = .9
	if kind == "big": rig.scale = Vector3.ONE * 1.12
	if kind == "jet": _pack()
	if kind in ["gun", "jet"]:
		var g := Mesher.prop_node("pistol"); g.name = "Gun"; g.scale = Vector3.ONE * 1.3; g.top_level = true; g.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; add_child(g)


## A lump of space rock with a hot underside.
func _rock() -> void:
	body = Node3D.new(); add_child(body); var m := Mesher.new(); var r := RandomNumberGenerator.new(); r.seed = 4; var ico := SphereMesh.new(); ico.radius = 4.6; ico.height = 9.2; ico.radial_segments = 11; ico.rings = 6
	var a := ico.get_mesh_arrays(); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ii: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var off := {}
	for i in v.size(): var k := v[i].snapped(Vector3.ONE * .1); if not off.has(k): off[k] = r.randf_range(.76, 1.12); 
	for i in v.size(): v[i] *= off[v[i].snapped(Vector3.ONE * .1)]
	for i in range(0, ii.size(), 3):
		var p := [v[ii[i]], v[ii[i + 1]], v[ii[i + 2]]]; var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
		if n.length() < .001: continue
		m.tri(p[0], p[1], p[2], n.normalized(), Mesher.col("ff8a2a", Mesher.GLOW) if r.randf() < .16 else Mesher.col(["6a5a5e", "7b696a", "574a52"][r.randi() % 3]))
	body.add_child(m.node())


func _pack() -> void:
	var m := Mesher.new(); var steel := Mesher.col("8d93a8"); var red := Mesher.col("d9483b")
	for s: float in [-.13, .13]: m.prism(Vector3(s, -.24, .22), Mesher.ngon(8, .105), .42, steel, -1, 0, red, .8); m.prism(Vector3(s, -.34, .22), Mesher.ngon(8, .07), .11, Mesher.col("3b3550"), -1, 0, Color(0, 0, 0, 0), 1.4)
	m.box(Vector3(0, -.12, .16), Vector3(.24, .22, .10), Mesher.col("3b3550"))
	var g := m.node(); g.name = "Pack"; g.top_level = true; g.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; add_child(g)
	for s: float in [-.13, .13]:
		var c2 := MeshInstance3D.new(); c2.mesh = Fx.cone(1.0); c2.material_override = Fx.paint(Color("ffb03a")); c2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; c2.name = "Jet%d" % int(s > 0); g.add_child(c2); Fx.cone_to(c2, Vector3(s, -.36, .22), Vector3.DOWN, .55, .11)


func center() -> Vector3:
	return global_position + Vector3(0, 1.1 if not metal else reach * .8, 0)


static func nearest(p: Vector3, r: float) -> Foe:
	var b: Foe = null
	for f in all:
		if f.down: continue
		var d := f.center().distance_to(p)
		if d < r: r = d; b = f
	return b


## Best target in a direction: near and in front wins.
static func best(p: Vector3, dir: Vector3, r: float) -> Foe:
	var b: Foe = null; var bs := 1e9
	for f in all:
		if f.down or f.state == HELD: continue
		var to := f.center() - p - Vector3(0, 1.1, 0); var d := to.length() - f.reach
		if d > r: continue
		var a := 1.0 - to.normalized().dot(dir.normalized())
		if a > 1.1 and d > 3.0: continue
		var s := d + a * 7.0
		if s < bs: bs = s; b = f
	return b


static func blast(p: Vector3, r: float, dmg: float, push: float) -> void:
	for f: Foe in all.duplicate():
		var to := f.center() - p; var d := to.length()
		if f.down or d > r + f.reach: continue
		f.hit(dmg * lerpf(1.0, .4, d / r), to.normalized() * push + Vector3(0, push * .5, 0), true, "blast")


static func left() -> int:
	var n := 0
	for f in all:
		if not f.down: n += 1
	return n


# ------------------------------------------------------------------ being hit
func can_grip() -> bool: return not puppet and not metal and kind != "big" and state != FLUNG and not down


func hit(dmg: float, push: Vector3, heavy: bool, how := "punch") -> bool:
	if down or state == HELD and how != "thrown": return false
	if Game.style and how != "pal" and how != "spin": Game.style.hit()
	if puppet: flash(); Net.event(["hit", net_id, dmg, push, heavy, how]); return true
	if state == ICE: dmg *= 2.0; Game.fx.chunks(center(), 14, Color("bfeaf5"), .25, 9.0); Game.fx.word("ice", center() + Vector3(0, 1, 0), 1.0); Sfx.at("shatter", center()); _thaw()
	hp -= dmg; _show_bar(); _free_slot(); _hide_line()
	flash()
	var tough := kind in ["big", "shell", "boss"]
	if hp <= 0.0: _fall(push + Vector3(0, 4, 0))
	elif heavy and kind != "boss" and (not tough or dmg > 40.0): _go(FLUNG); vel = push * (.55 if tough else 1.0); vel.y = maxf(vel.y, 5.0)
	elif not tough or dmg > 18.0:
		if state != FLUNG: _go(STUN)
		vel = push * .6
	return true


func flash() -> void:
	var f := func(v: float) -> void:
		if rig: rig.flash(v)
		elif _mat: _mat.set_shader_parameter("flash", v)
	f.call(.9); create_tween().tween_method(f, .9, 0.0, .14)


func burn(n: float) -> void:
	if down: return
	if puppet:
		_heat += n
		if _heat > 3.0: Net.event(["burn", net_id, _heat]); _heat = 0.0; flash()
		return
	if state == ICE: _thaw()
	hp -= n; _heat += n; _show_bar()
	if _heat > 9.0:
		_heat = 0.0; flash(); Game.fx.word("zap", center() + Vector3(0, .8, 0), .6)
		if kind == "gun" and _armed: _armed = false; c = KINDS.thug.duplicate(); c.hp = full; var g := get_node_or_null("Gun"); if g: g.queue_free(); Game.fx.say_burst("HOT HOT HOT!", center() + Vector3(0, 1.4, 0), .8)
		if state in [IDLE, CHASE, WIND] and kind != "boss": _go(STUN); _free_slot(); _hide_line()
	if hp <= 0.0: _fall(Vector3(0, 5, 0))


## Blinded for a while. Machines short out and sink.
func daze(secs: float) -> void:
	if down or state in [HELD, ICE]: return
	if puppet: Net.event(["daze", net_id, secs]); return
	dazed = _t + secs * (.45 if kind == "boss" else 1.0); _free_slot(); _hide_line()
	if state != FLUNG: _go(STUN)
	if rig: var z := Fx.Dizzy.new(); z.who = rig; z.life = secs; rig.add_child(z)
	elif anim: anim.pause(); Game.fx.sparks(center(), Fx.much(14), 9.0)


func freeze(n: float) -> void:
	if down or state == ICE or state == HELD: return
	if puppet:
		ice += n
		if ice > .15: Net.event(["ice", net_id, ice]); ice = 0.0
		return
	ice += n * (.35 if kind in ["big", "shell"] else .12 if kind == "boss" else 1.0)
	if ice >= 1.0:
		_go(ICE); _free_slot(); _hide_line(); Sfx.at("freeze", center()); vel = Vector3.ZERO
		Game.fx.facing(Fx.STAR, center(), 1.7 + reach, Fx.COLD, .28); Game.fx.glints(center(), 7, 1.0 + reach * .5, Fx.COLD, .36); Game.fx.spikes(Vector3(global_position.x, Plan.ground(global_position.x, global_position.z), global_position.z) if absf(global_position.y - Plan.ground(global_position.x, global_position.z)) < 1.0 else global_position, 1.3 + reach, 9, Color("ffffff"), Color("6fb7dd"), 4.5)
		_iced = MeshInstance3D.new(); var b := Mesher.new(); b.prism(Vector3(0, -.1, 0), Mesher.ngon(7, reach + .5), 2.3 if not metal else reach * 2.0 + .4, Color(.75, .93, .98), -1, 0, Color(.9, .98, 1), .62); _iced.mesh = b.mesh(); _iced.material_override = Fx.ice(); add_child(_iced)
		if anim: anim.pause()


func _thaw() -> void:
	ice = 0.0
	if _iced: _iced.queue_free(); _iced = null
	if anim: anim.play()
	if state == ICE: _go(STUN)


func collar(_by: Hero) -> void: _go(HELD); _free_slot(); _hide_line(); vel = Vector3.ZERO


func let_go(v: Vector3) -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON; reset_physics_interpolation()
	if v.length() < 1.0: _go(FLUNG); vel = Vector3(0, 1, 0); hp -= 4
	else: _go(FLUNG); vel = v


func _fall(push: Vector3) -> void:
	down = true; state = DOWN; t = 0.0; vel = push; hp = 0
	if anim: anim.play("TurnOff" if anim.has_animation("TurnOff") else "Hit"); Game.fx.blast(center(), 1.4 if kind != "boss" else 5.0); Sfx.at("boom", center())
	var pk := get_node_or_null("Pack"); if pk: pk.queue_free(); Game.fx.blast(center() + Vector3(0, .4, 0), 1.0); Sfx.at("hiss", center())
	if rig: var z := Fx.Dizzy.new(); z.who = rig; rig.add_child(z); Game.fx.facing(Fx.DOTS, center(), 2.6, ["ffd23f"], .35, true, 0.0)
	if _bar: _bar.queue_free(); _bar = null
	var g := get_node_or_null("Gun"); if g: g.queue_free()
	if _iced: _iced.queue_free()
	Game.bump("foes")
	if not puppet and Game.director and Game.director.now and Game.director.now.last_one(): Game.style.paid_until = Time.get_ticks_msec() + 4000; if push.length() > 6.0: Game.hero.finisher(self)


func _go(s: int) -> void:
	state = s; t = 0.0; _hop = []; _jam = 0.0
	if s == FLUNG: _bowled.clear()


# ------------------------------------------------------------------ in someone else's city
func snap() -> Array: return [net_id, kind, global_position, _yaw, state, hp / full]


func told(a: Array) -> void:
	_to = a[2]; _to_yaw = a[3]
	if a[5] < hp / full - .001: hp = a[5] * full; _show_bar()
	if a[4] != state:
		if a[4] == DOWN and not down: _fall(Vector3(0, 4, 0)); return
		if state == ICE: _thaw()
		if a[4] == ICE: puppet = false; ice = 1.0; freeze(1.0); puppet = true
		_go(a[4])


func _follow(dt: float) -> void:
	if down:
		_drift(dt)
		if t > 9.0: queue_free()
	else: global_position = global_position.lerp(_to, 1.0 - exp(-12.0 * dt)) if global_position.distance_to(_to) < 25.0 else _to; _yaw = lerp_angle(_yaw, _to_yaw, 1.0 - exp(-12.0 * dt)); rotation.y = _yaw


# ------------------------------------------------------------------ thinking
func _physics_process(dt: float) -> void:
	if get_tree().paused: return
	t += dt; _t += dt; _wait -= dt
	if state != ICE: ice = maxf(ice - dt * .12, 0.0)
	if puppet: _follow(dt); return
	if c.has("inert"):
		if state == ICE and t > 4.0: _thaw()
		return
	var h := Net.nearest(global_position); var p := global_position
	match state:
		DOWN:
			_drift(dt)
			if t > 14.0 or (metal and t > 5.0): Game.fx.puff(p + Vector3(0, .3, 0), 6); queue_free()
		FLUNG:
			_drift(dt)
			if t > .25 and vel.length() < 1.2: _go(STUN)
		HELD: pass
		ICE:
			if t > 5.0: _thaw()
		STUN:
			vel = vel.move_toward(Vector3.ZERO, 22 * dt); _move(vel * dt)
			if c.has("fly") and _t < dazed: global_position.y = lerpf(global_position.y, _under(global_position) + .2, 1.0 - exp(-2.4 * dt))
			if t > (.42 if not metal else .3) and _t > dazed:
				if anim and not anim.is_playing(): anim.play()
				_go(CHASE if mark or post == "" else CHASE); mark = h
		IDLE:
			if h and h.suited and h.center_dist(center()) < 17.0: mark = h; _go(CHASE); _wait = randf_range(.2, .9)
			elif h and h.center_dist(center()) < 6.0 and not h.suited and post == "guard": mark = h; _go(CHASE); _wait = .8
		CHASE: _chase(dt, h)
		WIND:
			_look_at(h.global_position, dt, 9.0)
			if kind in ["gun", "drone", "boss", "jet"]: _aim_line(h.chest(), clampf(t / c.wind, 0, 1))
			if t >= c.wind: _go(HIT); _strike(h)
		HIT:
			if kind == "shell" and t < .5: _move(_fwd() * 17.0 * dt); _bump_hero(h)
			if kind in ["gun", "drone", "boss", "jet"] and _shots > 0 and t > .13: t = 0.0; _shots -= 1; _shoot(h)
			if t > (.5 if _shots <= 0 else 9.0): _go(CHASE); _free_slot(); _wait = randf_range(.7, 1.7)
		FLEE:
			_look_at(p + (p - (h.global_position if h else Vector3.ZERO)), dt, 6.0); _move(_fwd() * 7.0 * dt)
			if t > 7.0: queue_free()


func _fwd() -> Vector3: return Vector3(-sin(_yaw), 0, -cos(_yaw))


func _look_at(p: Vector3, dt: float, rate: float) -> void:
	var d := p - global_position
	_yaw = lerp_angle(_yaw, atan2(-d.x, -d.z), 1.0 - exp(-rate * dt)); rotation.y = _yaw


func _chase(dt: float, h: Hero) -> void:
	if h == null or h.mode == Hero.KO or h.indoors: _look_at(home, dt, 4.0); return
	if not _hop.is_empty(): _vault(dt); return
	var to := h.global_position - global_position; var up := to.y; to.y = 0; var d := to.length()
	_look_at(h.global_position, dt, 7.0)
	if d > 95.0: _go(IDLE); return
	var rng: float = c.range; var far := kind in ["gun", "drone", "jet"]
	var can := _wait <= 0.0 and _clear(h) and (d < rng + .3 and (far or up < 2.6 or kind == "boss"))
	if can and (_slot or _slots < 2 or kind == "boss"):
		if not _slot: _slot = true; _slots += 1
		_go(WIND); Sfx.at("tell", center()); return
	var step := Vector3.ZERO; var side := _fwd().cross(Vector3.UP) * _strafe
	if randf() < dt * .5: _strafe = -_strafe
	if far:
		if d > rng * .7: step = _fwd()
		elif d < 7.0: step = -_fwd()
		else: step = side * .5
	elif d > rng * (.8 if _slots < 2 or _slot else 2.6): step = _fwd()
	else: step = side * .45 if not _slot else Vector3.ZERO
	for o in all:                 # keep off each other's toes
		if o == self or o.down: continue
		var q := global_position - o.global_position; q.y = 0
		if q.length() < reach + o.reach + .5: step += q.normalized() * .6
	step = step.limit_length(1.0); _gait = step.length() * c.speed; var was := global_position; _round_t -= dt
	if _round_t > 0.0 and step.length() > .3: step = step.rotated(Vector3.UP, _round)
	_move(step * c.speed * dt); var got := Vector2(global_position.x - was.x, global_position.z - was.z).length()
	_jam = _jam + dt if step.length() > .5 and got < c.speed * dt * .3 else maxf(_jam - dt * 2.0, 0.0)
	if _jam > .16: _jam = 0.0; _find_way(_fwd() if _round_t <= 0.0 else step.normalized())
	if c.has("fly"):
		var ty: float = Plan.ground(global_position.x, global_position.z) + c.fly + sin(_t * 1.3) * .8 + clampf(up, 0, 60.0) * .8
		global_position.y = lerpf(global_position.y, ty, 1.0 - exp(-2.0 * dt))


## Something is in the way: over it if it is low enough, or round the side with more room.
func _find_way(f: Vector3) -> void:
	var sp := get_world_3d().direct_space_state; var p := global_position; var chest_ := p + Vector3(0, .9, 0)
	if not metal and not c.has("fly") and sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.1, 0), p + Vector3(0, 2.1, 0) + f * 3.4, 1)).is_empty():
		for i in 7:
			var q := p + f * (1.4 + i * .5) + Vector3(0, 2.1, 0); var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(q, q - Vector3(0, 3.2, 0), 1)); var y: float = hit.position.y if not hit.is_empty() else Plan.ground(q.x, q.z)
			if absf(y - p.y) < .45: _hop = [p, Vector3(q.x, y, q.z), 1.9, .34 + .05 * i, 0.0]; Sfx.at("hop", p); return
	var best := 0.0; var room := .8
	for a: float in [.75, -.75, 1.25, -1.25, 1.75, -1.75, 2.4, -2.4]:
		var g := f.rotated(Vector3.UP, a); var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(chest_, chest_ + g * 4.0, 3)); var l: float = (4.0 if hit.is_empty() else chest_.distance_to(hit.position)) * (1.0 - absf(a) * .16) + (.5 if signf(a) == signf(_round) and _round_t > -1.0 else 0.0)
		if l > room: room = l; best = a
	_round = best; _round_t = .55 if best != 0.0 else 0.0


## Hands on it and over, like anybody late for something.
func _vault(dt: float) -> void:
	_hop[4] = minf(_hop[4] + dt / float(_hop[3]), 1.0); var u: float = _hop[4]; global_position = (_hop[0] as Vector3).lerp(_hop[1], u) + Vector3(0, sin(u * PI) * float(_hop[2]), 0); _gait = 6.0
	if u >= 1.0: _hop = []; Game.fx.puff(global_position, 3, Color("d8cfc4"), .5, 2.0)


func _clear(h: Hero) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(center(), h.chest(), 1)).is_empty()


func _strike(h: Hero) -> void:
	_hide_line()
	match kind:
		"gun", "drone", "jet": _shots = 2; _shoot(h)
		"shell": Sfx.at("dash", center())
		"boss":
			var d := h.global_position.distance_to(global_position)
			if d < 9.5:
				Game.fx.quake(global_position, 9.0, ["d9342b", "ff6a4a", "fff8d8"]); Sfx.at("slam", center()); h.shake(.6)
				if h.global_position.y - global_position.y < 3.5: h.hurt(c.dmg, center(), 14.0)
			else: _shots = 4; _shoot(h)
		_:
			var to := h.chest() - center()
			if to.length() < c.range + .9 and to.normalized().dot(_fwd()) > .2: h.hurt(c.dmg, center(), 5.0 if kind != "big" else 12.0); Sfx.at("hit", center())
			else: Sfx.at("swish", center())
	if anim: anim.play("Attack")


func _bump_hero(h: Hero) -> void:
	if h.chest().distance_to(center()) < 2.6: h.hurt(c.dmg, center(), 12.0); t = .5


func _shoot(h: Hero) -> void:
	var from := center() + _fwd() * (reach + .3) + Vector3(0, .25 if not metal else 0.0, 0)
	var d := (h.chest() + h.velocity * .06 - from).normalized() + Vector3(randf_range(-.03, .03), randf_range(-.02, .02), randf_range(-.03, .03))
	Shot.fire(from, d.normalized() * (58.0 if kind in ["gun", "jet"] else 40.0), c.dmg if kind != "boss" else 10.0, metal); Sfx.at("shot" if kind == "gun" else "zap", from); Game.fx.facing(Fx.STAR, from, .55, Fx.HOT if kind == "gun" else ["b3266b", "ff5a8a", "fff0f6"], .10, false, .15); Game.fx.puff(from, 1, Color("efe6d6"), .22, 1.0)


func _free_slot() -> void:
	if _slot: _slot = false; _slots = maxi(_slots - 1, 0)


# ------------------------------------------------------------------ moving
func _move(d: Vector3) -> void:
	if d.length() < .0001: return
	var p := global_position
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, .9, 0), p + Vector3(0, .9, 0) + d.normalized() * (reach + .35) + d, 3)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty(): d = d.slide(hit.normal) if hit.normal.length() > .5 else _outward(p) * d.length(); d.y = 0
	p += d
	if not c.has("fly"): p.y = _under(p)
	global_position = p


## Wedged inside something: the way back to open street.
func _outward(p: Vector3) -> Vector3: var o := Director.street(p) - p; o.y = 0; return o.normalized()


## Floor below a point: the ground, or a roof if standing on one.
func _under(p: Vector3) -> float:
	var g := Plan.ground(p.x, p.z)
	if p.y > g + 1.5:
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.0, 0), Vector3(p.x, g - .5, p.z), 1))
		if not hit.is_empty(): g = maxf(g, hit.position.y)
	return g


## Knocked through the air: bounces off walls, skids to a stop.
func _drift(dt: float) -> void:
	if vel.length() < .05 and state == DOWN: return
	vel.y -= 21.0 * dt
	var p := global_position; var n := p + vel * dt; var o := Vector3(0, .8, 0)
	if vel.length() > 3.0:
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + o, n + o + vel.normalized() * .5, 1))
		if not hit.is_empty():
			if hit.normal.length() < .5: vel = Vector3.ZERO; n = p + _outward(p) * 6.0 * dt
			elif absf(hit.normal.y) < .5:
				if vel.length() > 10.0: Game.fx.word("land", hit.position + hit.normal, .9); Game.fx.puff(hit.position, 9, Color("d8cfc4"), .7, 5.0); Sfx.at("thud", p); hp -= 14.0 if not down else 0.0
				vel = vel.bounce(hit.normal) * .35; n = p + hit.normal * .1
	var g := _under(n)
	if n.y <= g:
		n.y = g
		if vel.y < -5.0: Game.fx.puff(n, 5, Color("d8cfc4"), .5, 3.0); vel.y *= -.32; Sfx.at("thud", n)
		else: vel.y = 0.0
		vel.x = move_toward(vel.x, 0, absf(vel.x) * 5.0 * dt + 3.0 * dt); vel.z = move_toward(vel.z, 0, absf(vel.z) * 5.0 * dt + 3.0 * dt)
		if Vector2(vel.x, vel.z).length() < .5 and vel.y == 0.0: vel = Vector3.ZERO
	global_position = n
	if vel.length() > 8.0: _bowl()
	if not down and hp <= 0.0: _fall(vel)


## Somebody flying through the air takes everybody in the way along.
func _bowl() -> void:
	for o: Foe in all.duplicate():
		if o == self or o.down or o in _bowled or o.state in [FLUNG, HELD] or o.center().distance_to(center()) > reach + o.reach + .75: continue
		_bowled.append(o); o._bowled.append(self); var push := Vector3(vel.x, 0, vel.z) * .75 + Vector3(0, 5.5, 0)
		if o.hit(16.0 + vel.length() * .6, push, true, "bowl"): Game.fx.hit(o.center(), 1.3, Fx.HOT); Sfx.at("hit_heavy", o.center()); Game.hitstop(.04); vel *= .82; if not down: hp -= 8.0
		if _bowled.size() >= 2: Game.fx.say_burst(["DOUBLE!", "STRIKE!", "PERFECT GAME!"][mini(_bowled.size() - 2, 2)], o.center() + Vector3(0, 1.5, 0), 1.2); Game.bump("strikes")
		elif Game.bump("bowled") == 1: Game.say("Crooks thrown into crooks knock them down too.", "good")


# ------------------------------------------------------------------ looks
func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if _bar and cam: _bar.global_position = center() + Vector3(0, 1.25 if not metal else reach + .6, 0); _bar.global_basis = cam.global_basis; _bar.get_child(1).scale.x = maxf(hp / full, .001); _bar.get_child(1).position.x = -.5 * (1.0 - hp / full)
	if metal:
		if state == ICE or anim == null: return
		var want := "Run" if state == CHASE and _gait > 2.0 and anim.has_animation("Run") else "Idle"
		if state in [IDLE, CHASE] and anim.current_animation != want: anim.play(want, .15)
		return
	if state == ICE: return
	var rate := 14.0
	match state:
		DOWN:
			if vel.length() > 2.0: Poses.tumble(rig, _t)
			else: Poses.lying(rig, _t); rig.expression("closed")
		FLUNG: Poses.tumble(rig, _t); rig.expression("scared"); rate = 22.0
		HELD: rig.rest_pose(); rig.torso(10); for i in 2: rig.arm(i, 100 + sin(_t * 13 + i) * 24, 26); rig.elbow(i, 50); rig.leg(i, 24 + sin(_t * 11 + i * 3) * 30, 50 + sin(_t * 11 + i * 3) * 26, -20); rig.expression("scared")
		STUN:
			rig.expression("closed")
			if _t < dazed and t > .2: Poses.dazed(rig, _t); rate = 12.0
			else: Poses.hurt(rig, clampf(t / .42, 0, 1), 1.0); rate = 30.0
		IDLE:
			if post == "rob" or kind in ["gun", "jet"]: Poses.aim(rig, _t, .9)
			else: Poses.idle(rig, _t); rig.arm(0, 20, 12); rig.elbow(0, 96, 20); rig.arm(1, 20, 12); rig.elbow(1, 96, 24)
		WIND:
			if kind in ["gun", "jet"]: Poses.aim(rig, _t)
			else: Poses.strike(rig, "heavy", .27 * clampf(t / .3, 0, 1))
		HIT:
			rate = 40.0
			if kind in ["gun", "jet"]: Poses.aim(rig, _t); rig.elbow(0, 6 + 26 * maxf(0, 1 - t * 9))
			else: Poses.strike(rig, "heavy" if kind == "big" else "cross", clampf(.3 + t * 1.5, 0, 1))
		FLEE: _gait_run(dt, 7.0)
		CHASE:
			if kind == "jet": Poses.hover(rig, _t, Vector2(0, clampf(_gait / 14.0, 0, .7))); rig.arm(0, 84, 8); rig.elbow(0, 8)
			elif _gait > 2.6: _gait_run(dt, _gait)
			else: Poses.guard(rig, _t)
	rig.commit(dt, rate)
	var pk := get_node_or_null("Pack")
	if pk: pk.global_transform = rig.bone_global(Rig.SPINE2); pk.global_position += get_global_transform_interpolated().origin - global_position; for n in ["Jet0", "Jet1"]: (pk.get_node(n) as Node3D).visible = state in [IDLE, CHASE, WIND, HIT] and fmod(_t * 15.0, 1.0) < .8
	var g := get_node_or_null("Gun")
	if g: g.global_transform = rig.bone_global(Rig.HAND_R) * Transform3D(Basis(Vector3.UP, 0), Vector3(.06, -.02, -.10)); g.global_position += get_global_transform_interpolated().origin - global_position; if state in [WIND, HIT, IDLE] and Game.hero: g.global_basis = Basis.looking_at(-_fwd() * -1.0, Vector3.UP).scaled(Vector3.ONE * 1.3)


var _ph := 0.0
func _gait_run(dt: float, sp: float) -> void:
	_ph += dt * sp * 1.75; Poses.run(rig, _ph, .9)


func _show_bar() -> void:
	if _bar or down: return
	_bar = Node3D.new(); _bar.top_level = true; _bar.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; add_child(_bar)
	for i in 2:
		var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1.08, .17) if i == 0 else Vector2(1.0, .10); m.mesh = q; m.position.z = i * .01; m.material_override = Fx.paint(Color("26202f") if i == 0 else Color("f25a3a")); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _bar.add_child(m)
	if kind == "boss": _bar.scale = Vector3.ONE * 3.0


## The tell: a line from the muzzle that thickens until the shot.
func _aim_line(to: Vector3, k: float) -> void:
	if _line == null:
		_line = MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(1, 1, 1); _line.mesh = b; _line.material_override = Fx.paint(Color("ff4a3a")); _line.top_level = true; _line.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; _line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_line)
	var from := center() + Vector3(0, .25, 0); var l := from.distance_to(to)
	if l < .5: return
	_line.global_transform = Transform3D(Basis.looking_at((to - from) / l).scaled_local(Vector3(.012 + .04 * k, .012 + .04 * k, l)), (from + to) * .5)


func _hide_line() -> void:
	if _line: _line.queue_free(); _line = null
