class_name Wilds
extends Node3D
## The country between the city and Tamarack: an airfield, turbines, big dishes, a farm, an observatory.

var scatter: Scatter
var spin: Array = []
var _tx := Arch.new()


func build(sc: Scatter) -> void:
	scatter = sc; _tx.host = self; _tx.rng.seed = 31
	# every sight is a mesh of its own: how far off a thing shows is measured from its middle
	for sight: Callable in [_airfield, _turbines, _dishes, _farm, _observatory, _diner, _pond, _lantern_island]:
		var m := Mesher.new(); var d := Mesher.new(); _tx.begin(m, d); sight.callv([m, d].slice(0, sight.get_argument_count()))
		add_child(m.node()); _tx.finish(self, 300.0, 950.0); m.solids.append_array(d.solids); add_child(m.body())
		if not d.v.is_empty(): add_child(d.node(false, 450.0))


func _g(x: float, z: float) -> Vector3:
	return Vector3(x, Plan.ground(x, z), z)


func _airfield(m: Mesher, d: Mesher) -> void:
	var c := Vector3(-1850, 4.0, 470); var tar := Mesher.col("6a6480"); var w := Mesher.col("f3f1ea")
	m.box(c + Vector3(0, -.4, 60), Vector3(560, .5, 30), tar); m.box(c + Vector3(-60, -.4, 0), Vector3(16, .48, 100), tar); m.box(c + Vector3(-20, -.4, -45), Vector3(200, .49, 46), tar)
	for i in 18: m.box(c + Vector3(-250 + i * 29.4, .1, 60), Vector3(14, .04, .9), w)
	for s: float in [-1.0, 1.0]:
		for i in 6: m.box(c + Vector3(s * 266, .1, 50 + i * 4), Vector3(16, .04, 1.7), w)
	for i in 3:
		var q := c + Vector3(-90 + i * 46, .1, -88); var k := Mesher.col(["3a7ca5", "d9603a", "e0a03a"][i])
		var last := Vector2(18, 0)
		for a in 9:
			var t := PI * (a + 1) / 9.0; var nx := Vector2(cos(t) * 18, sin(t) * 12)
			m.quad(q + Vector3(last.x, last.y, 17), q + Vector3(last.x, last.y, -17), q + Vector3(nx.x, nx.y, -17), q + Vector3(nx.x, nx.y, 17), Vector3(cos(t - .17), sin(t - .17), 0), k if a % 2 == 0 else k.lightened(.1))
			m.tri(q + Vector3(0, 0, -17), q + Vector3(nx.x, nx.y, -17), q + Vector3(last.x, last.y, -17), Vector3.FORWARD, k.darkened(.2)); m.tri(q + Vector3(0, 0, 16.6), q + Vector3(last.x, last.y, 16.6), q + Vector3(nx.x, nx.y, 16.6), Vector3.BACK, Mesher.col("46415c"))
			last = nx
		m.solids.append([Transform3D(Basis(), q + Vector3(0, 5, 0)), Vector3(34, 10, 34)])
		_plane(m, c + Vector3(-96 + i * 46, .1, -44), i * 26.0 - 20.0, ["d9483b", "f2b632", "2f8f8a"][i])
	_tx.sg.plain("COBB FIELD", "racing-sans-one", c + Vector3(-44, 13.6, -70.6), 0, 4.2, "fff3dc", "26202f", 0.0, .3, "c8321f")
	m.box(c + Vector3(70, 0, -80), Vector3(10, 24, 10), Mesher.col("f1e4c8"), 0, .3, Color(0, 0, 0, 0), true); m.prism(c + Vector3(70, 24, -80), Mesher.ngon(8, 8.5), 5, Mesher.col("8fd3e0", Mesher.GLASS), -1, 0, w, 1.15); m.prism(c + Vector3(70, 29, -80), Mesher.ngon(8, 10.4), 1.2, Mesher.col("d9483b")); m.solids.append([Transform3D(Basis(), c + Vector3(70, 27, -80)), Vector3(15, 6, 15)])
	d.beam(c + Vector3(140, 0, 20), c + Vector3(140, 7, 20), .3, w); d.beam(c + Vector3(140, 6.6, 20), c + Vector3(145, 6.0, 21), 1.2, Mesher.col("f2703a"))


