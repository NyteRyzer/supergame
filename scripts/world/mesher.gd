class_name Mesher
## Collects flat-shaded panels into one mesh. Colour alpha is the paint kind read by world.gdshader.

const PLAIN := 1.0
const PAVE := 0.9
const BRICK := 0.75
const FACADE := 0.65
const GLASS := 0.5
const SHOP := 0.43             # shop windows: lit evenly from inside after dark
const TINT := 0.35
const LIT := 0.275             # sign boards and awnings: painted by day, lamp-lit by night
const GLOW := 0.2

const FAINT := [.075, .16]     # a detail this many metres across leaves the picture once that is less than a pixel, some 45 and 90 m off
const ROOFS := 5.0            # anything broad drawn above this is solid too: parapets, penthouses, crowns
const HEAD := 2.0              # things that start above this can be seen from below, so they get an underside

## Window spacing of each facade style, across and up, as drawn by world.gdshader.
const CELL := [Vector2(3.2, 3.6), Vector2(2.4, 3.8), Vector2(2.6, 3.7), Vector2(2.9, 3.3), Vector2(5.2, 5.0), Vector2(9.0, 3.6)]

static var _props := {}
static var _plain := {}
static var _steps := {}
static var _raw := {}          # library mesh to its arrays: asking the engine again is slow, and only the main thread may
static var _dark: StandardMaterial3D
static var _mat: ShaderMaterial
static var _mat_in: ShaderMaterial

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var ix := PackedInt32Array()
var shade := false              # detail: only its larger panels throw a shadow, by way of a plain copy with nothing else in it
var mid := PackedInt32Array()       # the same panels without the ones too small to see from FAINT[0] and FAINT[1] times the screen's sharpness away
var low := PackedInt32Array()
var sv := PackedVector3Array()
var si := PackedInt32Array()
var _baked: ArrayMesh
var _shadow: ArrayMesh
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


static func keep(m: Mesh) -> Mesh:
	if not _raw.has(m): var l := []; for i in m.get_surface_count(): l.append(m.surface_get_arrays(i)); _raw[m] = l
	return m
static func raw(m: Mesh, s: int) -> Array: return _raw[m][s] if _raw.has(m) else m.surface_get_arrays(s)


## Simplified copies of a mesh for when it is small on screen, picked by the engine from its size in pixels.
static func with_lods(m: Mesh) -> ImporterMesh:
	var im := ImporterMesh.new()
	for s in m.get_surface_count(): im.add_surface(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(s))
	im.generate_lods(60.0, 25.0, []); return im


