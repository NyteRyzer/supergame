extends Node3D
## Finds places where the wall you see stands in front of the wall you bump into, or the other way round.
func _ready() -> void:
	Game.quiet = true; var main := Main.new(); main.set_meta("bare", true); add_child(main); await main.assemble(func(_p: float) -> void: pass)
	await get_tree().physics_frame; await get_tree().physics_frame
	var by := {}; var n := 0; var sp := get_world_3d().direct_space_state; var t0 := Time.get_ticks_msec()
	for m: MeshInstance3D in main.world.city.find_children("*", "MeshInstance3D", true, false):
		var bb := m.global_transform * m.get_aabb(); if bb.size.x > 200.0 or bb.size.z > 200.0: continue
		var b := Plan.block_at(bb.get_center()); if not by.has(b): by[b] = []
		by[b].append([m, m.mesh.generate_triangle_mesh()])
	for b: Vector2i in by:
		var c := Plan.block_center(b); var kd := Plan.district(b); if kd in ["river", "park"]: continue
		for s in 4:
			var bs := Basis(Vector3.UP, s * PI * .5); var said := {}
			for k in 23:
				for h: float in [1.0, 1.8, 3.0]:
					var a := c + bs * Vector3(-33.0 + k * 3.0, 0, 37.5); a.y = Plan.CURB + h; var z := a - bs.z * 36.0; var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(a, z, 1)); var pd: float = a.distance_to(hit.position) if not hit.is_empty() else 36.0; var vd := 36.0
					for q: Array in by[b]:
						var inv: Transform3D = (q[0] as MeshInstance3D).global_transform.affine_inverse(); var r: Dictionary = (q[1] as TriangleMesh).intersect_ray(inv * a, (inv.basis * (z - a)).normalized())
						if not r.is_empty(): vd = minf(vd, a.distance_to(q[0].global_transform * (r.position as Vector3)))
					if OS.get_environment("AT") == "%d %d %d" % [b.x, b.y, s]: print("AT x %d h %.1f seen %.1f solid %.1f" % [k * 3 - 33, h, vd, pd])
					var g := pd - vd
					if absf(g) > .45: var key := "%s by %.1f" % ["seen first" if g > 0 else "solid first", snappedf(absf(g), .5)]; said[key] = said.get(key, []) + ["%d@%.0f" % [k * 3 - 33, h]]
			if not said.is_empty(): n += 1; print("WALL %s %s side %d: %s" % [kd, b, s, said])
	print("WALL done, %d sides, %.0f s" % [n, (Time.get_ticks_msec() - t0) / 1000.0]); get_tree().quit()
