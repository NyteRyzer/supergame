class_name Fx
extends Node3D
## Comic effects: lettered bursts, shock rings, dust, rubble, beams and ground cracks.

const WORDS := {"light": ["POW!", "BAP!", "WHAP!", "THOK!", "BIFF!"], "heavy": ["KA-WHAM!", "KRAK!", "BOOM!", "WHUMP!"], "metal": ["KLANG!", "SKRONK!", "CRUNCH!", "KRANG!"], "land": ["THOOM!", "KRUMP!"], "zap": ["FZZT!", "SZZZT!"], "sonic": ["KRA-KOOM!"], "ice": ["KRICKLE!", "SNAP!"], "bullet": ["PTING!", "SPANG!"], "grab": ["HRNGH!", "SKREEK!"]}
const INKS := [["ffd23f", "d9342b"], ["ff8a3c", "2b2440"], ["fff3dc", "d9342b"], ["5fd0d8", "2b2440"], ["ffd23f", "2b2440"]]

static var _star: Array = []
static var _ball: Mesh
var _mats := {}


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
func word(kind: String, p: Vector3, size := 1.0) -> void:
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
	for q in 2:
		var b := MeshInstance3D.new(); b.mesh = _burst_mesh(randi()); b.material_override = _mat(Color(ink[0]) if q == 0 else Color("fffaf0")); b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.scale = Vector3.ONE * (1.0 if q == 0 else .72) * (.55 + t.length() * .075); b.position.z = q * .03; n.add_child(b)
	var l := Label3D.new(); l.text = t; l.font = load("res://assets/fonts/bangers.woff2"); l.font_size = 72; l.outline_size = 16; l.pixel_size = .0082
	l.modulate = Color(ink[1]); l.outline_modulate = Color("fffaf0"); l.position.z = .08; l.alpha_cut = Label3D.ALPHA_CUT_DISCARD; n.add_child(l)
	n.scale = Vector3.ONE * sc * .2
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * sc * 1.18, .07).set_trans(Tween.TRANS_BACK)
	tw.tween_property(n, "scale", Vector3.ONE * sc, .06)
	tw.tween_interval(.42)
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


## Star-shaped crack left in the ground.
func crack(p: Vector3, r: float) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 11
	for i in n:
		var a := i * TAU / n + randf_range(-.2, .2); var l := r * randf_range(.55, 1.0); var w := .10
		var mid := Vector3(cos(a + .12), 0, sin(a + .12)) * l * .55; var tip := Vector3(cos(a - .05), 0, sin(a - .05)) * l
		var s0 := Vector3(cos(a + w * 2), 0, sin(a + w * 2)) * r * .18; var s1 := Vector3(cos(a - w * 2), 0, sin(a - w * 2)) * r * .18
		var side := Vector3(-sin(a), 0, cos(a)) * r * .028
		for v: Vector3 in [s0, mid + side, s1, s1, mid + side, mid - side, mid + side, tip, mid - side, Vector3.ZERO, s0, s1]: st.add_vertex(v)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = _mat(Color("2b2440")); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	m.global_position = p + Vector3(0, .06, 0)
	var tw := m.create_tween(); tw.tween_interval(14.0); tw.tween_property(m, "scale", Vector3(.01, 1, .01), .6); tw.tween_callback(m.queue_free)


## Splash or spray where something skims the water.
func spray(p: Vector3, size := 1.0) -> void:
	puff(Vector3(p.x, Plan.SEA + .2, p.z), 6, Color("e6fbf6"), .7 * size, 5.0 * size, 3.0)


## Big rolling fireball in three flat colours.
func blast(p: Vector3, r: float) -> void:
	puff(p, 12, Color("4a4458"), r * .55, r * 2.0, 4.0); puff(p, 12, Color("f2703a"), r * .45, r * 1.7, 2.0); puff(p, 10, Color("ffd23f"), r * .35, r * 1.2)
	ring(p + Vector3(0, .3, 0), r * 2.2, Color("fff3c0")); chunks(p, 14, Color("4a4458"), .3, 12.0)
