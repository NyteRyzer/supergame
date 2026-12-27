class_name Airliner
extends Incident
## Flight 88 has lost both engines. Get under the nose, take the weight, and walk it down to the bay.

var plane: Node3D
var vel := Vector3.ZERO
var grip := false
var level := 0.0              # 0..1, how much of the dive you have pulled out
var tip := 0.0                # -1..1, wing over
var _push := 0.0
var _goal := Vector3.ZERO
var _t := 0.0


func begin() -> void:
	total = 84; note = "Fly to the nose and press %s to take the weight" % Game.key("grab")
	var s := 1.0 if hero().global_position.z >= 0.0 else -1.0
	var from := Vector3(-1150, 430, s * 330.0); _goal = Vector3(250, Plan.SEA, s * 1010.0)
	plane = Node3D.new(); plane.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON; add_child(plane); plane.global_position = from; plane.reset_physics_interpolation(); pos = from
	var m := Mesher.new(); var w := Mesher.col("f7f1e0"); var red := Mesher.col("d9483b"); var glass := Mesher.col("8fd3e0", Mesher.GLASS)
	var hull := Mesher.new(); hull.lathe(Vector3.ZERO, Mesher.ngon(12, 2.6), [[-19.0, .10, 0.0], [-17.6, .52, 0.0], [-14.5, .92, 0.0], [-11.0, 1.0, 0.0], [9.0, 1.0, 0.0], [16.0, .62, 0.0], [21.0, .20, 0.0]], w)
	m.add(hull.mesh(), Transform3D(Basis(Vector3.RIGHT, PI * .5), Vector3.ZERO))
	for q: float in [-1.0, 1.0]:
		m.box(Vector3(q * 2.58, .5, -2), Vector3(.08, .55, 22), glass); m.box(Vector3(q * 2.6, -.25, -1), Vector3(.08, .5, 24), red)
		var a := Vector3(q * 2.2, -1.0, -5.5); var b := Vector3(q * 2.2, -1.0, 2.0); var c := Vector3(q * 18.5, .5, 5.0); var d := Vector3(q * 18.5, .5, 2.6)
		for up: float in [0.0, -.5]:
			var o := Vector3(0, up, 0)
			if (q > 0) == (up == 0.0): m.quad(a + o, b + o, c + o, d + o, Vector3.UP if up == 0.0 else Vector3.DOWN, w)
			else: m.quad(b + o, a + o, d + o, c + o, Vector3.UP if up == 0.0 else Vector3.DOWN, w)
		m.quad(a - Vector3(0, .5, 0), a, d, d - Vector3(0, .5, 0), Vector3(0, 0, -1), red); m.prism(Vector3(q * 7.5, -2.9, -3.4), Mesher.ngon(8, 1.0), .1, w)
		var e := Mesher.new(); e.lathe(Vector3.ZERO, Mesher.ngon(9, 1.05), [[-2.2, .9, 0.0], [-1.4, 1.0, 0.0], [1.6, .8, 0.0]], red); m.add(e.mesh(), Transform3D(Basis(Vector3.RIGHT, PI * .5), Vector3(q * 7.5, -1.9, -2.4)))
		m.box(Vector3(q * 3.6, .8, 18.0), Vector3(6.0, .22, 2.2), w)
	m.box(Vector3(0, 1.6, 17.6), Vector3(.35, 6.0, 3.6), red); m.box(Vector3(0, 1.3, -14.9), Vector3(2.9, .7, 1.4), glass)
	plane.add_child(m.node())
	vel = Vector3(46, -5, 0); _aim()


func _aim() -> void:
	var d := vel.normalized(); plane.global_basis = Basis.looking_at(d) * Basis(Vector3.BACK, tip * .5)


func nose() -> Vector3: return plane.global_position + plane.global_basis * Vector3(0, -2.7, -12.5)
func marks() -> Array: return [nose()]
func view() -> float: return 9.0
func holding() -> bool: return grip and not over
func status() -> String: return "84 aboard" if not grip else "Steady: %d%%" % int(level * 100.0)