## Small propeller plane.
func _plane(m: Mesher, p: Vector3, yaw: float, k: String) -> void:
	var t := Mesher.new(); var c := Mesher.col(k); var w := Mesher.col("f7f1e0")
	t.lathe(Vector3.ZERO, Mesher.ngon(8, .75, PI / 8), [[-3.6, .75, 0.0], [-2.4, 1.0, 0.0], [.6, .95, 0.0], [4.2, .28, 0.0]], c)
	var body := t.mesh(); t = Mesher.new()
	t.add(body, Transform3D(Basis(Vector3.RIGHT, PI * .5), Vector3(0, 1.7, 0)))
	t.box(Vector3(0, 2.4, -.9), Vector3(11, .22, 1.7), w); t.box(Vector3(0, 1.9, 4.0), Vector3(3.6, .16, .9), w); t.box(Vector3(0, 1.9, 4.1), Vector3(.18, 1.7, 1.0), c); t.box(Vector3(0, 2.1, -.6), Vector3(1.1, .8, 1.8), Mesher.col("8fd3e0", Mesher.GLASS))
	t.box(Vector3(0, .8, -3.8), Vector3(.24, 1.9, .1), Mesher.col("3b3550")); t.prism(Vector3(0, 1.55, -3.75), Mesher.ngon(6, .25), .4, w)
	for s: float in [-1.0, 1.0]: t.beam(Vector3(s * .4, 1.2, -1.4), Vector3(s * 1.1, .4, -1.4), .14, w); t.box(Vector3(s * 1.15, 0, -1.4), Vector3(.24, .7, .7), Mesher.col("3b3550"))
	t.solids.clear(); m.add(t.mesh(), Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p)); m.solids.append([Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p + Vector3(0, 1.5, 0)), Vector3(9, 2.6, 7)])


func _turbines(m: Mesher) -> void:
	for i in 9:
		var p := _g(-2080 + i * 84, -560 - (i % 3) * 110 + i * 14); var w := Mesher.col("f3f1ea")
		m.prism(p - Vector3(0, 3, 0), Mesher.ngon(8, 2.2), 61, w, -1, 0, w, .5, true); m.box(p + Vector3(0, 57, 0), Vector3(3, 3, 7), w)
		var n := Node3D.new(); add_child(n); n.position = p + Vector3(0, 58.6, 4.2); n.rotation.z = i; var r := Mesher.new(); r.prism(Vector3(0, -.6, 0), Mesher.ngon(6, 1.4), 1.2, w)
		for b in 3:
			var a := b * TAU / 3; r.beam(Vector3.ZERO, Vector3(cos(a), sin(a), 0) * 13, 1.7, w); r.beam(Vector3(cos(a), sin(a), 0) * 13, Vector3(cos(a), sin(a), 0) * 27, 1.0, w); r.beam(Vector3(cos(a), sin(a), 0) * 27, Vector3(cos(a), sin(a), 0) * 30, 1.0, Mesher.col("d9483b"))
		n.add_child(r.node()); spin.append([n, Vector3.BACK, .7 + (i % 3) * .12])


