class_name Mesher
## Collects flat-shaded panels into one mesh. Colour alpha is the paint kind read by world.gdshader.

const PLAIN := 1.0
const PAVE := 0.9
const BRICK := 0.75
const FACADE := 0.65
const GLASS := 0.5
const TINT := 0.35
const GLOW := 0.2

static var _props := {}
static var _mat: ShaderMaterial
static var _mat_in: ShaderMaterial

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var ix := PackedInt32Array()
var solids: Array = []          # for collision: [Transform3D, Vector3 size of a box] or [Transform3D, points to wrap]


static func material(indoors := false) -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new(); _mat.shader = load("res://shaders/world.gdshader")
		_mat_in = _mat.duplicate(); _mat_in.set_shader_parameter("inside", 1.0)
	return _mat_in if indoors else _mat


static func col(hex: String, kind := PLAIN) -> Color:
	var k := Color(hex)
	k.a = kind
	return k


## Meshes from the generated prop library, by name.
static func prop(nm: String) -> Mesh:
	if _props.is_empty():
		for f in ["props", "kit"]:
			var s: Node = (load("res://assets/props/%s.glb" % f) as PackedScene).instantiate()
			for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
				_props[String(m.name)] = m.mesh
			s.free()
	return _props[nm]


static func prop_node(nm: String, tint := Color.WHITE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = prop(nm)
	if tint == Color.WHITE:
		m.material_override = material()
	else:
		var mt := material().duplicate()
		mt.set_shader_parameter("tint", tint)
		m.material_override = mt
	return m


func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, nn: Vector3, k: Color, u0 := Vector2.ZERO, u1 := Vector2.ZERO, s := Vector2.ZERO) -> void:
	# a b d e counter-clockwise seen from outside: a bottom-left, b bottom-right, d top-right, e top-left
	var i := v.size()
	v.append(a); v.append(b); v.append(d); v.append(e)
	n.append(nn); n.append(nn); n.append(nn); n.append(nn)
	c.append(k); c.append(k); c.append(k); c.append(k)
	uv.append(u0); uv.append(Vector2(u1.x, u0.y)); uv.append(u1); uv.append(Vector2(u0.x, u1.y))
	uv2.append(s); uv2.append(s); uv2.append(s); uv2.append(s)
	ix.append(i); ix.append(i + 2); ix.append(i + 1); ix.append(i); ix.append(i + 3); ix.append(i + 2)


## Axis-aligned box from its base centre. style >= 0 draws windows on the walls.
func box(p: Vector3, s: Vector3, k: Color, style := -1, seed_ := 0.0, roof := Color(0, 0, 0, 0), solid := false) -> void:
	var x0 := p.x - s.x * .5; var x1 := p.x + s.x * .5
	var y0 := p.y; var y1 := p.y + s.y
	var z0 := p.z - s.z * .5; var z1 := p.z + s.z * .5
	var w := k
	if style >= 0: w.a = FACADE
	var ss := Vector2(style, seed_)
	# windows are centred on each wall
	var ux := s.x * .5; var uz := s.z * .5
	quad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3.BACK, w, Vector2(-ux, y0), Vector2(ux, y1), ss)
	quad(Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3.FORWARD, w, Vector2(-ux, y0), Vector2(ux, y1), ss)
	quad(Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3.RIGHT, w, Vector2(-uz, y0), Vector2(uz, y1), ss)
	quad(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), Vector3.LEFT, w, Vector2(-uz, y0), Vector2(uz, y1), ss)
	var r := roof if roof.a > 0.0 else k
	quad(Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x0, y1, z0), Vector3.UP, r)
	if solid:
		solids.append([Transform3D(Basis(), p + Vector3(0, s.y * .5, 0)), s])


## Underside, for things seen from below.
func under(p: Vector3, s: Vector2, k: Color) -> void:
	quad(Vector3(p.x - s.x * .5, p.y, p.z - s.y * .5), Vector3(p.x + s.x * .5, p.y, p.z - s.y * .5), Vector3(p.x + s.x * .5, p.y, p.z + s.y * .5), Vector3(p.x - s.x * .5, p.y, p.z + s.y * .5), Vector3.DOWN, k)


