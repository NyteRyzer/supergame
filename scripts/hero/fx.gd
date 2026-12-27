class_name Fx
extends Node3D
## Comic effects: lettered bursts, impact stars, flying lines, shock rings, afterimages, trails, rubble, spikes and scorch marks.

const WORDS := {"light": ["POW!", "BAP!", "WHAP!", "THOK!", "BIFF!"], "heavy": ["KA-WHAM!", "KRAK!", "BOOM!", "WHUMP!"], "metal": ["KLANG!", "SKRONK!", "CRUNCH!", "KRANG!"], "land": ["THOOM!", "KRUMP!"], "zap": ["FZZT!", "SZZZT!"], "sonic": ["KRA-KOOM!"], "ice": ["KRICKLE!", "SNAP!"], "bullet": ["PTING!", "SPANG!"], "grab": ["HRNGH!", "SKREEK!"]}
const INKS := [["ffd23f", "d9342b"], ["ff8a3c", "2b2440"], ["fff3dc", "d9342b"], ["5fd0d8", "2b2440"], ["ffd23f", "2b2440"]]

static var _star: Array = []
static var _ball: Mesh
var _mats := {}


enum { STAR, DOTS, LINES, MARK, BEAM, GLINT, BUBBLE, RING, FLARE }
const HOT := ["d9342b", "ff9a2a", "fff8d8"]
const COLD := ["3f9fd0", "a6e4f4", "ffffff"]
const STEEL := ["ff8a1f", "ffd23f", "ffffff"]

static var _quad: QuadMesh
static var _shaders := {}
static var _cones := {}
var _marks: Array = []
var _ghosts: Array = []


## Fewer specks on phones and slow machines. The big shapes stay.
static func much(n: int) -> int: return maxi(2, int(n * [.45, .7, 1.0][clampi(int(Game.opts.quality), 0, 2)]))


## The see-through ice round somebody frozen solid.
static func ice() -> ShaderMaterial:
	if not _shaders.has("ice"): _shaders["ice"] = load("res://shaders/ice.gdshader")
	var m := ShaderMaterial.new(); m.shader = _shaders.ice; m.render_priority = 121; return m


static func ink_of(cols: Array, over := false) -> ShaderMaterial:
	var path := "res://shaders/pop_over.gdshader" if over else "res://shaders/pop.gdshader"
	if not _shaders.has(path): _shaders[path] = load(path)
	var m := ShaderMaterial.new(); m.shader = _shaders[path]
	if over: m.render_priority = 121      # after the ink pass, which would paint over it
	for i in 3: m.set_shader_parameter("c%d" % (i + 1), Color(cols[mini(i, cols.size() - 1)]))
	m.set_shader_parameter("seed", randf()); return m


## One drawn shape. Lives for t seconds and tidies up after itself.
func shape(kind: int, p: Vector3, size: float, cols: Array, t := .3, basis_ := Basis(), over := false, mesh: Mesh = null) -> MeshInstance3D:
	if _quad == null: _quad = QuadMesh.new(); _quad.size = Vector2(2, 2)
	var n := MeshInstance3D.new(); var m := ink_of(cols, over); m.set_shader_parameter("kind", kind); n.mesh = mesh if mesh else _quad; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)
	n.global_transform = Transform3D(basis_.scaled_local(Vector3.ONE * size), p)
	if t > 0.0: var tw := n.create_tween(); tw.tween_method(func(v: float) -> void: m.set_shader_parameter("k", v), 0.0, 1.0, t); tw.tween_callback(n.queue_free)
	return n


## The same, turned to the camera and pulled a little toward it so nothing stands in front.
func facing(kind: int, p: Vector3, size: float, cols: Array, t := .3, over := false, pull := .5) -> MeshInstance3D:
	var cam := get_viewport().get_camera_3d(); if cam == null or cam.global_position.distance_to(p) > 260.0: return null
	return shape(kind, p + (cam.global_position - p).normalized() * minf(pull, cam.global_position.distance_to(p) * .3), size, cols, t, cam.global_basis.rotated(cam.global_basis.z.normalized(), randf() * TAU), over)


