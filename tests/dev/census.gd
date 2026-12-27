extends Node
## Who draws what: draws and triangles in view by kind of thing, at one busy spot. godot --headless --path . res://tests/dev/census.tscn

func tris(m: Mesh) -> int:
	if m == null: return 0
	var n := 0
	for s in m.get_surface_count(): n += (m.surface_get_array_index_len(s) if m is ArrayMesh and m.surface_get_array_index_len(s) > 0 else m.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size() if not m is ArrayMesh else m.surface_get_array_len(s)) / 3
	return n

func _ready() -> void:
	Game.quiet = true; var main := Main.new(); main.set_meta("bare", true); add_child(main); await main.assemble(func(_p: float) -> void: pass); var h := main.hero; Game.playing = true; Game.s = Game.fresh(); h.suited = true; h.redress(); h.revive()
	for s: Array in [["street", Vector3(110, .1, 44), PI / 2, -.05], ["rooftops", Vector3(66, 60, 180), PI, -.17], ["high", Vector3(44, 180, 44), 0.6, -.45]]:
		h.global_position = s[1]; h.velocity = Vector3.ZERO; h.mode = Hero.FLY if s[1].y > 5.0 else Hero.WALK; main.eye.yaw = s[2]; main.eye.pitch = s[3]; main.eye.snap(); main.world.city.attend(s[1], 330.0)
		for i in 120: h.global_position = s[1]; h.velocity = Vector3.ZERO; await get_tree().process_frame
		var cam := main.eye; var fr := cam.get_frustum(); var out := {}; var todo: Array = [main]
		while not todo.is_empty():
			var n: Node = todo.pop_back(); todo.append_array(n.get_children())
			if not (n is GeometryInstance3D) or not (n as Node3D).is_visible_in_tree(): continue
			var g := n as GeometryInstance3D; var bb := g.global_transform * g.get_aabb(); var d := cam.global_position.distance_to(bb.get_center())
			if (g.visibility_range_end > 0 and d > g.visibility_range_end) or d < g.visibility_range_begin: continue
			var t := 0; var kind := g.get_class()
			if g is MultiMeshInstance3D: t = tris(g.multimesh.mesh) * (g.multimesh.visible_instance_count if g.multimesh.visible_instance_count >= 0 else g.multimesh.instance_count)
			elif g is MeshInstance3D: t = tris(g.mesh)
			var p: Node = n; var chain := []
			while p != main: chain.push_front(p.get_script().get_global_name() if p.get_script() else ""); p = p.get_parent()
			kind = "/".join(chain.filter(func(c: String) -> bool: return c != "")) + ":" + ("multi " if g is MultiMeshInstance3D else "label " if g is Label3D else "") + ("low" if g.visibility_range_begin > 0 else "near" if g.visibility_range_end > 0 else "always")
			if g is MeshInstance3D and g.material_override is ShaderMaterial: kind += " " + (g.material_override as ShaderMaterial).shader.resource_path.get_file().get_basename()
			var seen := true
			for pl in fr: if pl.normal.dot(bb.get_support(-pl.normal)) - pl.d > 0: seen = false; break
			var e: Array = out.get_or_add(kind, [0, 0, 0, 0]); var cast := g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if seen: e[0] += 1; e[1] += t
			if cast and d - bb.size.length() * .5 < 200.0: e[2] += 1; e[3] += t
		print("CENSUS %s, block %s" % [s[0], Plan.block_at(s[1])]); var ks := out.keys(); ks.sort_custom(func(a: String, b: String) -> bool: return out[a][1] > out[b][1])
		for k: String in ks: if out[k][0] + out[k][2] > 0: print("   %-46s in view %4d draws %7d tris | could shade %4d draws %7d tris" % [k, out[k][0], out[k][1], out[k][2], out[k][3]])
	var kinds := {}
	for it: Dictionary in main.world.scatter.items: kinds[it.kind] = int(kinds.get(it.kind, 0)) + 1
	print("PROPS ", ", ".join(kinds.keys().map(func(k: String) -> String: return "%s %d tris x%d" % [k, tris(Mesher.prop(k)), kinds[k]])))
	print("PEOPLE hero %d, crowd %s" % [tris(h.rig.mi.mesh), str(Game.crowd.people.slice(0, 8).map(func(p: Person) -> int: return tris(p.rig.mi.mesh)))]); print("CARS ", Scatter.CARS.map(func(k: String) -> String: return "%s %d" % [k, tris(Mesher.prop(k))]))
	get_tree().quit()