func _dishes(m: Mesher) -> void:
	for i in 5:
		var a := i * TAU / 5; var p := _g(-2900 + cos(a) * 95, -520 + sin(a) * 95); var w := Mesher.col("eef2ee")
		if i == 0: p = _g(-2900, -520)
		var s := 1.7 if i == 0 else 1.0; var t := Mesher.new()
		t.lathe(Vector3.ZERO, Mesher.ngon(16, 15 * s), [[0.0, .12, 0.0], [1.5 * s, .45, 0.0], [4.2 * s, .8, 0.0], [7.5 * s, 1.0, 0.0]], w, -1, 0, Mesher.col("b8c8cc"))
		for l in 3: t.beam(Vector3(cos(l * TAU / 3), .46, sin(l * TAU / 3)) * 14 * s, Vector3(0, 15 * s, 0), .4, Mesher.col("3b3550"))
		t.box(Vector3(0, 14 * s, 0), Vector3(2, 2.4, 2), Mesher.col("d9483b"))
		m.add(t.mesh(), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(38)).rotated(Vector3.UP, .6), p + Vector3(0, 15 * s, 0)))
		m.prism(p, Mesher.ngon(6, 5 * s, 0), 15 * s, Mesher.col("8fa4ac"), -1, 0, w, .45, true)
	m.box(_g(-2830, -430), Vector3(26, 7, 14), Mesher.col("d8c890"), 5, .3, Mesher.col("77708c"), true); _tx.sg.landmark(Transform3D(Basis(), _g(-2830, -430) + Vector3(0, 7.6, 7.2)), 25, 3.6, "The Big Ear", "eye", "channel", ["1a2440", "9af0e0", "0f1426", "ffb03a"], "audiowide", ""); _tx.sg.plain("QUIET PLEASE. WE ARE LISTENING.", "special-elite", _g(-2830, -430) + Vector3(0, 1.0, 7.03), 0, .5, "4a3a1f", "d8c890", 22.0)


func _farm(m: Mesher, d: Mesher) -> void:
	var c := Vector3(-3650, 6.0, 430); var ks := ["d8b45a", "8fb85f", "c9954a", "a9c46a", "6f9f5a", "e6c878"]
	for i in 5:
		for j in 4:
			if i == 2 and j == 1: continue
			var q := c + Vector3(-210 + i * 96, .0, -150 + j * 92); var k: String = ks[(i * 3 + j * 5) % 6]
			m.box(q, Vector3(88, .12, 84), Mesher.col(k))
			for r in 9: m.box(q + Vector3(0, .1, -38 + r * 9.5), Vector3(86, .5 + .5 * ((i + j) % 2), 3.4), Mesher.col(k).darkened(.12 if r % 2 == 0 else .04))
	var b := c + Vector3(-18, 0, -58); var red := Mesher.col("b03a34")
	m.box(b, Vector3(18, 9, 28), red, -1, 0, Color(0, 0, 0, 0), true); m.gable(b + Vector3(0, 9, 0), Vector3(20, 7, 30), Mesher.col("e9e4d6"), red, false); d.box(b + Vector3(0, 0, 14.05), Vector3(7, 6.5, .12), Mesher.col("f7f1e0")); d.beam(b + Vector3(-3.4, .2, 14.2), b + Vector3(3.4, 6.3, 14.2), .4, red); d.beam(b + Vector3(3.4, .2, 14.2), b + Vector3(-3.4, 6.3, 14.2), .4, red)
	for i in 2: m.prism(b + Vector3(17 + i * 9, 0, -6), Mesher.ngon(12, 4), 18 - i * 5, Mesher.col("d9dde0"), -1, 0, Color(0, 0, 0, 0), 1.0, true); m.lathe(b + Vector3(17 + i * 9, 18 - i * 5, -6), Mesher.ngon(12, 4), [[0.0, 1.0, 0.0], [2.0, .8, 0.0], [3.2, .2, 0.0]], Mesher.col("8fa4ac"))
	m.box(b + Vector3(-28, 0, 8), Vector3(13, 6.5, 10), Mesher.col("fbf4e4"), 3, .2, Mesher.col("5b5470"), true); m.gable(b + Vector3(-28, 6.5, 8), Vector3(14, 4, 11), Mesher.col("5b5470"), Mesher.col("fbf4e4"))
	_tx.sg.far.line("MARROW FARM", "rye", Transform3D(Basis(), b + Vector3(0, 10.2, 14.12)), 1.35, Glyphs.Coat.new("fff3dc", "3a1210", .04, "3a1210", "worn", .8), "arc", .7)
	for i in 12: d.prism(c + Vector3(-90 + (i * 37) % 170, .4, 10 + (i * 53) % 60), Mesher.ngon(8, 1.3), 1.5, Mesher.col("e6c878"))