## Everything a hit is made of: a star, dots behind it, lines flying off, and sparks if it was metal.
func hit(p: Vector3, size: float, cols: Array, metal := false) -> void:
	if Game.style and Game.style.n > 2: size *= minf(1.0 + (Game.style.n - 2) * .04, 1.5)      # a good run of hits draws bigger
	facing(STAR, p, size, cols, .13 + size * .05); facing(LINES, p, size * 1.7, [cols[2], cols[1]], .16 + size * .05, true, .8)
	if size > 1.0: facing(DOTS, p, size * 1.05, [cols[1]], .26, true, 0.0); facing(RING, p, size * 1.75, ["fffaf0", cols[1]], .30, true, .6)
	if metal: sparks(p, much(int(10 * size)), 9.0 + size * 4.0)


## Bright slivers that fly along the way they are thrown.
func sparks(p: Vector3, n := 12, speed := 12.0, c := Color("ffd23f"), d := Vector3.UP, spread := 80.0) -> void:
	var b := BoxMesh.new(); b.size = Vector3(.05, .55, .05); _spray(p, n, b, c, .45, d, spread, speed, 18.0, .5, 1.3, true)


func _spray(p: Vector3, n: int, mesh: Mesh, c: Color, life: float, d: Vector3, spread: float, speed: float, fall: float, s0: float, s1: float, along := false) -> CPUParticles3D:
	var q := CPUParticles3D.new(); q.one_shot = true; q.explosiveness = 1.0; q.amount = maxi(n, 1); q.lifetime = life; q.mesh = mesh; q.material_override = _mat(c); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.direction = d; q.spread = spread; q.initial_velocity_min = speed * .45; q.initial_velocity_max = speed; q.gravity = Vector3(0, -fall, 0); q.particle_flag_align_y = along; q.scale_amount_min = s0; q.scale_amount_max = s1
	var cv := Curve.new(); cv.add_point(Vector2(0, 1)); cv.add_point(Vector2(.5, .9)); cv.add_point(Vector2(1, 0)); q.scale_amount_curve = cv
	add_child(q); q.global_position = p; q.emitting = true; q.finished.connect(q.queue_free); return q


## A wall of dust rolling outward along the ground.
func dust(p: Vector3, r: float, c := Color("e6dccb"), n := 26) -> void:
	puff(p + Vector3(0, .3, 0), 1, c, .1)      # makes the ball
	var q := _spray(p + Vector3(0, r * .05, 0), much(n), _ball, c, .7, Vector3.RIGHT, 180.0, r * 2.6, -1.5, r * .10, r * .24); q.flatness = 1.0; q.initial_velocity_min = r * 1.9; q.damping_min = r * 2.4; q.damping_max = r * 3.4
	var cv := Curve.new(); cv.add_point(Vector2(0, .3)); cv.add_point(Vector2(.3, 1)); cv.add_point(Vector2(1, 0)); q.scale_amount_curve = cv


## Slabs of road tipped up round a hole.
func slabs(p: Vector3, r: float, stay := 6.0) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 9; var a := randf() * TAU; var inks := [Color("7d6f90"), Color("8d80a0"), Color("6e6182")]
	for ring_ in 2:
		for i in n:
			a += TAU / n * randf_range(.7, 1.3); var o := Vector3(cos(a), 0, sin(a)); var t := o.cross(Vector3.UP); var d := r * (randf_range(.62, .8) if ring_ == 0 else randf_range(1.0, 1.25)); var tilt := randf_range(.45, .95) * (1.0 if ring_ == 0 else .45)
			var up := (o * cos(tilt) + Vector3(0, sin(tilt), 0)); var nn := t.cross(up).normalized() * -1.0; if nn.y < 0: nn = -nn
			var l := r * randf_range(.26, .42) * (1.0 if ring_ == 0 else .8); var w := r * randf_range(.13, .22); var foot := o * d - Vector3(0, .1, 0); var thick := nn * r * .055
			var top := [foot - t * w * randf_range(.7, 1.1), foot + t * w * randf_range(.7, 1.1), foot + up * l * randf_range(.8, 1.1) + t * w * randf_range(.5, 1.1), foot + up * l * randf_range(.8, 1.1) - t * w * randf_range(.5, 1.1)]
			for v: int in [0, 1, 2, 0, 2, 3]: st.set_color(inks[i % 3]); st.add_vertex(top[v] + thick)
			for v: int in [0, 1, 2, 0, 2, 3]: st.set_color(Color("3a3150")); st.add_vertex(top[v] - thick)
			for e in 4:
				for q: Array in [[e, 1], [(e + 1) % 4, 1], [(e + 1) % 4, -1], [e, 1], [(e + 1) % 4, -1], [e, -1]]: st.set_color(Color("b9adc6") if e == 2 else Color("4a4062")); st.add_vertex(top[q[0]] + thick * q[1])
	_push_up(st.commit(), p, stay)