## The model for each ring of street furniture: as made, about a quarter of the triangles, about a twentieth.
static func plainer(nm: String, ring: int) -> Mesh:
	var m := prop(nm)
	if ring == 0: return m
	var key := "%s:%d" % [nm, ring]
	if not _plain.has(key):
		var im := with_lods(m); var out := ArrayMesh.new()
		for s in im.get_surface_count():
			var a := im.get_surface_arrays(s); var goal: float = (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() * [.0, .26, .13][ring]; var ix_: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for i in im.get_surface_lod_count(s):
				ix_ = im.get_surface_lod_indices(s, i)
				if ix_.size() <= goal: break
			a[Mesh.ARRAY_INDEX] = ix_; var st := SurfaceTool.new(); st.create_from_arrays(a); st.deindex(); st.index(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())      # leaves out the corners nobody uses
		_plain[key] = out
	return _plain[key]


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
	var i := v.size(); var x := ix.size(); var z := i + 4
	v.resize(z); n.resize(z); c.resize(z); uv.resize(z); uv2.resize(z); ix.resize(x + 6)     # new places are zero
	v[i] = a; v[i + 1] = b; v[i + 2] = d; v[i + 3] = e
	n[i] = nn; n[i + 1] = nn; n[i + 2] = nn; n[i + 3] = nn
	c[i] = k; c[i + 1] = k; c[i + 2] = k; c[i + 3] = k
	if k.a > .6 and k.a < .8: uv[i] = u0; uv[i + 1] = Vector2(u1.x, u0.y); uv[i + 2] = u1; uv[i + 3] = Vector2(u0.x, u1.y); uv2[i] = s; uv2[i + 1] = s; uv2[i + 2] = s; uv2[i + 3] = s
	ix[x] = i; ix[x + 1] = i + 2; ix[x + 2] = i + 1; ix[x + 3] = i; ix[x + 4] = i + 3; ix[x + 5] = i + 2
	if shade:
		var big := a.distance_squared_to(b) * a.distance_squared_to(e)      # its area, squared
		if big > .00006:
			var y := mid.size(); mid.resize(y + 6); mid[y] = i; mid[y + 1] = i + 2; mid[y + 2] = i + 1; mid[y + 3] = i; mid[y + 4] = i + 3; mid[y + 5] = i + 2
			if big > .0012:
				y = low.size(); low.resize(y + 6); low[y] = i; low[y + 1] = i + 2; low[y + 2] = i + 1; low[y + 3] = i; low[y + 4] = i + 3; low[y + 5] = i + 2
				if big > .09: _cast(PackedVector3Array([a, b, d, e]))


## Keeps some corners in the simpler versions too: everything added to ix since it was this long.
func _keep(from: int) -> void: var s := ix.slice(from); mid.append_array(s); low.append_array(s)


func _cast(pts: PackedVector3Array) -> void:
	var i := sv.size(); sv.append_array(pts)
	for q in range(1, pts.size() - 1): si.append(i); si.append(i + q + 1); si.append(i + q)


## Facade coordinates across a wall w metres wide, so it holds a whole number of windows with none cut at a corner.
static func _across(w: float, style: int) -> float:
	if style < 0: return w
	var cw: float = CELL[style].x; var k := roundf(w / cw)
	if k < 1.0 and w > cw * (.45 if style == 5 else .62): k = 1.0
	return k * cw


## Facade height at y of a wall h metres tall whose windows start lift metres up: whole floors between there and the top.
static func _up(y: float, h: float, lift: float, style: int) -> float:
	if style < 0: return y
	var ch: float = CELL[style].y; var room := maxf(h - lift, .1)
	return (y - lift) * maxf(floorf(room / ch + .35), 1.0) * ch / room


## Axis-aligned box from its base centre. style >= 0 draws windows on the walls, from lift metres up.
func box(p: Vector3, s: Vector3, k: Color, style := -1, seed_ := 0.0, roof := Color(0, 0, 0, 0), solid := false, lift := 0.0) -> void:
	var x0 := p.x - s.x * .5; var x1 := p.x + s.x * .5
	var y0 := p.y; var y1 := p.y + s.y
	var z0 := p.z - s.z * .5; var z1 := p.z + s.z * .5
	var w := k
	if style >= 0: w.a = FACADE
	var ss := Vector2(style, seed_)
	var ux := _across(s.x, style); var uz := _across(s.z, style); var j: float = 40.0 * CELL[maxi(style, 0)].x; var v0 := _up(0, s.y, lift, style); var v1 := _up(s.y, s.y, lift, style)
	quad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3.BACK, w, Vector2(0, v0), Vector2(ux, v1), ss)
	quad(Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3.FORWARD, w, Vector2(j, v0), Vector2(j + ux, v1), ss)
	quad(Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3.RIGHT, w, Vector2(j * 2, v0), Vector2(j * 2 + uz, v1), ss)
	quad(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), Vector3.LEFT, w, Vector2(j * 3, v0), Vector2(j * 3 + uz, v1), ss)
	var r := roof if roof.a > 0.0 else k
	quad(Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x0, y1, z0), Vector3.UP, r)
	if y0 > HEAD and s.y < 4.0: quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Vector3.DOWN, k)
	if solid or (p.y > ROOFS and minf(s.x, s.z) >= 3.0 and s.y >= .25):
		solids.append([Transform3D(Basis(), p + Vector3(0, s.y * .5, 0)), s])


## A block between two corners of a frame (x along a wall, y up, z out of it), left open at the back.
func slab(f: Transform3D, a: Vector3, b: Vector3, k: Color, front := Color(0, 0, 0, 0)) -> void:
	var o := f.basis; var fr := front if front.a > 0.0 else k
	var a0 := f * Vector3(a.x, a.y, b.z); var b0 := f * Vector3(b.x, a.y, b.z); var d0 := f * Vector3(b.x, b.y, b.z); var e0 := f * Vector3(a.x, b.y, b.z)
	quad(a0, b0, d0, e0, o.z, fr)
	if b.z - a.z < .035: return        # too thin to show an edge
	var back_ := o.z * (a.z - b.z); var a1 := a0 + back_; var b1 := b0 + back_; var d1 := d0 + back_; var e1 := e0 + back_
	quad(b0, b1, d1, d0, o.x, k); quad(a1, a0, e0, e1, -o.x, k); quad(e0, d0, d1, e1, o.y, k)
	if a.y > .02: quad(a1, b1, b0, a0, -o.y, k)      # nobody sees the foot of a thing that stands on the ground


