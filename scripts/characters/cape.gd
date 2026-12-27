class_name Cape
extends MeshInstance3D
## Small verlet cloth pinned at the shoulders. The hem steps like an art-deco setback.

const W := 9
const H := 10
var rig: Rig
var kind := "stepped"
var width := .40
var drop := 1.12
var p := PackedVector3Array()
var o := PackedVector3Array()
var wind := Vector3.ZERO
var _len: Array[int] = []
var _am := ArrayMesh.new()
var _ready_pts := false


func setup(r: Rig, suit: Dictionary) -> void:
	rig = r
	top_level = true
	kind = suit.get("cape", "stepped")
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/cape.gdshader")
	var c := Color(suit.get("capec", "f2703a"))
	m.set_shader_parameter("outer", c)
	m.set_shader_parameter("inner", Color(suit.get("capein", c.darkened(.45).to_html(false))))
	m.set_shader_parameter("trim", Color(suit.get("second", "f6e7c8")))
	material_override = m
	mesh = _am
	custom_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	_len.clear()
	for x in W - 1:
		var d := absi(x * 2 - (W - 2)) / 2   # 0 in the middle
		match kind:
			"split": _len.append([5, 7, 8, 9][clampi(d, 0, 3)])
			"mantle": _len.append([5, 5, 4, 4][clampi(d, 0, 3)])
			_: _len.append([9, 9, 8, 7][clampi(d, 0, 3)])
	_ready_pts = false


func _anchor(x: int) -> Vector3:
	var f := float(x) / (W - 1) * 2.0 - 1.0
	var s3 := rig.bone_global(Rig.SPINE3)
	var y := 0.135 - absf(f) * .012
	return s3 * Vector3(f * width * .5, y, lerpf(.150, .085, absf(f) * absf(f)))


func step(dt: float, vel: Vector3) -> void:
	if rig == null or not is_visible_in_tree(): return
	var jump := _anchor(0) - p[0] if _ready_pts and p.size() == W * H else Vector3.ZERO; var give := 40.0 * maxf(dt, .001); dt = clampf(dt, .001, .033)
	if jump.length() > give and jump.length() < 60.0:      # at speed the cloth rides along, however few frames there are
		var ride := jump * (1.0 - give / jump.length())
		for i in W * H: p[i] += ride; o[i] += ride
	var seg := drop / (H - 1)
	if not _ready_pts or p.size() != W * H or jump.length() >= 60.0:
		p.resize(W * H); o.resize(W * H)
		for y in H:
			for x in W:
				var a := _anchor(x) + Vector3(0, -seg * y, 0) + rig.global_transform.basis.z * .03 * y
				p[y * W + x] = a; o[y * W + x] = a
		_ready_pts = true
	var t := Time.get_ticks_msec() * .001
	var air := -vel * 2.6
	if air.length() > 34.0: air = air.normalized() * 34.0
	if air.y > 0.0: air = Vector3(air.x, minf(air.y * .55, 13.5), air.z) + rig.global_transform.basis.z * air.y * .28      # a fall lifts it up and out, never straight up
	air += wind + rig.global_transform.basis.z * (1.4 + sin(t * 1.7) * .8)
	var g := Vector3(0, -9.8, 0); var wave: Array[Vector3] = []; var gale := clampf(air.length() / 30.0, 0.0, 1.0)      # ripples running down to the hem
	for y in H: wave.append(rig.global_transform.basis.z * sin(t * 11.0 - y * 1.05) * gale * 15.0 * y / H)
	var sink := Vector3(0, minf(vel.y, 0.0) * dt, 0)      # damping is felt against the falling body, or it would act as a gale from below
	for y in range(1, H):
		for x in W:
			var i := y * W + x
			var flut := Vector3(sin(t * 9.0 + x * 1.3 + y * .9), cos(t * 7.0 + x + y * 1.1) * .5, sin(t * 8.0 - x)) * (0.6 + air.length() * .16) + wave[y]
			var np := p[i] + sink + (p[i] - o[i] - sink) * .955 + (g + air + flut) * dt * dt
			o[i] = p[i]
			p[i] = np
	for x in W:
		p[x] = _anchor(x); o[x] = p[x]
	# body the cloth may not pass through
	var hip := rig.bone_global(Rig.PELVIS).origin
	var chest := rig.bone_global(Rig.SPINE3).origin
	var kr := rig.bone_global(Rig.KNEE_R).origin
	var kl := rig.bone_global(Rig.KNEE_L).origin
	var back := rig.global_transform.basis.z
	for it in 4:
		for y in range(1, H):
			for x in W:
				var i := y * W + x
				_link(i, i - W, seg, y - 1 == 0)
				if x > 0: _link(i, i - 1, width * (1.0 + y * .115) / (W - 1), false)
		for y in range(1, H):
			for x in W:
				var i := y * W + x
				p[i] = _push(p[i], chest, hip, .165, back)
				p[i] = _push(p[i], hip, kr, .125, back)
				p[i] = _push(p[i], hip, kl, .125, back)
	for i in range(W, W * H):                 # cloth, not elastic: a sudden stop or start may not stretch it
		var d := p[i] - p[i - W]; var l := d.length()
		if l > seg * 1.12: var to := p[i - W] + d * (seg * 1.12 / l); o[i] += to - p[i]; p[i] = to
	_draw_cloth()