## Spikes of ice.
func spikes(p: Vector3, r: float, n := 11, top := Color("ffffff"), side := Color("6fb7dd"), stay := 5.0) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var a := i * TAU / n + randf_range(-.16, .16); var o := Vector3(cos(a), 0, sin(a)); var t := o.cross(Vector3.UP); var d := r * randf_range(.62, 1.0); var w := r * randf_range(.10, .17); var h := r * randf_range(.22, .48)
		var b := [o * (d - w * .7) - t * w, o * (d - w * .7) + t * w, o * (d + w) + t * w * .8, o * (d + w) - t * w * .8]; var tip := o * (d + h * .75) + Vector3(0, h, 0) + t * randf_range(-w, w) * .5
		for j in 4:
			st.set_color(top if j == 0 else side if j == 2 else top.lerp(side, .55))
			for v: Vector3 in [b[j], tip, b[(j + 1) % 4]]: st.add_vertex(v)
	_push_up(st.commit(), p, stay)


## Out of the ground, a while in the open, and back.
func _push_up(mesh: Mesh, p: Vector3, stay: float) -> void:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.material_override = _tinted(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.global_position = p; m.scale = Vector3(.6, .02, .6)
	var tw := m.create_tween(); tw.tween_property(m, "scale", Vector3.ONE, .13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_interval(stay); tw.tween_property(m, "scale", Vector3(1, .01, 1), .5); tw.tween_callback(m.queue_free)


func _tinted() -> StandardMaterial3D:
	if not _mats.has("tint"): var m := paint(Color.WHITE); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; _mats["tint"] = m
	return _mats.tint


## A burn or a patch of frost, flat on whatever it hit. Only so many are kept.
func mark(p: Vector3, n: Vector3, r: float, cols: Array, stay := 9.0) -> void:
	for m: Variant in _marks: if is_instance_valid(m) and m.global_position.distance_to(p) < r * .55: return
	_marks = _marks.filter(func(m: Variant) -> bool: return is_instance_valid(m))
	if _marks.size() > 28: _marks.pop_front().queue_free()
	var b := Basis(Quaternion(Vector3.BACK, n)) if n.dot(Vector3.BACK) > -.99 else Basis(Vector3.UP, PI)
	_marks.append(shape(MARK, p + n * randf_range(.03, .05), r, cols, stay, b.rotated(n, randf() * TAU)))


## A cone of wind or cold blown along d.
func flare(p: Vector3, d: Vector3, length: float, w0: float, w1: float, cols: Array, t := .5) -> void:
	cone_to(shape(FLARE, p, 1.0, cols, t, Basis(), true, cone(w0 / w1)), p, d, length, w1)


static func cone_to(n: Node3D, p: Vector3, d: Vector3, length: float, w1: float) -> void:
	n.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < .98 else Vector3.RIGHT).scaled_local(Vector3(w1, w1, length)), p)


## One long and one wide at the far end; k is how wide it starts.
static func cone(k: float) -> Mesh:
	if not _cones.has(k):
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 28:
			for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var a: float = (i + q[0]) * TAU / 28; var r := lerpf(k, 1.0, q[1]); st.set_uv(Vector2((i + q[0]) / 28.0, q[1])); st.set_normal(Vector3(cos(a), sin(a), 0)); st.add_vertex(Vector3(cos(a) * r, sin(a) * r, -q[1]))
		_cones[k] = st.commit()
	return _cones[k]


