extends Node3D
## Development sheets of signs. Args: out.png seed hour what (shops, styles, blades, roofs, ads, murals). Not shipped.
const S := ["plank", "arch", "lightbox", "tiles", "discs", "pennants", "crest", "neon", "marquee", "ribbon", "burst", "arrow", "channel", "wood", "gilt", "awning", "boomerang", "ticket", "oval", "sunset", "cutout", "pop", "painted", "deco", "rail", "checker", "cloud", "panels", "chalk"]
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var w := World.new(); add_child(w); w._light(); w.set_hour(float(a[2]))
	var ar := Arch.new(); ar.rng.seed = 5 + int(a[1]); ar.names._rng.seed = 9 + int(a[1]); ar.host = self
	var m := Mesher.new(); var d := Mesher.new(); ar.begin(m, d); var what := a[3] if a.size() > 3 else "shops"; var cams: Array = []; var g := Signs.wall(Vector3.ZERO, Vector3.BACK)
	match what:
		"shops":
			for r in 5: ar.fronts(d, Vector3(0, r * 7.4, -20), 44, 40, 4.2, "s"); cams.append([Vector3(-11, r * 7.4 + 3.0, 0), 25.0]); cams.append([Vector3(11, r * 7.4 + 3.0, 0), 25.0])
		"styles":
			for i in S.size() * 2:
				var f := Signs.at(g, (i % 5 - 2) * 8.6, 40 - (i / 5) * 3.6); d.slab(f, Vector3(-4.2, -1.1, -.3), Vector3(4.2, 1.1, .0), Mesher.col("8a8494")); ar.sg.shop(f, 8.0, 1.85, ar.names.shop(), S[i / 2])
			for i in 3: cams.append([Vector3(0, 34.6 - i * 14.4, 0), 32.0])
		"blades":
			for i in 14: var t: Array = ar.names.neon(); ar.sg.blade(Names.short(t[0]), t[1], Vector3(-19.5 + i * 3.0, 9, 0), Vector3.RIGHT.rotated(Vector3.UP, PI), 13.0)
			cams.append([Vector3(0, 9, 0), 32.0])
		"roofs":
			for i in 12: ar.sg.roof(ar.names.hotel() if i % 2 == 0 else ar.names.firm(), ["moon", "crown", "star", "key", "gull", "sun", "atom", "bolt", "gem", "plane", "book", "leaf"][i], Vector3(-15 + (i % 3) * 15, 24 - (i / 3) * 8, 0), 0, 13.5)
			cams.append([Vector3(0, 15, 0), 40.0])
		"ads":
			for i in 12: ar.sg.billboard(ar.names.ad(), Vector3(-15 + (i % 3) * 15, 27 - (i / 3) * 9, 0), 0, 13.0, 1.0)
			cams.append([Vector3(0, 17.5, 0), 44.0])
		"murals":
			for i in 6: ar.sg.mural(Signs.at(g, -20 + (i % 3) * 20, 20 - (i / 3) * 18), 18, 15, ar.names.motto(), [["guitar", "note", "vinyl"][i % 3], ["heart", "sun", "eye"][i % 3], ["flower", "gull", "cat"][i % 3]])
			cams.append([Vector3(0, 18, 0), 52.0])
	print(what, " made: ", d.v.size(), " + ", m.v.size(), " points, ", ar.sg.near.v.size() + ar.sg.far.v.size(), " of lettering")
	add_child(d.node()); add_child(m.node()); ar.finish(self, 0.0, 0.0)
	var cam := Camera3D.new(); add_child(cam); cam.far = 600; cam.fov = 40; cam.current = true
	for i in cams.size():
		cam.position = cams[i][0] + Vector3(0, .4, cams[i][1]); cam.look_at(cams[i][0])
		for f in 3: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(a[0].replace(".png", "_%d.png" % i))
	get_tree().quit()