## A flat board cut to any outline (counter-clockwise, y up) standing out of a frame from z0 to z1. both paints the back too.
func plate(f: Transform3D, pts: PackedVector2Array, z0: float, z1: float, k: Color, side: Color, both := false) -> void:
	var t := Geometry2D.triangulate_polygon(pts)
	for q in (2 if both else 1):
		var i0 := v.size(); var x0 := ix.size(); var nn := f.basis.z.normalized() * (1.0 if q == 0 else -1.0); var z := z1 if q == 0 else z0
		for p in pts: v.append(f * Vector3(p.x, p.y, z)); n.append(nn); c.append(k); uv.append(Vector2.ZERO); uv2.append(Vector2.ZERO)
		for i in range(0, t.size(), 3):
			var turn := (pts[t[i + 1]] - pts[t[i]]).cross(pts[t[i + 2]] - pts[t[i]]) > 0.0
			var b := t[i + 1]; var d := t[i + 2]
			if turn == (q == 0): b = t[i + 2]; d = t[i + 1]
			ix.append(i0 + t[i]); ix.append(i0 + b); ix.append(i0 + d)
			if shade and q == 0: var s0 := sv.size(); sv.append(v[i0 + t[i]]); sv.append(v[i0 + b]); sv.append(v[i0 + d]); si.append(s0); si.append(s0 + 1); si.append(s0 + 2)
		if shade: _keep(x0)
	for i in pts.size():
		var a := pts[i]; var b := pts[(i + 1) % pts.size()]; var e := b - a
		quad(f * Vector3(a.x, a.y, z0), f * Vector3(b.x, b.y, z0), f * Vector3(b.x, b.y, z1), f * Vector3(a.x, a.y, z1), (f.basis * Vector3(e.y, -e.x, 0)).normalized(), side)


## A flat line w wide just inside an outline: borders, gilt and neon tubes.
func edge(f: Transform3D, pts: PackedVector2Array, inset: float, w: float, z: float, k: Color) -> void:
	var a := inset_(pts, inset); var b := inset_(pts, inset + w); var nn := f.basis.z.normalized()
	for i in pts.size():
		var j := (i + 1) % pts.size()
		quad(f * Vector3(a[i].x, a[i].y, z), f * Vector3(a[j].x, a[j].y, z), f * Vector3(b[j].x, b[j].y, z), f * Vector3(b[i].x, b[i].y, z), nn, k)


static func inset_(pts: PackedVector2Array, by: float) -> PackedVector2Array:
	var o := PackedVector2Array(); var k := pts.size()
	for i in k:
		var a := (pts[i] - pts[(i + k - 1) % k]).normalized(); var b := (pts[(i + 1) % k] - pts[i]).normalized()
		var na := Vector2(-a.y, a.x); var nb := Vector2(-b.y, b.x); var m := na + nb
		o.append(pts[i] + (m / maxf(m.length_squared() * .5, .35)) * by)
	return o


## Paints the underside of a box another colour.
func under(p: Vector3, s: Vector2, k: Color) -> void:
	p.y -= .05
	quad(Vector3(p.x - s.x * .5, p.y, p.z - s.y * .5), Vector3(p.x + s.x * .5, p.y, p.z - s.y * .5), Vector3(p.x + s.x * .5, p.y, p.z + s.y * .5), Vector3(p.x - s.x * .5, p.y, p.z + s.y * .5), Vector3.DOWN, k)


