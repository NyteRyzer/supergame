class_name Scatter
extends Node3D
## Street furniture and trees. Whatever stands near the camera is gathered into three rings, each drawn with a plainer model
## than the last, so a whole city of lamps and trees costs a few dozen draws. Loose things can be ripped out and used by a
## strong enough hero; they are put back a while later.

const CELL := 12.0             # for finding things by hand
const BIN := 22.0              # for drawing them
const RINGS := [[20.0, 64.0, 170.0], [28.0, 88.0, 215.0], [36.0, 110.0, 262.0]]      # how far each ring reaches, by graphics setting
const LOOSE := ["lamp", "hydrant", "bench", "mailbox", "trash", "newsbox", "signal", "barrel", "crate", "tree_a", "tree_b", "maple_a", "maple_b", "maple_c", "pine_a", "pine_b", "planter"]
const CARS := ["sedan", "coupe", "taxi", "van", "police", "ambulance"]
const PAINT := ["d9483b", "2f8f8a", "f0c040", "e9e4d6", "3a5f9a", "4a4660", "e87f3a", "7fae62", "8a4f9f", "c9d6dc", "a8323a", "2f4f4a"]
const TALL := ["lamp", "signal", "tree_a", "tree_b", "maple_a", "maple_b", "maple_c", "pine_a", "pine_b"]      # these and cars show in the last ring too
const LOW := {"tree_a": ["2f8f5b", 1.9, 1.7], "tree_b": ["2f8562", 1.6, 2.2], "maple_a": ["dc5f30", 2.0, 1.8], "maple_b": ["e59a30", 1.9, 2.0], "maple_c": ["b8403a", 1.8, 1.7], "pine_a": ["256656", 1.9, 7.6], "pine_b": ["2d7360", 1.5, 5.2]}
const WOOD := 264.0            # far trees are picked out in squares this wide
const FAR := 1750.0            # and no farther off than this

var items: Array = []          # {kind, xf, tint, at, i, gone}
var _pend := {}                # kind to [[transform, tint], ...]
var _cells := {}
var _bins := {}                # kind to {square: packed instance data}
var _sets := {}                # kind to its three MultiMeshInstance3D
var _kinds: Array = []
var _ring: Array = [[], [], []]
var _ring_at := Vector3.INF
var _ring_q := -1
var _ring_dir := Vector2.ZERO    # which way they were gathered for; zero is all round
var _far: ShaderMaterial
var _lots := {}                # square and kind to its packed trees
var _woods_at: Array = []
var _wood_at := Vector3.INF
var _wood_dir := Vector2.ZERO


func add(kind: String, p: Vector3, yaw := 0.0, sc := 1.0, tint := Color.WHITE) -> void:
	if not _pend.has(kind): _pend[kind] = []
	_pend[kind].append([Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * sc), p), tint])


## A parked car. seed picks the model and the paint.
func park(p: Vector3, yaw: float, sd: int) -> void:
	if sd < 0: add("taxi", p, yaw); return
	var r := sd % 100
	var kind := "sedan" if r < 46 else "coupe" if r < 76 else "taxi" if r < 88 else "van"
	add(kind, p, yaw, 1.0, Color.WHITE if kind == "taxi" else Color(PAINT[(sd / 100) % PAINT.size()]))


static func _floats(xf: Transform3D, car: bool, tint: Color) -> PackedFloat32Array:
	var b := xf.basis; var o := xf.origin
	var a := PackedFloat32Array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z])
	if car: a.append_array([1.0, 1.0, 1.0, 1.0, tint.r, tint.g, tint.b, tint.a])
	return a


func finish() -> void:
	for kind: String in _pend:
		var car := kind in CARS; var keep := car or kind in LOOSE; var bins := {}; _bins[kind] = bins; _kinds.append(kind)
		for q: Array in _pend[kind]:
			var xf: Transform3D = q[0]; var b := Vector2i(floori(xf.origin.x / BIN), floori(xf.origin.z / BIN))
			var pack: PackedFloat32Array = bins.get(b, PackedFloat32Array())
			if keep:
				var id := items.size(); items.append({"kind": kind, "xf": xf, "tint": q[1], "at": b, "i": pack.size(), "gone": false})
				var c := Vector2i(floori(xf.origin.x / CELL), floori(xf.origin.z / CELL))
				if not _cells.has(c): _cells[c] = []
				_cells[c].append(id)
			pack.append_array(_floats(xf, car, q[1])); bins[b] = pack
		var far := car or kind in TALL; var sets := []
		for r in (3 if far else 2):
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = car; mm.use_custom_data = car; mm.mesh = Mesher.plainer(kind, r)
			var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = Mesher.material(); n.visible = false
			if r == 2: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n); sets.append(n)
		_sets[kind] = sets
	_woods(); _pend.clear()