## A bubble of squeezed air that swells and pops.
func bubble(p: Vector3, r: float, c: String, t := .45) -> void:
	if not _mats.has("ball"): var s := SphereMesh.new(); s.radius = 1.0; s.height = 2.0; s.radial_segments = 28; s.rings = 14; _mats["ball"] = s
	var n := shape(BUBBLE, p, r * .15, [c], t, Basis(), true, _mats.ball); var tw := n.create_tween(); tw.tween_property(n, "scale", Vector3.ONE * r, t).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)


func glints(p: Vector3, n: int, spread: float, cols: Array, size := .35) -> void:
	for i in much(n):
		await get_tree().create_timer(randf_range(.0, .07)).timeout
		facing(GLINT, p + Vector3(randf_range(-1, 1), randf_range(-.8, 1.1), randf_range(-1, 1)) * spread, size * randf_range(.6, 1.5), cols, randf_range(.25, .5), false, .2)


## Breaking the sound barrier. The star goes with whoever did it; the rings stay behind.
func sonic(who: Node3D, p: Vector3, d: Vector3, cols: Array) -> void:
	bubble(p, 13.0, "fffaf0", .55); ring(p, 9.0, Color("fffaf0"), d, .5, .14); for n: MeshInstance3D in [facing(STAR, p + d * 2.2, 3.4, [cols[0], cols[1], "fffaf0"], .34, false, 0.0), facing(LINES, p + d * 2.4, 6.5, ["fffaf0", cols[1]], .5, true, 0.0), facing(DOTS, p + d * 3.0, 5.0, [cols[1]], .5, true, 0.0)]: if n: n.reparent(who)
	var g := Plan.ground(p.x, p.z); if p.y - g < 22.0: dust(Vector3(p.x, g, p.z), 7.0)
	for i in 2:
		await get_tree().create_timer(.09).timeout
		ring(p - d * (3.0 + i * 3.5), 6.5 - i * 2.0, Color(cols[i]), d, .42, .12)


## Something very heavy meeting the ground. Used by Cornerstone, hard landings and the biggest crooks.
func quake(p: Vector3, r: float, cols: Array, rocks := true) -> void:
	ring(p + Vector3(0, .2, 0), r, Color("fffaf0"), Vector3.UP, .5, .10); ring(p + Vector3(0, .35, 0), r * .66, Color(cols[1]), Vector3.UP, .4, .06); dust(p, r * .8)
	var flat := Basis(Vector3.RIGHT, -PI * .5); shape(LINES, p + Vector3(0, .16, 0), r * 1.35, ["fffaf0", cols[1]], .42, flat, true); shape(STAR, p + Vector3(0, .12, 0), r * .8, cols, .34, flat)
	if rocks and p.y < 1.5 and not Plan.is_water(p.x, p.z): crack(p, r * .62); slabs(p, r * .46); chunks(p, much(16), Color("8d8794"), .32, 8.0 + r * .5); sparks(p, much(10), 8.0 + r * .5, Color("fff3c0"))


## What you were a moment ago, in flat ink. d is how it slides as it fades.
func ghost(rig: Rig, c: Color, t := .32) -> void:
	if rig == null or rig.mi == null or Game.opts.quality == 0: return
	_ghosts = _ghosts.filter(func(g: Variant) -> bool: return is_instance_valid(g))
	if _ghosts.size() > 6: return
	var sk := Parts.skeleton(rig.body); add_child(sk); sk.global_transform = rig.skel.global_transform
	for i in sk.get_bone_count(): sk.set_bone_pose(i, rig.skel.get_bone_pose(i))
	if not _shaders.has("ghost"): _shaders["ghost"] = load("res://shaders/ghost.gdshader")
	var m := ShaderMaterial.new(); m.shader = _shaders.ghost; m.render_priority = 121; m.set_shader_parameter("tint", c); var n := MeshInstance3D.new(); n.mesh = rig.mi.mesh; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; sk.add_child(n); n.skeleton = NodePath(".."); n.skin = rig.mi.skin
	_ghosts.append(sk); var tw := sk.create_tween(); tw.tween_method(func(v: float) -> void: m.set_shader_parameter("k", v), .15, 1.0, t); tw.tween_callback(sk.queue_free)