## Prism over a convex polygon (counter-clockwise seen from above), with an optional narrower top.
func prism(p: Vector3, pts: PackedVector2Array, h: float, k: Color, style := -1, seed_ := 0.0, roof := Color(0, 0, 0, 0), top := 1.0, solid := false, lift := 0.0) -> void:
	var w := k
	if style >= 0: w.a = FACADE
	var ss := Vector2(style, seed_); var v0 := _up(0, h, lift, style); var v1 := _up(h, h, lift, style)
	for i in pts.size():
		var a := pts[i]; var b := pts[(i + 1) % pts.size()]
		var l := _across(a.distance_to(b), style)
		var pa := p + Vector3(a.x, 0, a.y); var pb := p + Vector3(b.x, 0, b.y)
		var qa := p + Vector3(a.x * top, h, a.y * top); var qb := p + Vector3(b.x * top, h, b.y * top)
		var nn := (pb - pa).cross(qa - pa).normalized()
		var j: float = i * 40.0 * CELL[maxi(style, 0)].x
		quad(pa, pb, qb, qa, nn, w, Vector2(j, v0), Vector2(j + l, v1), ss)
	if top > .02:
		var r := roof if roof.a > 0.0 else k
		var i0 := v.size(); var x0 := ix.size()
		for q in pts:
			v.append(p + Vector3(q.x * top, h, q.y * top)); n.append(Vector3.UP); c.append(r); uv.append(Vector2.ZERO); uv2.append(Vector2.ZERO)
		for i in range(1, pts.size() - 1):
			ix.append(i0); ix.append(i0 + i + 1); ix.append(i0 + i)
		if shade: _keep(x0); if pts[0].length_squared() * top * top > .12: _cast(v.slice(i0))
	if p.y > HEAD and (h < 4.0 or top < .99): _soffit(p, pts, k)
	if solid or (p.y > ROOFS and h >= .2 and _broad(pts)):
		hull(p, [[pts, 0.0], [_scaled(pts, top), h]])


## Closes a shape from below, so nobody looks up through its eaves at the sky.
func _soffit(p: Vector3, pts: PackedVector2Array, k: Color) -> void:
	var i0 := v.size(); var x0 := ix.size()
	for q in pts:
		v.append(p + Vector3(q.x, 0, q.y)); n.append(Vector3.DOWN); c.append(k); uv.append(Vector2.ZERO); uv2.append(Vector2.ZERO)
	for i in range(1, pts.size() - 1):
		ix.append(i0); ix.append(i0 + i); ix.append(i0 + i + 1)
	if shade: _keep(x0)


## Wide enough to stand on.
static func _broad(pts: PackedVector2Array, k := 1.0) -> bool:
	var a := pts[0]; var b := pts[0]
	for q in pts: a = a.min(q); b = b.max(q)
	return minf(b.x - a.x, b.y - a.y) * k >= 3.0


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
	var tall: float = rings[-1][0] - rings[0][0]
	for i in rings.size() - 1:
		var r0: Array = rings[i]; var r1: Array = rings[i + 1]
		var w := k
		if style >= 0: w.a = FACADE
		for j in pts.size():
			var a := pts[j]; var b := pts[(j + 1) % pts.size()]
			var a0 := (a * float(r0[1])).rotated(r0[2]); var b0 := (b * float(r0[1])).rotated(r0[2])
			var a1 := (a * float(r1[1])).rotated(r1[2]); var b1 := (b * float(r1[1])).rotated(r1[2])
			var pa := p + Vector3(a0.x, r0[0], a0.y); var pb := p + Vector3(b0.x, r0[0], b0.y)
			var qa := p + Vector3(a1.x, r1[0], a1.y); var qb := p + Vector3(b1.x, r1[0], b1.y)
			var l := _across(a.distance_to(b), style)
			var nn := (pb - pa).cross(qa - pa)
			if nn.length() < .0001: nn = (pb - qa).cross(qb - qa)
			quad(pa, pb, qb, qa, nn.normalized(), w, Vector2(j * 40.0 * CELL[maxi(style, 0)].x, _up(float(r0[0]) - float(rings[0][0]), tall, 0, style)), Vector2(j * 40.0 * CELL[maxi(style, 0)].x + l, _up(float(r1[0]) - float(rings[0][0]), tall, 0, style)), Vector2(style, seed_))
	if p.y + float(rings[0][0]) > HEAD and float(rings[0][1]) > .02: _soffit(p + Vector3(0, rings[0][0], 0), _scaled(pts, rings[0][1], rings[0][2]), k)
	if tall < 30.0 and p.y + float(rings[0][0]) > ROOFS:      # crowns and domes: a landing, not a hologram
		for i in rings.size() - 1: if _broad(pts, maxf(rings[i][1], rings[i + 1][1])) and float(rings[i + 1][0]) > float(rings[i][0]) + .05: hull(p, [[_scaled(pts, rings[i][1], rings[i][2]), rings[i][0]], [_scaled(pts, rings[i + 1][1], rings[i + 1][2]), rings[i + 1][0]]])
	var top: Array = rings[-1]
	if top[1] > .02:
		var i0 := v.size(); var x0 := ix.size(); var rk := roof if roof.a > 0.0 else k
		for q in pts:
			var t := (q * float(top[1])).rotated(top[2])
			v.append(p + Vector3(t.x, top[0], t.y)); n.append(Vector3.UP); c.append(rk); uv.append(Vector2.ZERO); uv2.append(Vector2.ZERO)
		for i in range(1, pts.size() - 1):
			ix.append(i0); ix.append(i0 + i + 1); ix.append(i0 + i)
		if shade: _keep(x0); if pts[0].length_squared() * float(top[1]) * float(top[1]) > .12: _cast(v.slice(i0))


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
	if p.y > ROOFS * .5 and minf(hx, hz) >= 1.5: solids.append([Transform3D(Basis(), p), PackedVector3Array([Vector3(-hx, 0, hz), Vector3(hx, 0, hz), Vector3(hx, 0, -hz), Vector3(-hx, 0, -hz)] + ([Vector3(-hx, s.y, 0), Vector3(hx, s.y, 0)] if along_x else [Vector3(0, s.y, hz), Vector3(0, s.y, -hz)]))])
	if p.y > HEAD: _soffit(p, PackedVector2Array([Vector2(-hx, hz), Vector2(hx, hz), Vector2(hx, -hz), Vector2(-hx, -hz)]), k)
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
	if shade: _keep(ix.size() - 3); if (b - a).cross(d - a).length_squared() > .25: _cast(PackedVector3Array([a, b, d]))