func step(dt: float) -> void:
	_t += dt; var h := hero(); pos = plane.global_position
	if randf() < dt * 16.0 and h.center_dist(pos) < 700.0:
		for q: float in [-7.5, 7.5]: Game.fx.puff(plane.global_position + plane.global_basis * Vector3(q, -1.9, 1.0), 1, Color("4a4458"), 2.6, 2.0, 2.0)
	if not grip:
		# comes down toward the city, slowly enough to be reached
		var flat := Vector3(250, 0, pos.z * .4) - Vector3(pos.x, 0, pos.z)
		var want := flat.normalized() * 24.0 + Vector3(0, -minf(3.0 + _t * .02, 3.6), 0)
		vel = vel.lerp(want, dt * .5); tip = lerpf(tip, sin(_t * .7) * .5, dt * 2.0)
	else:
		h.bracing = 1.0; h.held = null
		var mv := Input.get_vector("left", "right", "fwd", "back") if h.local and not h.busy() else Vector2.ZERO
		_push = lerpf(_push, clampf(-mv.y + Input.get_action_strength("jump"), -1, 1), dt * 4.0)
		tip += (sin(_t * 1.1) * .55 + sin(_t * 2.3) * .3) * dt + tip * .35 * dt - mv.x * 1.5 * dt
		tip = clampf(tip, -1, 1)
		var steady := absf(tip) < .55
		level = clampf(level + (maxf(_push, 0.0) * (.115 if steady else .03) - .012) * dt, 0, 1)
		if absf(tip) >= .98: h.charge = maxf(h.charge - 14 * dt, 0)
		var to := _goal - pos; var dist := Vector2(to.x, to.z).length()
		var want := Vector3(to.x, 0, to.z).normalized() * lerpf(30.0, 44.0, level)
		want.y = lerpf(-9.0, 1.5 if dist > 420.0 else (Plan.SEA + 3.0 - pos.y) / maxf(dist / 38.0, .8), level)
		if level > .55 and dist < 420.0: note = "Ease her down onto the bay"
		vel = vel.lerp(want, dt * 1.2)
		if randf() < dt * 12: h.shake(.18)
	plane.global_position += vel * dt; _aim()
	if grip:
		h.mode = Hero.FLY; h.velocity = Vector3.ZERO; h.global_position = nose() - Vector3(0, 2.15, 0) ; h.yaw = atan2(-vel.x, -vel.z); h.rotation.y = h.yaw; h.tilt.rotation.x = -.35
	var g := Plan.ground(pos.x, pos.z); var low := pos.y - 3.0
	if Plan.is_water(pos.x, pos.z) and low < Plan.SEA + .6:
		if grip and level > .4: _splash()
		else: _crash()
	elif low < g + (4.0 if not Plan.in_city(pos) else 34.0) and not Plan.is_water(pos.x, pos.z) and not (grip and level > .8):
		_crash()


func _splash() -> void:
	saved = total; for i in 10: Game.fx.spray(pos + plane.global_basis * Vector3(randf_range(-8, 8), 0, randf_range(-14, 14)), 3.0)
	Sfx.at("splash", pos); hero().bracing = 0.0; grip = false; hero().velocity = Vector3(0, 12, 0); Game.fx.say_burst("SPLASHDOWN!", pos + Vector3(0, 8, 0), 2.0); plane.global_position.y = Plan.SEA + 1.6; plane.rotation = Vector3(0, plane.rotation.y, 0); close(true)


func _crash() -> void:
	hero().bracing = 0.0; grip = false; Game.fx.blast(pos, 9.0); Sfx.at("boom", pos); hero().shake(1.0)
	Game.say("Everyone got out on the slides, but the plane did not make it.", "bad"); plane.visible = false; close(false)


func late() -> void:
	if grip: time = 1.0
	else: _crash()


func grab_point(p: Vector3) -> Dictionary:
	return {"do": "brace", "label": "Take the weight"} if not grip and hero().mode == Hero.FLY and p.distance_to(nose()) < 13.0 else {}


func grabbed(_t2: Dictionary) -> void:
	grip = true; level = .15; tip = 0.0; hero().power("strength"); Game.fx.word("grab", hero().chest(), 2.0); Sfx.play("lift"); hero().shake(.9); hero().eye.impact()
	note = "Hold %s to push up. Balance the wings with left and right" % ("forward" if Game.pad else "W")
	time = maxf(time, 75.0)


func wrap() -> void:
	super(); hero().bracing = 0.0
	Game.expire(plane, 18.0)
