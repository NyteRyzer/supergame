class_name Scatter
extends Node3D
## Street furniture and trees, drawn as chunked multimeshes. Loose things can be ripped out and
## used by a strong enough hero; they are put back a while later.

const CHUNK := 264.0
const CELL := 12.0
const LOOSE := ["lamp", "hydrant", "bench", "mailbox", "trash", "newsbox", "signal", "barrel", "crate", "tree_a", "tree_b", "maple_a", "maple_b", "maple_c", "pine_a", "pine_b", "planter"]
const FAR := {"lamp": 260.0, "signal": 260.0, "tree_a": 420.0, "tree_b": 420.0, "maple_a": 420.0, "maple_b": 420.0, "maple_c": 420.0, "pine_a": 460.0, "pine_b": 460.0}

var items: Array = []           # {kind, xf, mm, i, gone}
var _pend := {}
var _cells := {}


func add(kind: String, p: Vector3, yaw := 0.0, sc := 1.0) -> void:
	var key := [kind, floori(p.x / CHUNK), floori(p.z / CHUNK)]
	if not _pend.has(key): _pend[key] = []
	_pend[key].append(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * sc), p))


func finish() -> void:
	for key: Array in _pend:
		var list: Array = _pend[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Mesher.prop(key[0])
		mm.instance_count = list.size()
		var mid := Vector3(((key[1] as int) + .5) * CHUNK, 0, ((key[2] as int) + .5) * CHUNK)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = Mesher.material()
		node.position = mid
		node.visibility_range_end = float(FAR.get(key[0], 170.0)) + CHUNK * .5
		add_child(node)
		for i in list.size():
			var xf: Transform3D = list[i]
			mm.set_instance_transform(i, Transform3D(xf.basis, xf.origin - mid))
			if key[0] in LOOSE:
				var id := items.size()
				items.append({"kind": key[0], "xf": xf, "mm": mm, "i": i, "mid": mid, "gone": false})
				var c := Vector2i(floori(xf.origin.x / CELL), floori(xf.origin.z / CELL))
				if not _cells.has(c): _cells[c] = []
				_cells[c].append(id)
	_pend.clear()


## Closest loose thing within reach, or -1.
func near(p: Vector3, r: float) -> int:
	var best := -1; var bd := r
	var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for id: int in _cells.get(c + Vector2i(dx, dz), []):
				var it: Dictionary = items[id]
				if it.gone: continue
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