## Draws one of everything too small to see, so nothing has to be prepared in the middle of a fight.
var _kept: Node3D

func warm() -> void:
	if _kept: return
	var cam := get_viewport().get_camera_3d(); if cam == null: return
	var p := cam.global_position - cam.global_basis.z * 2.0
	for over: bool in [false, true]: shape(STAR, p, .002, HOT, .2, cam.global_basis, over)
	for m: Material in [ice(), _tinted(), _mat(Color("fffaf0"))]:
		var n := shape(STAR, p, .002, HOT, .2, cam.global_basis); n.material_override = m
	for nm: String in ["machine", "cape", "character", "sign", "water", "world"]:
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % nm); shape(STAR, p, .002, HOT, .3, cam.global_basis).material_override = m
	var drop := MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = _quad; mm.instance_count = 1; mm.set_instance_transform(0, Transform3D(Basis().scaled(Vector3.ONE * .002), p))
	var rm := ShaderMaterial.new(); rm.shader = load("res://shaders/rain.gdshader"); drop.multimesh = mm; drop.material_override = rm; add_child(drop); Sfx.ready_all()
	if Game.hero and Game.hero.rig and Game.opts.quality > 0: ghost(Game.hero.rig, Color(1, 1, 1, 0), .1)
	var list: Array = []; var keep := Node3D.new(); add_child(keep); keep.global_position = p; keep.scale = Vector3.ONE * .001
	for k: String in Foe.KINDS:
		if Foe.KINDS[k].has("scene") or Foe.KINDS[k].has("inert"): var f := Foe.dummy(k); keep.add_child(f); f.dress_up(); f.top_level = false; f.transform = Transform3D(); await get_tree().process_frame
		else: for i in Foe.LOOKS: list.append(Foe.outfit(k, i))
	for i in 40: var l := Person.random_look(i); list.append([l.get("body", "cm"), Parts.civilian(l)])
	for id: String in Folk.ALL: var l: Dictionary = Folk.ALL[id].look; list.append([l.get("body", "cm"), Parts.civilian(l)])
	Parts.ahead(list)
	for i in 3: await get_tree().process_frame
	drop.queue_free(); keep.visible = false; _kept = keep      # held on to, so the models stay in memory


## A drawn ray from a to b: ragged edge, bright middle, wider where it lands.
class Beam extends MeshInstance3D:
	var _im := ImmediateMesh.new()

	func _init(cols: Array) -> void:
		mesh = _im; top_level = true; visible = false; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := Fx.ink_of(cols); m.set_shader_parameter("kind", BEAM); material_override = m

	func aim(a: Vector3, b: Vector3, w0: float, w1: float) -> void:
		var cam := get_viewport().get_camera_3d(); if cam == null: return
		global_transform = Transform3D(); var l := a.distance_to(b); var eye := cam.global_position; material_override.set_shader_parameter("len", l)
		_im.clear_surfaces(); _im.surface_begin(Mesh.PRIMITIVE_TRIANGLES); var last := []
		for i in 9:
			var k := pow(i / 8.0, 2.0); var p := a.lerp(b, k); var side := (b - a).cross(eye - p).normalized() * lerpf(w0, w1, sqrt(k)); var now := [p - side, p + side, k]
			if i > 0:
				for q: Array in [[last, 0], [last, 1], [now, 1], [last, 0], [now, 1], [now, 0]]: _im.surface_set_uv(Vector2(q[1], q[0][2])); _im.surface_add_vertex(q[0][q[1]])
			last = now
		_im.surface_end()