## Prism over a convex polygon (counter-clockwise seen from above), with an optional narrower top.
func prism(p: Vector3, pts: PackedVector2Array, h: float, k: Color, style := -1, seed_ := 0.0, roof := Color(0, 0, 0, 0), top := 1.0, solid := false) -> void:
	var w := k
	if style >= 0: w.a = FACADE
	var ss := Vector2(style, seed_)
	var run := 0.0
	for i in pts.size():
		var a := pts[i]; var b := pts[(i + 1) % pts.size()]
		var l := a.distance_to(b)
		var pa := p + Vector3(a.x, 0, a.y); var pb := p + Vector3(b.x, 0, b.y)
		var qa := p + Vector3(a.x * top, h, a.y * top); var qb := p + Vector3(b.x * top, h, b.y * top)
		var nn := (pb - pa).cross(qa - pa).normalized()
		quad(pa, pb, qb, qa, nn, w, Vector2(run, p.y), Vector2(run + l, p.y + h), ss)
		run += l
	if top > .02:
		var r := roof if roof.a > 0.0 else k
		var i0 := v.size()
		for q in pts:
			v.append(p + Vector3(q.x * top, h, q.y * top)); n.append(Vector3.UP); c.append(r); uv.append(Vector2.ZERO); uv2.append(Vector2.ZERO)
		for i in range(1, pts.size() - 1):
			ix.append(i0); ix.append(i0 + i + 1); ix.append(i0 + i)
	if solid:
		hull(p, [[pts, 0.0], [_scaled(pts, top), h]])


## A solid that fits round some outlines, each [points, height]: what you bump into is what you see.
func hull(p: Vector3, rings: Array) -> void:
	var a := PackedVector3Array()
	for r: Array in rings:
		for q: Vector2 in r[0]: a.append(Vector3(q.x, r[1], q.y))
	solids.append([Transform3D(Basis(), p), a])


static func _scaled(pts: PackedVector2Array, k: float, turn := 0.0) -> PackedVector2Array:
	var o := PackedVector2Array()
	for q in pts: o.append((q * k).rotated(turn))
	return o


## Square bar between two points, for trusses, cables and braces.
func beam(a: Vector3, b: Vector3, w: float, k: Color) -> void:
	var d := (b - a).normalized()
	var up := Vector3.UP if absf(d.y) < .95 else Vector3.RIGHT
	var sx := d.cross(up).normalized() * w * .5
	var sy := sx.cross(d).normalized() * w * .5
	for q: Array in [[sx, sy], [sy, -sx], [-sx, -sy], [-sy, sx]]:
		var o: Vector3 = q[0]; var t: Vector3 = q[1]
		quad(a + o - t, b + o - t, b + o + t, a + o + t, o.normalized(), k)
		

## Vertical-sided shape over a polygon whose radius and turn change with height: rings of [y, scale, turn].
func lathe(p: Vector3, pts: PackedVector2Array, rings: Array, k: Color, style := -1, seed_ := 0.0, roof := Color(0, 0, 0, 0)) -> void:
	for i in rings.size() - 1:
		var r0: Array = rings[i]; var r1: Array = rings[i + 1]
		var w := k
		if style >= 0: w.a = FACADE
		var run := 0.0
		for j in pts.size():
			var a := pts[j]; var b := pts[(j + 1) % pts.size()]
			var a0 := (a * float(r0[1])).rotated(r0[2]); var b0 := (b * float(r0[1])).rotated(r0[2])
			var a1 := (a * float(r1[1])).rotated(r1[2]); var b1 := (b * float(r1[1])).rotated(r1[2])
			var pa := p + Vector3(a0.x, r0[0], a0.y); var pb := p + Vector3(b0.x, r0[0], b0.y)
			var qa := p + Vector3(a1.x, r1[0], a1.y); var qb := p + Vector3(b1.x, r1[0], b1.y)
			var l := a.distance_to(b)
			var nn := (pb - pa).cross(qa - pa)
			if nn.length() < .0001: nn = (pb - qa).cross(qb - qa)
			quad(pa, pb, qb, qa, nn.normalized(), w, Vector2(run, p.y + r0[0]), Vector2(run + l, p.y + r1[0]), Vector2(style, seed_))
			run += l
	var top: Array = rings[-1]
	if top[1] > .02:
		var i0 := v.size(); var rk := roof if roof.a > 0.0 else k
		for q in pts:
			var t := (q * float(top[1])).rotated(top[2])
			v.append(p + Vector3(t.x, top[0], t.y)); n.append(Vector3.UP); c.append(rk); uv.append(Vector2.ZERO); uv2.append(Vector2.ZERO)
		for i in range(1, pts.size() - 1):
			ix.append(i0); ix.append(i0 + i + 1); ix.append(i0 + i)