func _observatory(m: Mesher) -> void:
	var p := Vector3(-4150, 165, -760); var w := Mesher.col("f1ead8")
	m.prism(p, Mesher.ngon(16, 24), 7, w, 3, .2, Mesher.col("cfc6b8", Mesher.PAVE), 1.0, true); m.prism(p + Vector3(0, 7, 0), Mesher.ngon(16, 14), 6, w, -1, 0, w, 1.0, true)
	m.lathe(p + Vector3(0, 13, 0), Mesher.ngon(16, 13.6), [[0.0, 1.0, 0.0], [5.0, .93, 0.0], [9.5, .68, 0.0], [12.0, .34, 0.0], [12.8, .08, 0.0]], Mesher.col("3f8f7a")); m.box(p + Vector3(0, 13, 6.5), Vector3(4.4, 11.4, 10), Mesher.col("2b2540")); m.beam(p + Vector3(0, 18, 4), p + Vector3(0, 27, 15), 3.0, w); m.beam(p + Vector3(0, 27, 15), p + Vector3(0, 28.4, 16.8), 3.6, Mesher.col("f0bb45"))
	_tx.sg.far.line("CASSIDY OBSERVATORY", "limelight", Transform3D(Basis(), p + Vector3(0, 7.4, 24.0)), 2.0, Glyphs.Coat.new("ffe07a", "26304f", .05, "7a4a1f", "", 1.0, .25), "wrap", 24.0)


func _diner(m: Mesher, d: Mesher) -> void:
	var p := Vector3(-3000, .0, 80); m.box(p + Vector3(0, 0, -4), Vector3(74, .08, 44), Mesher.col("6a6480"))
	m.box(p + Vector3(12, 0, 6), Vector3(24, 4.6, 9), Mesher.col("d9dde0"), -1, 0, Mesher.col("c8402f"), true); m.box(p + Vector3(12, 1.4, 6), Vector3(24.1, 1.8, 9.1), Mesher.col("8fd3e0", Mesher.GLASS)); m.box(p + Vector3(12, 3.6, 6), Vector3(24.3, .5, 9.3), Mesher.col("d9483b"))
	_tx.sg.roof("Halfway Diner", "cup", p + Vector3(12, 4.6, 3), 180, 20, 3.0); _tx.sg.blade("PIE", "loaf", p + Vector3(24.6, 7.0, 1.6), Vector3.FORWARD, 6.4); m.prism(p + Vector3(24.6, 0, 1.3), Mesher.ngon(6, .22), 9.6, Mesher.col("3b3550"))
	m.box(p + Vector3(-20, 5, -4), Vector3(22, 1, 12), Mesher.col("f2b632")); m.under(p + Vector3(-20, 5, -4), Vector2(22, 12), Mesher.col("c98a2a"))
	for s: float in [-1.0, 1.0]: m.box(p + Vector3(-20 + s * 8, 0, -4), Vector3(.7, 5, .7), Mesher.col("f7eeda")); m.box(p + Vector3(-20 + s * 4, 0, -4), Vector3(1.0, 1.9, .7), Mesher.col("d9483b"), -1, 0, Color(0, 0, 0, 0), true)
	_tx.sg.landmark(Transform3D(Basis(Vector3.UP, PI), p + Vector3(-20, 6.2, -10.02)), 21, 2.2, "Last Gas for a While", "car", "checker", ["c8321f", "fff3dc", "26202f", "ffd35c"], "racing-sans-one", ""); d.put("taxi", p + Vector3(-1, .08, -6), 80); d.put("van", p + Vector3(28, .08, -5), 100)


