extends Node
## Writes every face of the built world to a file, for tools/coplanar.py to look for surfaces fighting over one plane.
## godot --headless --path . res://tests/dev/planes.tscn -- out.bin

func _ready() -> void:
	Game.quiet = true; var main := Main.new(); main.set_meta("bare", true); add_child(main); await main.assemble(func(_p: float) -> void: pass)
	var out := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE); var city := main.world.city; city.set_process(false)
	_dump(out, main.world, Transform3D())
	for b: Vector2i in city.todo:
		if city.live.has(b): continue
		var d := Mesher.new(); city.ar.begin(d, d); city.ar.sg.tally = {}
		for j: Array in city.todo[b]: city.ar.fr.draw(d, j)
		_write(out, d.v, d.c, d.ix, Transform3D())
	out.close(); get_tree().quit()


func _dump(out: FileAccess, n: Node, xf: Transform3D) -> void:
	for c in n.get_children():
		var at := xf * (c as Node3D).transform if c is Node3D else xf
		if c is MeshInstance3D and c.mesh is ArrayMesh and c.visibility_range_begin <= 0.0:
			for s in (c.mesh as ArrayMesh).get_surface_count():
				var a: Array = c.mesh.surface_get_arrays(s)
				if a[Mesh.ARRAY_COLOR] != null and a[Mesh.ARRAY_INDEX] != null: _write(out, a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_COLOR], a[Mesh.ARRAY_INDEX], at)
		if not c is MultiMeshInstance3D: _dump(out, c, at)


func _write(out: FileAccess, v: PackedVector3Array, c: PackedColorArray, ix: PackedInt32Array, xf: Transform3D) -> void:
	if v.is_empty() or ix.is_empty() or c.size() != v.size(): return
	var w := PackedVector3Array(); w.resize(v.size())
	for i in v.size(): w[i] = xf * v[i]
	out.store_32(v.size()); out.store_32(ix.size()); out.store_buffer(w.to_byte_array()); out.store_buffer(c.to_byte_array()); out.store_buffer(ix.to_byte_array())