static func ngon(sides: int, r: float, turn := 0.0, sq := 1.0) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in sides:
		var a := -TAU * i / sides + turn
		o.append(Vector2(cos(a) * r, sin(a) * r * sq))
	return o


## Rectangle with cut corners.
static func chamfer(w: float, d: float, cut: float) -> PackedVector2Array:
	var x := w * .5; var z := d * .5
	return PackedVector2Array([Vector2(-x + cut, z), Vector2(x - cut, z), Vector2(x, z - cut), Vector2(x, -z + cut), Vector2(x - cut, -z), Vector2(-x + cut, -z), Vector2(-x, -z + cut), Vector2(-x, z - cut)])


## Gable roof along x (or z) sitting on a rectangle.
func gable(p: Vector3, s: Vector3, k: Color, wall: Color, along_x := true) -> void:
	var hx := s.x * .5; var hz := s.z * .5
	if along_x:
		var a := p + Vector3(-hx, s.y, 0); var b := p + Vector3(hx, s.y, 0)
		var nf := Vector3(0, hz, s.y).normalized(); var nb := Vector3(0, hz, -s.y).normalized()
		quad(p + Vector3(-hx, 0, hz), p + Vector3(hx, 0, hz), b, a, nf, k)
		quad(p + Vector3(hx, 0, -hz), p + Vector3(-hx, 0, -hz), a, b, nb, k)
		tri(p + Vector3(hx, 0, hz), p + Vector3(hx, 0, -hz), b, Vector3.RIGHT, wall)
		tri(p + Vector3(-hx, 0, -hz), p + Vector3(-hx, 0, hz), a, Vector3.LEFT, wall)
	else:
		var a := p + Vector3(0, s.y, hz); var b := p + Vector3(0, s.y, -hz)
		var nr := Vector3(s.y, hx, 0).normalized(); var nl := Vector3(-s.y, hx, 0).normalized()
		quad(p + Vector3(hx, 0, hz), p + Vector3(hx, 0, -hz), b, a, nr, k)
		quad(p + Vector3(-hx, 0, -hz), p + Vector3(-hx, 0, hz), a, b, nl, k)
		tri(p + Vector3(-hx, 0, hz), p + Vector3(hx, 0, hz), a, Vector3.BACK, wall)
		tri(p + Vector3(hx, 0, -hz), p + Vector3(-hx, 0, -hz), b, Vector3.FORWARD, wall)


func tri(a: Vector3, b: Vector3, d: Vector3, nn: Vector3, k: Color) -> void:
	var i := v.size()
	for q in [a, b, d]:
		v.append(q); n.append(nn); c.append(k); uv.append(Vector2.ZERO); uv2.append(Vector2.ZERO)
	ix.append(i); ix.append(i + 2); ix.append(i + 1)


## Appends another mesh, moved into place.
func add(m: Mesh, xf: Transform3D, recolor := Color(0, 0, 0, 0)) -> void:
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var base := v.size()
		var vv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		v.append_array(xf * vv)
		n.append_array(Transform3D(xf.basis.orthonormalized(), Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		if recolor.a > 0.0:
			var f := PackedColorArray(); f.resize(vv.size()); f.fill(recolor); c.append_array(f)
		else:
			c.append_array(a[Mesh.ARRAY_COLOR])
		var z := PackedVector2Array(); z.resize(vv.size()); z.fill(Vector2.ZERO)
		uv.append_array(z); uv2.append_array(z)
		var ii: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in ii: ix.append(i + base)


func put(nm: String, p: Vector3, yaw := 0.0, sc := 1.0) -> void:
	add(prop(nm), Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * sc), p))


func mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	if v.is_empty():
		return m
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = uv2; a[Mesh.ARRAY_INDEX] = ix
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func node(indoors := false, far := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh()
	mi.material_override = material(indoors)
	if far > 0.0:
		mi.visibility_range_end = far
	return mi


func body(layer := 1) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = layer
	b.collision_mask = 0
	for s: Array in solids:
		var cs := CollisionShape3D.new()
		if s[1] is Vector3: var bs := BoxShape3D.new(); bs.size = s[1]; cs.shape = bs
		else: var hs := ConvexPolygonShape3D.new(); hs.points = s[1]; cs.shape = hs
		cs.transform = s[0]
		b.add_child(cs)
	return b