## A dozen triangles standing in for each tree once it is only a few pixels tall, wide squares of them at a time.
## They fold themselves away close to the camera, where the rings take over.
func _woods() -> void:
	_far = ShaderMaterial.new(); _far.shader = load("res://shaders/faraway.gdshader"); var meshes := []
	for pine in 2:
		var m := Mesher.new(); var k := Color.WHITE
		if pine: m.prism(Vector3(0, .13, 0), Mesher.ngon(5, 1.0), 1.0, k, -1, 0, k, .03)
		else: m.lathe(Vector3.ZERO, Mesher.ngon(5, 1.0), [[0.0, .45, 0.0], [1.0, 1.0, 0.3], [2.0, .4, 0.0]], k)
		meshes.append(m.mesh())
	var lots := {}
	for kind: String in LOW:
		var q: Array = LOW[kind]; var pine := int(kind.begins_with("pine")); var c := Color(q[0])
		for t: Array in _pend.get(kind, []):
			var xf: Transform3D = t[0]; var key := Vector3i(floori(xf.origin.x / WOOD), floori(xf.origin.z / WOOD), pine)
			var up := Vector3(0, 1.0 if pine else 2.2, 0); var fit := Transform3D(Basis().scaled(Vector3(q[1], q[2], q[1])), up)
			if not lots.has(key): lots[key] = PackedFloat32Array()
			var pack: PackedFloat32Array = lots[key]; pack.append_array(_floats(xf * fit, false, c)); pack.append_array([c.r, c.g, c.b, 1.0]); lots[key] = pack
	_lots = lots
	for pine in 2:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = meshes[pine]
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = _far; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); _woods_at.append(n)


## Gathers the far trees in front of the camera. A longer job than the rings, and needed far less often.
func _plant(p: Vector3, dir: Vector2, half: float) -> void:
	var turn := absf(dir.angle_to(_wood_dir)) if dir != Vector2.ZERO and _wood_dir != Vector2.ZERO else (0.0 if dir == _wood_dir else PI)
	if _wood_at.distance_to(p) < 70.0 and turn < .30: return
	_wood_at = p; _wood_dir = dir; var edge := cos(minf(half + .55, PI)); var here := Vector2(p.x, p.z); var packs := [PackedFloat32Array(), PackedFloat32Array()]
	for key: Vector3i in _lots:
		var to := Vector2((key.x + .5) * WOOD, (key.y + .5) * WOOD) - here; var d := to.length()
		if d > FAR or (dir != Vector2.ZERO and d > WOOD and (to + dir * WOOD * .75).normalized().dot(dir) < edge): continue
		var q: PackedFloat32Array = packs[key.z]; q.append_array(_lots[key]); packs[key.z] = q
	for pine in 2:
		var q: PackedFloat32Array = packs[pine]; var n: MultiMeshInstance3D = _woods_at[pine]; var mm := n.multimesh; var count := q.size() / 16; n.visible = count > 0
		if count == 0: continue
		if mm.instance_count < count: mm.visible_instance_count = -1; mm.instance_count = count + 400
		q.resize(mm.instance_count * 16); mm.custom_aabb = AABB(p - Vector3(FAR, 900, FAR) - Vector3(WOOD, 0, WOOD), Vector3(FAR + WOOD, 900, FAR + WOOD) * 2.0); mm.buffer = q; mm.visible_instance_count = count


func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var f := Vector2(-cam.global_basis.z.x, -cam.global_basis.z.z); var size := get_viewport().get_visible_rect().size
	var half := atan(tan(deg_to_rad(cam.fov) * .5) * maxf(size.x / maxf(size.y, 1.0), 1.0))
	var dir := f.normalized() if f.length() > .75 else Vector2.ZERO; gather(cam.global_position, dir, half); _plant(cam.global_position, dir, half)