func _pond(m: Mesher, d: Mesher) -> void:
	for i in 5:
		var a := 2.2 + i * .42; var p := _g(-4650 + cos(a) * 178, 330 + sin(a) * 132); m.gable(p + Vector3(0, .05, 0), Vector3(3.4, 2.4, 4.4), Mesher.col(["e87f3a", "3a7ca5", "f2b632", "5f8f4a", "c23b5a"][i]), Mesher.col("46344a"), false)
		scatter.add("pine_a", p + Vector3(6, -.2, 3), i * 60, 1.5)
	var q := _g(-4650, 470); m.box(q + Vector3(0, 0, 6), Vector3(9, 4.4, 7), Mesher.col("8f5a3a"), 3, .1, Mesher.col("4f6f7a"), true); m.gable(q + Vector3(0, 4.4, 6), Vector3(10, 3, 8), Mesher.col("4f6f7a"), Mesher.col("8f5a3a")); _tx.sg.landmark(Transform3D(Basis(Vector3.UP, PI), q + Vector3(0, 3.7, 2.45)), 6.4, 1.5, "Loon Pond Bait", "fish", "wood", ["8f5a34", "fff0c8", "3a2218", "f2b632"], "trade-winds", "")
	for i in 8: m.box(Vector3(-4650, -1.2, 455 - i * 2.4), Vector3(2.6, .2, 2.1), Mesher.col("a8683f"))
	d.put("boat", Vector3(-4644, Plan.SEA - .05, 420), 30)


func _lantern_island(m: Mesher, d: Mesher) -> void:
	for q: Array in Plan.ISLES:
		m.prism(Vector3(q[0], -7, q[1]), Mesher.ngon(14, q[2]), 9, Mesher.col("a39a9a"), -1, 0, Mesher.col("8fb85f"), .9); m.prism(Vector3(q[0], -3.2, q[1]), Mesher.ngon(14, q[2] * 1.1), 1.6, Mesher.col("e6d0a0"))
		for i in 9:
			var a := i * 2.4; scatter.add(["pine_a", "pine_b", "tree_a"][i % 3], Vector3(q[0] + cos(a) * q[2] * .6, 1.9, q[1] + sin(a) * q[2] * .6), i * 50, 1.4)
	var p := Vector3(330, 2, 1250)
	for i in 5: m.prism(p + Vector3(0, i * 7, 0), Mesher.ngon(12, 5.4 - i * .55), 7, Mesher.col("d9483b" if i % 2 == 0 else "f7f1e0"), -1, 0, Color(0, 0, 0, 0), .90)
	m.solids.append([Transform3D(Basis(), p + Vector3(0, 18, 0)), Vector3(7, 36, 7)]); m.prism(p + Vector3(0, 35, 0), Mesher.ngon(12, 4.2), .6, Mesher.col("3b3550")); m.prism(p + Vector3(0, 35.6, 0), Mesher.ngon(10, 2.4), 3.4, Mesher.col("ffe7a0", Mesher.GLOW)); m.prism(p + Vector3(0, 39, 0), Mesher.ngon(10, 3.2), 2.8, Mesher.col("d9483b"), -1, 0, Color(0, 0, 0, 0), .05)
	m.box(p + Vector3(12, 0, 4), Vector3(10, 5, 8), Mesher.col("f7f1e0"), 3, .1, Mesher.col("d9483b"), true); m.gable(p + Vector3(12, 5, 4), Vector3(11, 3, 9), Mesher.col("d9483b"), Mesher.col("f7f1e0")); _tx.sg.landmark(Transform3D(Basis(), p + Vector3(12, 4.2, 8.05)), 8.4, 1.6, "Lantern Island", "bulb", "oval", ["26304f", "ffe07a", "141a30", "d9483b"], "oleo-script", "")
	d.put("boat", Vector3(262, Plan.SEA, 1180), 40)


func _process(dt: float) -> void:
	for q: Array in spin: (q[0] as Node3D).rotate_object_local(q[1], dt * q[2])
