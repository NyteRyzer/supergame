class_name Tamarack
extends Node3D
## The lake town out west: one main street, a covered bridge, a sawmill, and a school full of Ravens.

const T := Plan.TOWN
var scatter: Scatter
var _rng := RandomNumberGenerator.new()
var _wheel: Node3D


func build(sc: Scatter) -> void:
	scatter = sc
	_rng.seed = 4417
	var m := Mesher.new(); var d := Mesher.new()
	_roads(m)
	_main_street(m, d)
	_bridge(m)
	_mill(m, d)
	_school(m, d)
	_water_tower(m)
	_houses(m, d)
	_home(m, d)
	_church(m, d)
	add_child(m.node()); add_child(d.node(false, 330.0)); 
	m.solids.append_array(d.solids)
	add_child(m.body())


func _decal(path: String, p: Vector3, yaw: float, size: Vector2, both := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new(); q.size = size
	mi.mesh = q
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = load(path); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; mt.roughness = 1.0; mt.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if both: mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mt
	mi.position = p; mi.rotation_degrees.y = yaw
	mi.visibility_range_end = 500.0
	add_child(mi)
	return mi


func _text(t: String, p: Vector3, yaw: float, size: float, k: String) -> void:
	var l := Label3D.new()
	l.text = t; l.font = load("res://assets/fonts/bangers.woff2"); l.font_size = 96; l.outline_size = 20
	l.pixel_size = size / 96.0; l.modulate = Color(k); l.outline_modulate = Color("26202f"); l.position = p; l.rotation_degrees.y = yaw
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD; l.visibility_range_end = 260.0
	add_child(l)


func _strip(m: Mesher, a: Vector3, b: Vector3, w: float, k: Color, y: float) -> void:
	var dir := (b - a).normalized(); var s := Vector3(-dir.z, 0, dir.x) * w * .5
	a.y = y; b.y = y
	if s.z < 0 or (s.z == 0 and s.x > 0): s = -s
	var p0 := a; var p1 := b
	if absf(dir.x) > .5:
		if dir.x < 0: p0 = b; p1 = a
		m.quad(p0 + s, p1 + s, p1 - s, p0 - s, Vector3.UP, k)
	else:
		if dir.z > 0: p0 = b; p1 = a
		s = Vector3(w * .5, 0, 0)
		m.quad(p0 - s, p0 + s, p1 + s, p1 - s, Vector3.UP, k) if p0.z > p1.z else m.quad(p1 - s, p1 + s, p0 + s, p0 - s, Vector3.UP, k)


func _roads(m: Mesher) -> void:
	var tar := Mesher.col("6a6480"); var walk := Mesher.col("d9cdb6", Mesher.PAVE); var dirt := Mesher.col("c9a677")
	# highway from the city, through town, to the hills
	var x := -940.0
	while x > -5790.0:
		var x2 := x - 60.0
		if not (x < -5400.0 and x2 > -5480.0): _strip(m, Vector3(x, 0, 44), Vector3(x2, 0, 44), 11.0, tar, .05)
		x = x2
	x = -946.0
	while x > -5780.0:
		if x > -5410.0 or x < -5468.0: _strip(m, Vector3(x, 0, 44), Vector3(x - 4.5, 0, 44), .28, Mesher.col("f2c24a"), .08)
		x -= 11.0
	for s: float in [-1.0, 1.0]: _strip(m, T + Vector3(125, 0, s * 7.6), T + Vector3(-140, 0, s * 7.6), 4.2, walk, .07)
	_strip(m, Vector3(-5600, 0, 38), Vector3(-5600, 0, -76), 6.5, dirt, .06)          # Maple Lane, to the lake
	_strip(m, Vector3(-5600, 0, 50), Vector3(-5600, 0, 146), 7.5, tar, .06)
	_strip(m, Vector3(-5730, 0, 114), Vector3(-5505, 0, 114), 6.5, tar, .055)         # Mill Road
	_strip(m, Vector3(-5603, 0, -62), Vector3(-5718, 0, -62), 4.5, dirt, .06)
	_strip(m, Vector3(-5597, 0, -20), Vector3(-5472, 0, -20), 4.5, dirt, .06)
	for i in 28:
		var px := -990.0 - i * 160.0
		for k in 2: scatter.add("lamp", Vector3(px - k * 80, 0, 44 + (7.5 if k == 0 else -7.5)), 0 if k == 0 else 180)
	# road signs
	for s: Array in [[-1080.0, "TAMARACK 3 MI", 52.6, 90.0], [-5300.0, "METRO CITY 3 MI", 35.4, -90.0]]:
		for k: float in [-1.0, 1.0]: m.box(Vector3(s[0], 0, s[2] + k * 2.2), Vector3(.25, 5.4, .25), Mesher.col("8d8794"))
		m.box(Vector3(s[0], 3.6, s[2]), Vector3(.22, 2.2, 7.2), Mesher.col("2f7a5a")); m.box(Vector3(s[0], 3.5, s[2]), Vector3(.16, 2.4, 7.4), Mesher.col("f7f1e0"))
		_text(s[1], Vector3(s[0] + signf(s[3]) * .14, 4.7, s[2]), s[3], 1.05, "fffdf4")


func _main_street(m: Mesher, d: Mesher) -> void:
	var names := [["DINER", "d9483b"], ["HARDWARE", "3a5f9a"], ["BOOKS", "5f8f4a"], ["POST OFFICE", "8f4a33"], ["BAKERY", "e0a03a"], ["RECORDS", "6a4fa0"], ["PHARMACY", "2f8f8a"], ["FEED & TACKLE", "a94f3e"], ["CINEMA", "c23b5a"], ["BARBER", "3a7ca5"]]
	var k := 0
	for s: float in [-1.0, 1.0]:
		var x := 112.0
		while x > -112.0:
			if absf(x - 6) < 14: x -= 22.0; continue      # Maple Lane crosses here
			var w := _rng.randf_range(12.5, 16.0); var h := _rng.randf_range(6.2, 10.5)
			var nm: Array = names[k % names.size()]; k += 1
			var c := T + Vector3(x - w * .5, .07, s * 17.0)
			var brick := Color(["b8604a", "d99a6c", "a94f3e", "e6b98a", "c98a80", "9fb0a0"][_rng.randi() % 6])
			m.box(c, Vector3(w - .3, h, 14), brick, 3, _rng.randf_range(.5, 1), Mesher.col("77708c"), true)
			var f := s * -7.0; var out := Vector3(0, 0, -s)
			d.box(c + Vector3(0, h - .2, f), Vector3(w, 1.3, 1.0), Mesher.col("efe0c2"))
			d.box(c + Vector3(0, 3.5, f - s * .1), Vector3(w - .8, 1.0, .3), Mesher.col(nm[1]))
			var a := c + Vector3(s * (w * .5 - 1.0), .5, f - s * .06); var b := c + Vector3(-s * (w * .5 - 1.0), .5, f - s * .06)
			d.quad(a, b, b + Vector3(0, 2.6, 0), a + Vector3(0, 2.6, 0), out, Mesher.col("8fd3e0", Mesher.GLASS))
			d.box(c + Vector3(0, 0, f - s * .12), Vector3(1.4, 2.9, .2), Mesher.col("5a3a2e"))
			var n := 7; var aw := (w - 1.2) / n
			for t in n:
				var p0 := c + Vector3(-w * .5 + .6 + t * aw, 0, f)
				var kk := Mesher.col(nm[1]) if t % 2 == 0 else Mesher.col("f7eeda")
				var hi0 := p0 + Vector3(0, 3.4, 0); var lo0 := p0 + Vector3(0, 2.6, -s * 1.7); var ex := Vector3(aw, 0, 0)
				if s < 0: d.quad(lo0, lo0 + ex, hi0 + ex, hi0, Vector3(0, .8, .5).normalized(), kk)
				else: d.quad(lo0 + ex, lo0, hi0, hi0 + ex, Vector3(0, .8, -.5).normalized(), kk)
			_text(nm[0], c + Vector3(0, 4.0, f - s * .3), 0 if s < 0 else 180, .85, "fff3dc")
			x -= w
		# lamp posts carry the banners
		for i in 9:
			var lx := 104.0 - i * 26.0
			if absf(lx) < 8: continue
			scatter.add("lamp", T + Vector3(lx, .07, s * 6.0), 180 if s < 0 else 0, .92)
			_decal("res://assets/textures/raven_banner.png", T + Vector3(lx - .62, 3.9, s * 6.0), 90, Vector2(.85, 2.1), true).rotation_degrees.y = 0
			scatter.add(["maple_a", "maple_b", "maple_c"][i % 3], T + Vector3(lx - 12, .07, s * 7.4), i * 47, .72)
		scatter.add("bench", T + Vector3(40, .07, s * 8.6), 0 if s < 0 else 180); scatter.add("bench", T + Vector3(-62, .07, s * 8.6), 0 if s < 0 else 180)
		scatter.add("hydrant", T + Vector3(24, .07, s * 6.3)); scatter.add("mailbox", T + Vector3(-30, .07, s * 6.6), 0 if s > 0 else 180)
	# bus shelter
	var bp: Vector3 = Plan.PLACES.bus_town.pos
	m.box(bp + Vector3(0, 2.5, 1.0), Vector3(5, .2, 2.2), Mesher.col("2f8f8a")); m.box(bp + Vector3(0, 0, 2.0), Vector3(5, 2.5, .15), Mesher.col("8fd3e0", Mesher.GLASS))
	for s: float in [-1.0, 1.0]: m.box(bp + Vector3(s * 2.4, 0, 1.0), Vector3(.15, 2.5, .15), Mesher.col("3b3550"))
	_text("BUS TO METRO CITY", bp + Vector3(0, 2.95, -.1), 180, .5, "fff3c0")


func _bridge(m: Mesher) -> void:
	var c := Vector3(-5438, 0, 44); var red := Mesher.col("b03a34"); var beam := Mesher.col("6b4634")
	m.box(c + Vector3(0, -.35, 0), Vector3(78, .42, 10), beam, -1, 0, Mesher.col("a8683f"))
	for s: float in [-1.0, 1.0]:
		m.box(c + Vector3(0, .05, s * 5), Vector3(76, 1.3, .4), red, -1, 0, Color(0, 0, 0, 0), true)
		m.box(c + Vector3(0, 4.4, s * 5), Vector3(76, 1.2, .4), red)
		for i in 13: m.box(c + Vector3(-37.6 + i * 6.27, .05, s * 5), Vector3(.7, 5.4, .7), beam)
		m.box(c + Vector3(s * 38, 4.6, 0), Vector3(.5, 1.2, 10.4), red)
		for k in 3: m.box(c + Vector3(-18 + k * 18, -7, s * 3.4), Vector3(1.6, 6.8, 1.6), Mesher.col("8d8794"))
	m.gable(c + Vector3(0, 5.6, 0), Vector3(78, 3.4, 12), Mesher.col("5b5470"), red)
	m.solids.append([Transform3D(Basis(), c + Vector3(0, 7, 0)), Vector3(78, 2.4, 11)])
	m.quad(c + Vector3(-39, 5.6, -6), c + Vector3(39, 5.6, -6), c + Vector3(39, 5.6, 6), c + Vector3(-39, 5.6, 6), Vector3.DOWN, beam)
	for s: float in [-1.0, 1.0]: _decal("res://assets/textures/raven_crest.png", c + Vector3(s * 39.08, 7.0, 0), s * 90.0, Vector2(2.2, 2.2))
	_text("WELCOME TO TAMARACK", c + Vector3(38.35, 5.2, 0), 90, .95, "fff3dc")
	_text("COME BACK SOON", c + Vector3(-38.35, 5.2, 0), -90, .95, "fff3dc")


func _mill(m: Mesher, d: Mesher) -> void:
	var c := Vector3(-5470, 0, -4); var wood := Mesher.col("a8683f")
	m.box(c, Vector3(17, 8, 22), wood, -1, 0, Mesher.col("5b5470"), true)
	m.gable(c + Vector3(0, 8, 0), Vector3(18.4, 6, 23), Mesher.col("8f3b34"), wood, false)
	for i in 9: d.box(c + Vector3(-8.5 + i * 2.12, 0, 11.03), Vector3(.12, 8, .06), Mesher.col("7a4a2e"))
	for i in 3: d.box(c + Vector3(8.56, 2.4, -7 + i * 6.5), Vector3(.1, 2.2, 1.8), Mesher.col("8fd3e0", Mesher.GLASS)); 
	d.box(c + Vector3(0, 0, 11.1), Vector3(5, 5, .1), Mesher.col("7a4a2e"))
	_text("TAMARACK SAWMILL", c + Vector3(0, 6.6, 11.2), 0, 1.1, "fff3dc")
	_wheel = Mesher.prop_node("millwheel"); _wheel.position = Vector3(-5459.4, 1.3, -4); _wheel.rotation_degrees.y = 90; add_child(_wheel)
	for i in 3:
		for k in 4 - i: m.prism(c + Vector3(-15 + k * 1.3 + i * .65, .6 + i * 1.1, 4), Mesher.ngon(8, .6), .1, wood)
		for k in 4 - i: m.box(c + Vector3(-15 + k * 1.3 + i * .65, i * 1.15, 0), Vector3(1.15, 1.1, 9), Mesher.col("9a6a3f"), -1, 0, Mesher.col("c98a5a"), true)


func _school(m: Mesher, d: Mesher) -> void:
	var c := Vector3(-5600, 0, 172); var k := Mesher.col("b8604a"); var cream := Mesher.col("efe0c2")
	m.box(c, Vector3(76, 9, 24), k, 3, .85, Mesher.col("77708c"), true)
	m.box(c + Vector3(0, 0, -11), Vector3(20, 13, 8), cream, 0, .2, Mesher.col("77708c"), true)
	m.gable(c + Vector3(0, 13, -11), Vector3(20.6, 4, 9), Mesher.col("4a4460"), cream, false)
	m.box(c + Vector3(24, 0, 24), Vector3(30, 12, 26), Mesher.col("d99a6c"), 4, .2, Mesher.col("77708c"), true)
	d.box(c + Vector3(0, .1, -15.05), Vector3(5, 3.6, .2), Mesher.col("8fd3e0", Mesher.GLASS))
	for i in 3: d.box(c + Vector3(0, 0, -15.4 - i * .5), Vector3(9, .45 - i * .15, .6), Mesher.col("cfc6b8"))
	_text("TAMARACK HIGH", c + Vector3(0, 5.4, -15.2), 180, 1.5, "fff3dc")
	_decal("res://assets/textures/raven_crest.png", c + Vector3(0, 9.6, -15.2), 180, Vector2(5.4, 5.4))
	# the bronze raven out front
	m.prism(Vector3(-5600, 0, 143), Mesher.ngon(8, 2.0), 1.5, Mesher.col("cfc6b8"), -1, 0, Color(0, 0, 0, 0), .8, true)
	var r := Mesher.prop_node("raven"); r.scale = Vector3.ONE * 1.9; r.position = Vector3(-5600, 1.5, 143); add_child(r)
	_text("HOME OF THE RAVENS", Vector3(-5600, .8, 141.2), 180, .55, "ffd35c")
	# football field
	var f := Vector3(-5698, 0, 190)
	m.box(f + Vector3(0, .0, 0), Vector3(44, .07, 76), Mesher.col("5f9a4a"))
	for i in 11: m.box(f + Vector3(0, .03, -35 + i * 7), Vector3(42, .06, .3), Mesher.col("f7f1e0"))
	for s: float in [-1.0, 1.0]:
		m.box(f + Vector3(0, 0, s * 37), Vector3(.3, 3, .3), Mesher.col("f2b632")); m.box(f + Vector3(0, 3, s * 37), Vector3(6, .3, .3), Mesher.col("f2b632"))
		for g: float in [-3.0, 3.0]: m.box(f + Vector3(g, 3, s * 37), Vector3(.25, 6, .25), Mesher.col("f2b632"))
	for i in 5: m.box(f + Vector3(-25 - i * 1.4, 0, 0), Vector3(1.4, .6 + i * .6, 40), Mesher.col("8d8794" if i % 2 == 0 else "c8502f"), -1, 0, Color(0, 0, 0, 0), true)
	_decal("res://assets/textures/raven_crest.png", f + Vector3(0, .12, 0), 0, Vector2(13, 13)).rotation_degrees = Vector3(-90, 0, 0)


func _water_tower(m: Mesher) -> void:
	var c := Vector3(-5522, 0, 140); var k := Mesher.col("e9e4d6"); var leg := Mesher.col("8d8794")
	for i in 6:
		var a := i * TAU / 6
		m.prism(c + Vector3(cos(a) * 6, 0, sin(a) * 6), Mesher.ngon(6, .45), 22, leg)
	for y: float in [7.0, 14.5]: m.prism(c + Vector3(0, y, 0), Mesher.ngon(6, 6.2), .35, leg)
	m.prism(c, Mesher.ngon(8, 1.1), 22, leg, -1, 0, Color(0, 0, 0, 0), 1.0, true)
	m.prism(c + Vector3(0, 21, 0), Mesher.ngon(16, 8.6), 1.0, Mesher.col("c8502f"))
	m.prism(c + Vector3(0, 22, 0), Mesher.ngon(16, 7.6), 9, k, -1, 0, Color(0, 0, 0, 0), 1.0, true)
	m.prism(c + Vector3(0, 31, 0), Mesher.ngon(16, 8.2), 4.5, Mesher.col("c8502f"), -1, 0, Mesher.col("c8502f"), .08)
	m.solids.append([Transform3D(Basis(), c + Vector3(0, 31.5, 0)), Vector3(12, 3, 12)])
	for i in 4:
		var yaw := i * 90.0 + 11.25; var bs := Basis(Vector3.UP, deg_to_rad(yaw))
		_decal("res://assets/textures/raven_crest.png", c + Vector3(0, 27.2, 0) + bs * Vector3(0, 0, 7.75), yaw, Vector2(6.2, 6.2))
		_text("TAMARACK", c + Vector3(0, 23.2, 0) + bs * Vector3(0, 0, 7.8), yaw, 1.4, "c8502f")


func _cottage(m: Mesher, d: Mesher, p: Vector3, yaw: float, k: String, roof: String) -> void:
	# yaw is a quarter turn, so boxes stay axis aligned
	var q := int(round(yaw / 90.0)) % 4; var bs := Basis(Vector3.UP, q * PI * .5)
	var ax := func(v: Vector3) -> Vector3: return v if q % 2 == 0 else Vector3(v.z, v.y, v.x)
	var w := 11.0; var dd := 9.0; var h := 6.2; var wall := Mesher.col(k)
	m.box(p, ax.call(Vector3(w, h, dd)), wall, 3, .2, Mesher.col(roof), true)
	m.gable(p + Vector3(0, h, 0), ax.call(Vector3(w + 1, 4, dd + 1.4)), Mesher.col(roof), wall, q % 2 == 0)
	var trim := Mesher.col("fbf4e4")
	d.box(p + bs * Vector3(0, 3.0, dd * .5 + 1.3), ax.call(Vector3(w, .25, 2.8)), Mesher.col(roof)); d.box(p + bs * Vector3(0, 0, dd * .5 + 1.3), ax.call(Vector3(w, .3, 2.8)), Mesher.col("c9a677"))
	for i in 4: d.box(p + bs * Vector3(-w * .5 + .3 + i * (w - .6) / 3, .3, dd * .5 + 2.5), ax.call(Vector3(.22, 2.8, .22)), trim)
	d.box(p + bs * Vector3(0, .3, dd * .5 + .05), ax.call(Vector3(1.2, 2.4, .12)), Mesher.col("8f2f2f"))
	m.box(p + bs * Vector3(w * .3, h, -1.5), Vector3(1.1, 5.0, 1.1), Mesher.col("a94f3e", Mesher.BRICK))


func _houses(m: Mesher, d: Mesher) -> void:
	var ks := ["f1e4c8", "9fc0b8", "e6b98a", "d8d0e0", "f0d27a", "c98a80", "b8cfa0"]; var rs := ["5b5470", "8f3b34", "4f6f7a", "6b4634"]
	var i := 0
	for z: float in [6.0, -22.0, -46.0]:
		for s: float in [-1.0, 1.0]:
			_cottage(m, d, Vector3(-5600 + s * 17, 0, z), 90.0 if s < 0 else 270.0, ks[i % 7], rs[i % 4]); i += 1
			scatter.add(["maple_a", "maple_b", "maple_c"][i % 3], Vector3(-5600 + s * 9, 0, z + 11), i * 61, 1.1)
	for x: float in [-5720.0, -5698.0, -5676.0, -5652.0, -5568.0, -5546.0]:
		_cottage(m, d, Vector3(x, 0, 96), 0, ks[i % 7], rs[i % 4]); i += 1
		scatter.add(["maple_b", "maple_c", "pine_a"][i % 3], Vector3(x + 9.5, 0, 101), i * 61, 1.0)


## Ma and Pa's: the boathouse and repair shop at the end of the lane.
func _home(m: Mesher, d: Mesher) -> void:
	var c := Vector3(-5692, 0, -75.5); var wall := Mesher.col("5f8f9a"); var trim := Mesher.col("fbf4e4")
	m.box(c, Vector3(15, 6.4, 11), wall, 3, .2, Mesher.col("8f3b34"), true)
	m.gable(c + Vector3(0, 6.4, 0), Vector3(16.4, 5, 12.6), Mesher.col("8f3b34"), wall)
	m.box(c + Vector3(-4.5, 6.4, 0), Vector3(1.4, 6.4, 1.4), Mesher.col("a94f3e", Mesher.BRICK))
	d.box(c + Vector3(0, 3.1, 7.2), Vector3(15.4, .28, 3.4), Mesher.col("8f3b34")); d.box(c + Vector3(0, 0, 7.2), Vector3(15.4, .3, 3.4), Mesher.col("c9a677"))
	for i in 5: d.box(c + Vector3(-7.4 + i * 3.7, .3, 8.7), Vector3(.24, 2.9, .24), trim)
	d.box(c + Vector3(0, .3, 5.55), Vector3(1.3, 2.4, .12), Mesher.col("f2b632")); d.put("bench", c + Vector3(4, .3, 6.6), 180)
	# repair shop beside it, big doors open
	var g := c + Vector3(16, 0, 1)
	m.box(g, Vector3(12, 5.6, 10), Mesher.col("b03a34"), -1, 0, Mesher.col("5b5470"), true)
	m.gable(g + Vector3(0, 5.6, 0), Vector3(12.6, 3.6, 11), Mesher.col("5b5470"), Mesher.col("b03a34"), false)
	d.box(g + Vector3(0, .05, 5.02), Vector3(7, 4.2, .1), Mesher.col("46344a"))
	for s: float in [-1.0, 1.0]: d.box(g + Vector3(s * 5.2, .05, 5.9), Vector3(.2, 4.2, 1.8), Mesher.col("f7f1e0"))
	_text("ENGINES & OARS", g + Vector3(0, 5.0, 5.2), 0, .85, "fff3dc")
	d.put("boat", g + Vector3(-1.4, .1, 8.6), 74)
	# dock into the lake
	for i in 12: m.box(c + Vector3(3, .1, -7 - i * 2.4), Vector3(2.8, .2, 2.2), Mesher.col("a8683f"))
	for i in 6:
		for s: float in [-1.0, 1.0]: m.box(c + Vector3(3 + s * 1.4, -5, -8 - i * 4.8), Vector3(.28, 5.9, .28), Mesher.col("6b4634"))
	var b := Mesher.prop_node("boat"); b.position = Vector3(-5685.6, Plan.SEA - .05, -106); add_child(b); b.name = "Boat"
	for i in 6: scatter.add(["maple_a", "pine_a", "maple_b"][i % 3], c + Vector3(-16 - (i % 2) * 6, 0, 14 - i * 5), i * 71, 1.25)
	scatter.add("mailbox", Vector3(-5683, 0, -60), 180); scatter.add("barrel", g + Vector3(-7.5, 0, 6)); scatter.add("crate", g + Vector3(8, 0, 5), 20)


func _church(m: Mesher, d: Mesher) -> void:
	var c := Vector3(-5498, 0, 84); var w := Mesher.col("fbf4e4")
	m.box(c, Vector3(11, 7, 20), w, 3, .1, Mesher.col("4a4460"), true); m.gable(c + Vector3(0, 7, 0), Vector3(12, 6, 21), Mesher.col("4a4460"), w, false)
	m.box(c + Vector3(0, 0, -11), Vector3(5, 15, 5), w, -1, 0, w, true); m.prism(c + Vector3(0, 15, -11), Mesher.ngon(4, 3.8, PI / 4), 9, Mesher.col("4a4460"), -1, 0, w, .02)
	d.box(c + Vector3(0, 9.6, -13.55), Vector3(2.4, 2.4, .1), Mesher.col("fffaf0", Mesher.GLOW)); d.box(c + Vector3(0, 0, -13.55), Vector3(2, 3.4, .1), Mesher.col("7a5236"))


func _process(dt: float) -> void:
	if _wheel: _wheel.rotate_object_local(Vector3.BACK, dt * .5)
