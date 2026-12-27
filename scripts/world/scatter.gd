class_name Scatter
extends Node3D
## Street furniture and trees, drawn as chunked multimeshes. Loose things can be ripped out and
## used by a strong enough hero; they are put back a while later.

const CHUNK := 264.0
const CELL := 12.0
const LOOSE := ["lamp", "hydrant", "bench", "mailbox", "trash", "newsbox", "signal", "barrel", "crate", "tree_a", "tree_b", "maple_a", "maple_b", "maple_c", "pine_a", "pine_b", "planter"]
const CARS := ["sedan", "coupe", "taxi", "van", "police", "ambulance"]
const PAINT := ["d9483b", "2f8f8a", "f0c040", "e9e4d6", "3a5f9a", "4a4660", "e87f3a", "7fae62", "8a4f9f", "c9d6dc", "a8323a", "2f4f4a"]
const FAR := {"sedan": 260.0, "coupe": 260.0, "taxi": 260.0, "van": 260.0, "police": 260.0, "ambulance": 260.0, "lamp": 230.0, "signal": 200.0, "tree_a": 230.0, "tree_b": 230.0, "maple_a": 260.0, "maple_b": 260.0, "maple_c": 260.0, "pine_a": 260.0, "pine_b": 260.0}
const LOW := {"tree_a": ["2f8f5b", 1.9, 1.7], "tree_b": ["2f8562", 1.6, 2.2], "maple_a": ["dc5f30", 2.0, 1.8], "maple_b": ["e59a30", 1.9, 2.0], "maple_c": ["b8403a", 1.8, 1.7], "pine_a": ["256656", 1.9, 0.0], "pine_b": ["2d7360", 1.5, 0.0]}

var items: Array = []           # {kind, xf, mm, i, gone}
var _pend := {}
var _cells := {}


func add(kind: String, p: Vector3, yaw := 0.0, sc := 1.0, tint := Color.WHITE) -> void:
	var key := [kind, floori(p.x / CHUNK), floori(p.z / CHUNK)]
	if not _pend.has(key): _pend[key] = []
	_pend[key].append([Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * sc), p), tint])


## A parked car. seed picks the model and the paint.
func park(p: Vector3, yaw: float, sd: int) -> void:
	if sd < 0: add("taxi", p, yaw); return
	var r := sd % 100
	var kind := "sedan" if r < 46 else "coupe" if r < 76 else "taxi" if r < 88 else "van"
	add(kind, p, yaw, 1.0, Color.WHITE if kind == "taxi" else Color(PAINT[(sd / 100) % PAINT.size()]))


## A dozen triangles standing in for a tree once it is only a few pixels tall.
static func _low(kind: String) -> Mesh:
	var m := Mesher.new(); var q: Array = LOW[kind]; var k := Mesher.col(q[0])
	if kind.begins_with("pine"): m.prism(Vector3(0, 1, 0), Mesher.ngon(5, q[1]), 7.6 if kind == "pine_a" else 5.2, k, -1, 0, k, .03)
	else: m.lathe(Vector3(0, 2.2, 0), Mesher.ngon(5, q[1]), [[0.0, .45, 0.0], [q[2], 1.0, 0.3], [q[2] * 2.0, .4, 0.0]], k)
	return m.mesh()


func finish() -> void:
	var lows := {}
	for key: Array in _pend:
		var list: Array = _pend[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = key[0] in CARS; mm.use_custom_data = key[0] in CARS
		mm.mesh = Mesher.prop(key[0])
		mm.instance_count = list.size()
		var mid := Vector3(((key[1] as int) + .5) * CHUNK, 0, ((key[2] as int) + .5) * CHUNK)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = Mesher.material()
		node.position = mid
		node.visibility_range_end = float(FAR.get(key[0], 170.0)) + CHUNK * .5
		add_child(node)
		var lm: MultiMesh = null
		if LOW.has(key[0]):
			if not lows.has(key[0]): lows[key[0]] = _low(key[0])
			lm = MultiMesh.new(); lm.transform_format = MultiMesh.TRANSFORM_3D; lm.mesh = lows[key[0]]; lm.instance_count = list.size()
			var far := MultiMeshInstance3D.new(); far.multimesh = lm; far.material_override = Mesher.material(); far.position = mid
			far.visibility_range_begin = node.visibility_range_end; far.visibility_range_end = 2600.0; far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(far)
		for i in list.size():
			var xf: Transform3D = list[i][0]
			if mm.use_custom_data: mm.set_instance_color(i, Color.WHITE); mm.set_instance_custom_data(i, list[i][1])
			mm.set_instance_transform(i, Transform3D(xf.basis, xf.origin - mid))
			if lm: lm.set_instance_transform(i, Transform3D(xf.basis, xf.origin - mid))
			if key[0] in LOOSE or key[0] in CARS:
				var id := items.size()
				items.append({"kind": key[0], "xf": xf, "tint": list[i][1], "mm": mm, "i": i, "mid": mid, "gone": false})
				var c := Vector2i(floori(xf.origin.x / CELL), floori(xf.origin.z / CELL))
				if not _cells.has(c): _cells[c] = []
				_cells[c].append(id)
	_pend.clear()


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


func take(id: int) -> Dictionary:
	var it: Dictionary = items[id]
	it.gone = true
	(it.mm as MultiMesh).set_instance_transform(it.i, Transform3D(Basis().scaled(Vector3.ONE * .001), it.xf.origin - it.mid - Vector3(0, 60, 0)))
	return it


func put_back(id: int) -> void:
	var it: Dictionary = items[id]
	it.gone = false
	(it.mm as MultiMesh).set_instance_transform(it.i, Transform3D(it.xf.basis, it.xf.origin - it.mid))


## Parked cars within r, nearest first.
func cars_near(p: Vector3, r: float) -> Array:
	var out := []; var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL)); var n := ceili(r / CELL)
	for dx in range(-n, n + 1):
		for dz in range(-n, n + 1):
			for id: int in _cells.get(c + Vector2i(dx, dz), []):
				if items[id].kind in CARS and not items[id].gone and items[id].xf.origin.distance_to(p) < r: out.append(id)
	out.sort_custom(func(a: int, b: int) -> bool: return items[a].xf.origin.distance_squared_to(p) < items[b].xf.origin.distance_squared_to(p))
	return out