func _link(a: int, b: int, l: float, pin: bool) -> void:
	var d := p[a] - p[b]
	var n := d.length()
	if n < .0001: return
	var c := d * ((n - l) / n)
	if pin or b < W:
		p[a] -= c
	else:
		p[a] -= c * .5; p[b] += c * .5


func _push(q: Vector3, a: Vector3, b: Vector3, r: float, back: Vector3) -> Vector3:
	var ab := b - a
	var k := clampf((q - a).dot(ab) / ab.length_squared(), 0, 1)
	var c := a + ab * k
	var d := q - c
	var n := d.length()
	if n < r:
		return c + (d + back * .06).normalized() * r
	return q


## Every strip has corners of its own, bent forward and back in turn, so the cloth hangs in pleats with crisp shading.
func _draw_cloth() -> void:
	var n := (W - 1) * 2 * H; var v := PackedVector3Array(); var nr := PackedVector3Array(); var uv := PackedVector2Array(); var ix := PackedInt32Array()
	v.resize(n); nr.resize(n); uv.resize(n)
	global_transform = Transform3D(Basis(), p[W / 2])
	var base := p[W / 2]; var q := PackedVector3Array(); q.resize(W * H)
	for y in H:
		var deep := .008 + .036 * y / (H - 1)
		for x in W:
			var i := y * W + x
			var out := (p[y * W + mini(x + 1, W - 1)] - p[y * W + maxi(x - 1, 0)]).cross(p[mini(y + 1, H - 1) * W + x] - p[maxi(y - 1, 0) * W + x]).normalized() * -1.0
			q[i] = p[i] - base + out * (deep if x % 2 == 0 else -deep * .4)
	for x in W - 1:
		for y in H:
			var i := (x * H + y) * 2; var a := q[y * W + x]; var b := q[y * W + x + 1]; var dn := q[mini(y + 1, H - 1) * W + x] - q[maxi(y - 1, 0) * W + x]
			v[i] = a; v[i + 1] = b; var nn := (b - a).cross(dn).normalized() * -1.0; nr[i] = nn; nr[i + 1] = nn
			uv[i] = Vector2(float(x) / (W - 1), 0); uv[i + 1] = Vector2(float(x + 1) / (W - 1), 0)
			if y < mini(_len[x], H - 1): ix.append_array([i, i + 2, i + 1, i + 1, i + 2, i + 3])      # facing outward, away from the back
	var m := []
	m.resize(Mesh.ARRAY_MAX)
	m[Mesh.ARRAY_VERTEX] = v; m[Mesh.ARRAY_NORMAL] = nr; m[Mesh.ARRAY_TEX_UV] = uv; m[Mesh.ARRAY_INDEX] = ix
	_am.clear_surfaces()
	_am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m)