## Stars going round the head of somebody who has had enough.
class Dizzy extends Node3D:
	var who: Rig
	var life := 2.6
	var t := 0.0
	var _s: Array = []

	func _process(dt: float) -> void:
		var cam := get_viewport().get_camera_3d(); if cam == null: return
		if _s.is_empty():
			for i in 3: _s.append(Game.fx.shape(GLINT, global_position, .2, ["ffd23f", "ffd23f", "fff8d8"], 0.0)); _s[i].reparent(self); _s[i].material_override.set_shader_parameter("k", .5)
		t += dt; if t > life: queue_free(); return
		var at := who.bone_global(Rig.HEAD).origin + Vector3(0, .34, 0)
		for i in 3: var a := t * 5.0 + i * TAU / 3; _s[i].global_transform = Transform3D(cam.global_basis.scaled(Vector3.ONE * .19 * minf((life - t) * 3.0, 1.0)), at + Vector3(cos(a) * .42, .08 * sin(a * 2.0), sin(a) * .42))


## A ribbon drawn behind a fist, a boot or a flying hero.
class Trail extends MeshInstance3D:
	var life := .16
	var wide := .15
	var ink := Color("f2703a")
	var on := false
	var long := 30.0            # and no longer than this
	var _pts: Array = []        # [where, age]
	var _im := ImmediateMesh.new()

	func _init() -> void: physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; mesh = _im; top_level = true; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; material_override = Game.fx._tinted()

	func feed(p: Vector3, dt: float) -> void:
		for q: Array in _pts: q[1] += dt
		while not _pts.is_empty() and (_pts[-1][1] > life or _pts[-1][0].distance_to(p) > long): _pts.pop_back()
		if on: if _pts.is_empty() or _pts[0][0].distance_squared_to(p) > .0009: _pts.push_front([p, 0.0])
		_im.clear_surfaces(); if _pts.size() < 3: visible = false; return
		var cam := get_viewport().get_camera_3d(); if cam == null: return
		visible = true; global_transform = Transform3D(); var eye := cam.global_position
		for layer in 2:
			_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); _im.surface_set_color(ink if layer == 0 else Color("fffaf0"))
			for i in _pts.size():
				var a: Vector3 = _pts[i][0]; var d: Vector3 = _pts[maxi(i - 1, 0)][0] - _pts[mini(i + 1, _pts.size() - 1)][0]; var to := eye - a; var far := to.length()
				var side := d.cross(to).normalized() * wide * (1.0 - float(i) / (_pts.size() - 1)) * minf(_pts.size() / 7.0, 1.0) * smoothstep(.8, 3.6, far) * (1.0 if layer == 0 else .42)
				a += to / maxf(far, .01) * .02 * layer; _im.surface_add_vertex(a + side); _im.surface_add_vertex(a - side)
			_im.surface_end()