## Brings the rings round to the camera, leaving out what is well behind it. Takes a quarter of
## a millisecond, and only when the camera has moved or turned enough to matter.
func gather(p: Vector3, dir := Vector2.ZERO, half := 1.0) -> void:
	if _kinds.is_empty() or p.y < -100.0: return
	var q := clampi(int(Game.opts.quality), 0, 2); var turn := absf(dir.angle_to(_ring_dir)) if dir != Vector2.ZERO and _ring_dir != Vector2.ZERO else (0.0 if dir == _ring_dir else PI)
	if q != _ring_q or _ring_at.distance_to(p) > maxf(4.0, p.y * .09) or turn > .14:
		var edge := cos(minf(half + .46, PI)); var here := Vector2(p.x, p.z)
		_ring_q = q; _ring_at = p; _ring_dir = dir; _ring = [[], [], []]; var reach: Array = RINGS[q]; var n := ceili(reach[2] / BIN) + 1; var c := Vector2i(floori(p.x / BIN), floori(p.z / BIN))
		_far.set_shader_parameter("nearest", reach[2] - BIN * .71 - 14.0)
		for i in range(-n, n + 1):
			for j in range(-n, n + 1):
				var b := c + Vector2i(i, j); var d := p.distance_to(Vector3((b.x + .5) * BIN, minf(p.y, 0.0), (b.y + .5) * BIN))
				if d > reach[2]: continue
				var to := Vector2((b.x + .5) * BIN, (b.y + .5) * BIN) - here
				if dir != Vector2.ZERO and d > 48.0 and (to + dir * 17.0).normalized().dot(dir) < edge: continue      # behind you, and too far off to throw a shadow into view
				for r in 3: if d < reach[r]: _ring[r].append(b); break
		for kind: String in _kinds: _lay(kind)


func _lay(kind: String) -> void:
	var bins: Dictionary = _bins[kind]; var sets: Array = _sets[kind]; var stride := 20 if kind in CARS else 12
	for r in sets.size():
		var pack := PackedFloat32Array()
		for b: Vector2i in _ring[r]: if bins.has(b): pack.append_array(bins[b])
		var n: MultiMeshInstance3D = sets[r]; var mm := n.multimesh; var count := pack.size() / stride; n.visible = count > 0
		if count == 0: continue
		if mm.instance_count < count: mm.visible_instance_count = -1; mm.instance_count = count + 24
		pack.resize(mm.instance_count * stride); mm.buffer = pack; mm.visible_instance_count = count
		var w: float = RINGS[_ring_q][r] + BIN; mm.custom_aabb = AABB(_ring_at - Vector3(w, w + 20.0, w), Vector3(w, w + 20.0, w) * 2.0)


## Closest loose thing within reach, or -1.
func near(p: Vector3, r: float, cars := true) -> int:
	var best := -1; var bd := r
	var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for id: int in _cells.get(c + Vector2i(dx, dz), []):
				var it: Dictionary = items[id]
				if it.gone or (not cars and it.kind in CARS): continue
				var q: Vector3 = it.xf.origin
				var d := Vector2(q.x - p.x, q.z - p.z).length()
				if d < bd and absf(q.y - p.y) < 4.0:
					bd = d; best = id
	return best


func _set_item(it: Dictionary, xf: Transform3D) -> void:
	var pack: PackedFloat32Array = _bins[it.kind][it.at]; var f := _floats(xf, false, Color.WHITE)
	for i in 12: pack[it.i + i] = f[i]
	_bins[it.kind][it.at] = pack; _lay(it.kind)


func take(id: int) -> Dictionary:
	var it: Dictionary = items[id]
	it.gone = true; _set_item(it, Transform3D(Basis().scaled(Vector3.ONE * .001), it.xf.origin - Vector3(0, 60, 0)))
	return it


func put_back(id: int) -> void:
	var it: Dictionary = items[id]
	it.gone = false; _set_item(it, it.xf)


## Parked cars within r, nearest first.
func cars_near(p: Vector3, r: float) -> Array:
	var out := []; var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL)); var n := ceili(r / CELL)
	for dx in range(-n, n + 1):
		for dz in range(-n, n + 1):
			for id: int in _cells.get(c + Vector2i(dx, dz), []):
				if items[id].kind in CARS and not items[id].gone and items[id].xf.origin.distance_to(p) < r: out.append(id)
	out.sort_custom(func(a: int, b: int) -> bool: return items[a].xf.origin.distance_squared_to(p) < items[b].xf.origin.distance_squared_to(p))
	return out