## Appends another mesh, moved into place.
func add(m: Mesh, xf: Transform3D, recolor := Color(0, 0, 0, 0), light: Mesh = null, steps: Array = []) -> void:
	for s in m.get_surface_count():
		var a := raw(m, s)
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
		ix.append_array(shifted(ii, base))
		if shade: var less := steps if not steps.is_empty() else [ii, ii]; mid.append_array(shifted(less[0], base)); low.append_array(shifted(less[1], base))
		if shade and light == null and (xf.basis * m.get_aabb().size).length() > .9: var s0 := sv.size(); sv.append_array(xf * vv); for i in ii: si.append(i + s0)
	if light:
		var a := raw(light, 0); var s0 := sv.size(); sv.append_array(xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		for i: int in a[Mesh.ARRAY_INDEX]: si.append(i + s0)


func put(nm: String, p: Vector3, yaw := 0.0, sc := 1.0) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * sc), p)
	var m := keep(prop(nm))
	if shade: add(m, xf, Color(0, 0, 0, 0), keep(plainer(nm, 2)) if m.get_aabb().size.length() * sc > .9 else null, thinned(nm))
	else: add(m, xf)


static func shifted(ii: PackedInt32Array, by: int) -> PackedInt32Array:
	var o := ii.duplicate()
	for i in o.size(): o[i] += by
	return o


## The corners a library model keeps when it is small on screen, for each of FAINT.
static func thinned(nm: String) -> Array:
	if not _steps.has(nm):
		var im := with_lods(prop(nm)); var out := []
		for most: float in FAINT:
			var best: PackedInt32Array = im.get_surface_arrays(0)[Mesh.ARRAY_INDEX]
			for i in im.get_surface_lod_count(0): if im.get_surface_lod_size(0, i) <= most: best = im.get_surface_lod_indices(0, i)
			out.append(best)
		_steps[nm] = out if im.get_surface_count() == 1 else []
	return _steps[nm]


func mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	if v.is_empty():
		return m
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = uv2; a[Mesh.ARRAY_INDEX] = ix
	var less := {}      # each has to be shorter than the one before
	if shade and not mid.is_empty() and mid.size() < ix.size(): less[FAINT[0]] = mid
	if shade and not low.is_empty() and low.size() < mid.size(): less[FAINT[1]] = low
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], less)
	return m


## Turns the corners into something the graphics card takes. Any thread may do it.
func bake() -> void:
	if _baked: return
	_baked = mesh()
	if shade and not sv.is_empty(): var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = sv; a[Mesh.ARRAY_INDEX] = si; _shadow = ArrayMesh.new(); _shadow.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)


func node(indoors := false, far := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	bake(); mi.mesh = _baked; _baked = null
	mi.material_override = material(indoors)
	if far > 0.0:
		mi.visibility_range_end = far
	if shade:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not sv.is_empty():
			if _dark == null: _dark = StandardMaterial3D.new(); _dark.cull_mode = BaseMaterial3D.CULL_DISABLED
			var s := MeshInstance3D.new(); s.mesh = _shadow; _shadow = null; s.material_override = _dark; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; s.visibility_range_end = minf(far, 215.0) if far > 0.0 else 0.0; mi.add_child(s)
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