static func paint(c: Color, solid := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if not solid: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _mat(c: Color) -> StandardMaterial3D:
	if not _mats.has(c): _mats[c] = paint(c)
	return _mats[c]


static func _burst_mesh(i: int) -> Mesh:
	if _star.is_empty():
		for k in 5:
			var n := 11 + k; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var pts := []
			for j in n * 2:
				var a := j * PI / n; var r := (1.0 + .22 * sin(j * 2.7 + k)) if j % 2 == 0 else .66
				pts.append(Vector3(cos(a) * r * 1.25, sin(a) * r * .78, 0))
			for j in n * 2:
				for p: Vector3 in [Vector3.ZERO, pts[(j + 1) % (n * 2)], pts[j]]: st.add_vertex(p)
			_star.append(st.commit())
	return _star[i % 5]


## A lettered burst that pops, hangs for a moment, and shrinks away.
func word(kind: String, p: Vector3, size := 1.0, plain := false) -> void:
	if not plain:
		match kind:
			"metal": hit(p, .9 * size, STEEL, true)
			"heavy": hit(p, 1.3 * size, HOT)
			"light": hit(p, .7 * size, HOT)
			"bullet": hit(p, .45 * size, STEEL, true)
			"land": hit(p, 1.2 * size, ["8d7fa8", "e6dccb", "fffaf0"])
			"ice": hit(p, 1.3 * size, COLD); sparks(p, much(14), 11.0, Color("dff6fb"))
			"zap": hit(p, .7 * size, HOT); sparks(p, much(8), 8.0, Color("ff8a1f"))
	var list: Array = WORDS.get(kind, [kind])
	say_burst(list[randi() % list.size()], p, size)


func say_burst(t: String, p: Vector3, size := 1.0) -> void:
	var ink: Array = INKS[randi() % INKS.size()]
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var n := Node3D.new(); add_child(n)
	n.global_position = p
	var d := cam.global_position.distance_to(p)
	if d > 130.0: n.queue_free(); return
	var sc := size * clampf(d * .085, .55, 6.0)
	n.global_basis = cam.global_basis
	n.rotate_object_local(Vector3.BACK, randf_range(-.24, .24))
	for q in 3:
		var b := MeshInstance3D.new(); b.mesh = _burst_mesh(randi()); b.material_override = _mat([Color(ink[1]), Color(ink[0]), Color("fffaf0")][q]); b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.scale = Vector3.ONE * [1.16, 1.0, .72][q] * (.55 + t.length() * .075); b.position = Vector3(.07, -.08, -.03) if q == 0 else Vector3(0, 0, (q - 1) * .03); n.add_child(b)
	var l := Label3D.new(); l.text = t; l.font = load("res://assets/fonts/bangers.woff2"); l.font_size = 72; l.outline_size = 16; l.pixel_size = .0082
	l.modulate = Color(ink[1]); l.outline_modulate = Color("fffaf0"); l.position.z = .08; l.alpha_cut = Label3D.ALPHA_CUT_DISCARD; n.add_child(l)
	n.scale = Vector3.ONE * sc * .2
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * sc * 1.32, .07).set_trans(Tween.TRANS_BACK)
	tw.tween_property(n, "scale", Vector3.ONE * sc, .08)
	for i in 3: tw.tween_property(n, "rotation:z", n.rotation.z + [.07, -.05, 0.0][i], .05)      # it rattles
	tw.tween_interval(.30)
	tw.tween_property(n, "scale", Vector3.ONE * sc * .02, .12)
	tw.tween_callback(n.queue_free)


## Expanding flat ring, for landings, waves and sonic booms.
func ring(p: Vector3, r: float, c := Color("fffaf0"), normal := Vector3.UP, t := .45, thick := .2) -> void:
	var m := TorusMesh.new(); m.inner_radius = 1.0 - thick; m.outer_radius = 1.0; m.rings = 28; m.ring_segments = 5
	var n := MeshInstance3D.new(); n.mesh = m; n.material_override = _mat(c); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)
	n.global_position = p
	if absf(normal.dot(Vector3.UP)) < .99: n.global_basis = Basis(Quaternion(Vector3.UP, normal.normalized()))
	n.scale = Vector3(.4, .12, .4)
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "scale", Vector3(r, r * .03, r), t).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(n, "scale", Vector3(r * 1.1, .001, r * 1.1), .1)
	tw.chain().tween_callback(n.queue_free)


## Puffs of drawn smoke or dust.
func puff(p: Vector3, n := 8, c := Color("efe6d6"), size := .6, spread := 3.0, up := 1.0) -> void:
	if _ball == null:
		var s := SphereMesh.new(); s.radius = .5; s.height = 1.0; s.radial_segments = 8; s.rings = 4; _ball = s
	var q := CPUParticles3D.new(); q.one_shot = true; q.explosiveness = .92; q.amount = n; q.lifetime = .8; q.mesh = _ball; q.material_override = _mat(c); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.direction = Vector3.UP; q.spread = 88 if up <= 1.0 else 40; q.initial_velocity_min = spread * .4; q.initial_velocity_max = spread; q.gravity = Vector3(0, up, 0); q.damping_min = spread * .9; q.damping_max = spread * 1.4
	q.scale_amount_min = size * .6; q.scale_amount_max = size * 1.5; q.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; q.emission_sphere_radius = size * .5
	var cv := Curve.new(); cv.add_point(Vector2(0, .35)); cv.add_point(Vector2(.25, 1)); cv.add_point(Vector2(1, 0)); q.scale_amount_curve = cv
	add_child(q); q.global_position = p; q.emitting = true
	q.finished.connect(q.queue_free)


## Tumbling chunks: rubble, glass, ice.
func chunks(p: Vector3, n := 10, c := Color("b9ad9c"), size := .22, speed := 8.0) -> void:
	var b := BoxMesh.new(); b.size = Vector3(1, .7, .8)
	var q := CPUParticles3D.new(); q.one_shot = true; q.explosiveness = 1.0; q.amount = n; q.lifetime = 1.3; q.mesh = b; q.material_override = Mesher.material() if false else _mat(c); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.direction = Vector3.UP; q.spread = 65; q.initial_velocity_min = speed * .4; q.initial_velocity_max = speed; q.gravity = Vector3(0, -20, 0); q.angular_velocity_min = -500; q.angular_velocity_max = 500; q.particle_flag_rotate_y = false
	q.scale_amount_min = size * .5; q.scale_amount_max = size * 1.6
	var cv := Curve.new(); cv.add_point(Vector2(0, 1)); cv.add_point(Vector2(.75, 1)); cv.add_point(Vector2(1, 0)); q.scale_amount_curve = cv
	add_child(q); q.global_position = p; q.emitting = true
	q.finished.connect(q.queue_free)


## Jagged cracks running out from where something landed.
func crack(p: Vector3, r: float) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 10
	for i in n:
		_split(st, Vector3(cos(i * TAU / n), 0, sin(i * TAU / n)) * r * .05, i * TAU / n + randf_range(-.2, .2), r * randf_range(.6, 1.0), r * randf_range(.030, .052), true)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = _mat(Color("2b2440")); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	m.global_position = p + Vector3(0, .06, 0)
	var tw := m.create_tween(); tw.tween_interval(14.0); tw.tween_property(m, "scale", Vector3(.01, 1, .01), .6); tw.tween_callback(m.queue_free)


func _split(st: SurfaceTool, at: Vector3, a: float, l: float, w: float, fork: bool) -> void:
	var steps := 6; var last := [at - Vector3(-sin(a), 0, cos(a)) * w, at + Vector3(-sin(a), 0, cos(a)) * w]
	for i in range(1, steps + 1):
		var k := float(i) / steps; var b := a + (.42 if i % 2 else -.42) * randf_range(.5, 1.2); at += Vector3(cos(b), 0, sin(b)) * l / steps; var s := Vector3(-sin(a), 0, cos(a)) * w * (1.0 - k); var now := [at - s, at + s]
		for v: Vector3 in [last[0], last[1], now[1], last[0], now[1], now[0]]: st.add_vertex(v)
		if fork and i in [2, 3] and randf() < .7: _split(st, at, a + (.7 if i % 2 else -.7), l * .38, w * .55, false)
		last = now


## Splash or spray where something skims the water.
func spray(p: Vector3, size := 1.0) -> void:
	puff(Vector3(p.x, Plan.SEA + .2, p.z), 6, Color("e6fbf6"), .7 * size, 5.0 * size, 3.0)


## Big rolling fireball in three flat colours.
func blast(p: Vector3, r: float) -> void:
	facing(STAR, p, r * 1.9, HOT, .34, false, r * .4); facing(LINES, p, r * 3.0, ["fff8d8", "ff9a2a"], .36, true, r * .4); facing(DOTS, p, r * 2.1, ["ff9a2a"], .45, true, 0.0); facing(RING, p, r * 2.6, ["fff8d8", "ff9a2a"], .42, true, r * .4); bubble(p, r * 2.4, "fff3c0", .35)
	puff(p, much(12), Color("4a4458"), r * .55, r * 2.0, 4.0); puff(p, much(12), Color("f2703a"), r * .45, r * 1.7, 2.0); puff(p, much(10), Color("ffd23f"), r * .35, r * 1.2)
	ring(p + Vector3(0, .3, 0), r * 2.2, Color("fff3c0")); chunks(p, much(14), Color("4a4458"), .3, 12.0); sparks(p, much(16), 9.0 + r * 3.0, Color("ff8a1f"))
	var g := Plan.ground(p.x, p.z); if p.y - g < r * 1.5: mark(Vector3(p.x, g + .04, p.z), Vector3.UP, r * 1.1, ["3a3348", "17121f"], 14.0); dust(Vector3(p.x, g, p.z), r * 1.6, Color("cfc4b8"))
