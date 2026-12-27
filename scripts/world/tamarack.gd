class_name Tamarack
extends Node3D
## The lake town out west: one main street, a covered bridge, a sawmill, and a school full of Ravens.

const T := Plan.TOWN
var scatter: Scatter
var ar := Arch.new()
var _rng := RandomNumberGenerator.new()
var _wheel: Node3D


## Main Street, shop by shop: trade, name, kind of sign.
const STREET := [["diner", "The Perch", "marquee"], ["hardware", "Tenpenny Hardware", "wood"], ["books", "The Dog-Ear", "oval"], ["stationery", "Tamarack Post Office", "plank"], ["bakery", "Rise & Pine", "ribbon"], ["records", "Loon Records", "discs"], ["pharmacy", "Lakeside Drugs", "arch"], ["fish", "Feed & Tackle", "cutout"],
	["arcade", "The Birch Picture House", "marquee"], ["barber", "The Clip Joint", "crest"], ["icecream", "Two Scoops Short", "sunset"], ["hats", "Mabel's Hats", "gilt"], ["garage", "Olsen & Daughter", "arrow"], ["cafe", "Early Bird Coffee", "burst"], ["antiques", "Attic Overflow", "ticket"], ["toys", "Marbles, Mostly", "tiles"],
	["florist", "Petal to the Metal", "awning"], ["tailor", "Sew What", "pennants"], ["pub", "The Tin Canoe", "wood"], ["optician", "Clear Lake Opticians", "boomerang"], ["pets", "Feather & Fin", "painted"], ["candy", "The Sugar Shack", "cloud"], ["laundry", "Suds on Second", "lightbox"], ["shoes", "Bootstraps", "deco"],
	["music", "Pickin' Parlor", "rail"], ["pizza", "Slice of Lake", "pop"], ["camera", "Say Cheese", "checker"], ["office", "Tamarack Savings", "channel"], ["bikes", "Spokes Folks", "neon"], ["cheese", "Curd Is the Word", "panels"]]


func build(sc: Scatter) -> void:
	scatter = sc
	_rng.seed = 4417
	var m := Mesher.new(); var d := Mesher.new(); ar.host = self; ar.rng.seed = 90210; ar.begin(m, d)
	_roads(m)
	_main_street(m, d)
	_bridge(m)
	_mill(m, d)
	_school(m, d)
	_water_tower(m)
	_houses(m, d)
	_home(m, d)
	_church(m, d)
	add_child(m.node()); add_child(d.node(false, 330.0)); ar.finish(self, 260.0, 900.0)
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
	for r: Array in [[-1080.0, "Tamarack", "3 MILES", 52.6, 90.0], [-5300.0, "Metro City", "3 MILES", 35.4, -90.0]]:
		for k: float in [-1.0, 1.0]: m.box(Vector3(r[0], 0, r[3] + k * 2.2), Vector3(.25, 5.4, .25), Mesher.col("8d8794"))
		var g := Transform3D(Basis(Vector3.UP, deg_to_rad(r[4])), Vector3(r[0], 4.7, r[3])); var o := Signs.shape("round", 7.6, 2.9); m.plate(g, o, -.1, .1, Mesher.col("f7f1e0"), Mesher.col("8d8794"), true); m.plate(g, Signs.shape("round", 7.3, 2.6), .09, .13, Mesher.col("2f7a5a", Mesher.LIT), Mesher.col("2f7a5a"))
		ar.sg.centre(ar.sg.far, r[1], "staatliches", Signs.at(g, .5, .38, .15), 1.15, Glyphs.Coat.new("fffdf4", "2f7a5a", .0, "", "", .9)); ar.sg.centre(ar.sg.far, r[2], "staatliches", Signs.at(g, .5, -.72, .15), .58, Glyphs.Coat.new("fffdf4", "2f7a5a", .0, "", "", .9)); ar.sg.far.icon("arrow", Signs.at(g, -2.9, 0, .15, PI * .5), 1.1, Glyphs.Coat.new("ffd35c", "2f7a5a", .0, "", "", .9))
		if r[0] > -2000.0: ar.finish(self, 260.0, 900.0); ar.begin(m, ar.sg.d)      # four kilometres from everything else: not in one mesh with it
	# and the painted board everybody photographs
	var b := Transform3D(Basis(Vector3.UP, PI * .5), Vector3(-5385, 0, 56.5)); var wood := Mesher.col("7a4a2c")
	for k: float in [-1.0, 1.0]: m.slab(b, Vector3(k * 4.6 - .25, 0, -.25), Vector3(k * 4.6 + .25, 5.4, .25), wood)
	ar.sg.back(Signs.at(b, 0, 3.2, .0), 9.6, 3.4, "7a4a2c"); ar.sg.landmark(Signs.at(b, 0, 3.2, .02), 10.4, 3.7, "Tamarack", "leaf", "wood", ["8f5a34", "fff0c8", "3a2218", "f2b632"], "rye", "", "", "Welcome to"); m.slab(b, Vector3(-4.4, .72, -.06), Vector3(4.4, 1.4, .1), Mesher.col("e6cfa0", Mesher.LIT)); m.slab(b * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), Vector3(-4.4, .72, -.06), Vector3(4.4, 1.4, .07), wood); ar.sg.centre(ar.sg.far, "POPULATION 2,114 AND ONE GOOSE", "staatliches", Signs.at(b, 0, 1.06, .11), .40, Glyphs.Coat.new("3a2218", "e6cfa0", .0, "", "", .5))


func _main_street(m: Mesher, d: Mesher) -> void:
	var k := 0; var walls: Array = []
	for s: float in [-1.0, 1.0]:
		var x := 112.0; var end := 999.0; var last: Array = []
		while x > -112.0:
			if absf(x - 6) < 14: x -= 22.0; continue      # Maple Lane crosses here
			var w := _rng.randf_range(12.5, 16.0); var h := _rng.randf_range(6.4, 11.0)
			var nm: Array = STREET[k % STREET.size()]; k += 1
			var c := T + Vector3(x - w * .5, .07, s * 17.0)
			var brick := Color(["b8604a", "d99a6c", "a94f3e", "e6b98a", "c98a80", "9fb0a0"][_rng.randi() % 6])
			m.box(c, Vector3(w - .3, h, 14), brick, 3 if h > 8.0 else -1, _rng.randf_range(.5, 1), Mesher.col("77708c"), true, Fronts.top(3.9))
			if x < end - 1.0:                # nothing next door on this side
				walls.append([c + Vector3(w * .5 - .15, 0, 0), Vector3.RIGHT, h])
				if not last.is_empty(): walls.append(last)
			end = x - w; last = [c - Vector3(w * .5 - .15, 0, 0), Vector3.LEFT, h]
			var g := Signs.wall(c + Vector3(0, 0, s * -7.0), Vector3(0, 0, -s)); var trim := Mesher.col("efe0c2")
			var own := ar.names.own(nm[0], nm[1]); own["style"] = nm[2]; ar.fr.shopfront(d, g, w - .3, 3.9, own)
			# false fronts, gables and cornices: no two rooflines alike
			match k % 5:
				0: d.slab(g, Vector3(-w * .5 + .1, h - .3, -.4), Vector3(w * .5 - .1, h + .9, .35), trim)
				1:
					for i in 3: m.slab(g, Vector3(-w * (.46 - i * .13), h + i * .75, -.5), Vector3(w * (.46 - i * .13), h + (i + 1) * .75, .1), brick); d.slab(g, Vector3(-w * (.46 - i * .13) - .1, h + (i + 1) * .75 - .12, -.55), Vector3(w * (.46 - i * .13) + .1, h + (i + 1) * .75 + .06, .2), trim)
				2: var o := PackedVector2Array([Vector2(-w * .49, 0), Vector2(w * .49, 0), Vector2(w * .49, .7)]); Signs._arc(o, 0, .7, w * .30, 1.7, 0, 180, 12); o.append(Vector2(-w * .49, .7)); m.plate(Signs.at(g, 0, h), o, -.45, .12, brick, trim, true); ar.sg.pic(ar.sg.far, own["icon"], Signs.at(g, 0, h + 1.15, .14), 1.5, "f0c060", "3a2218", .7)
				3: m.gable(c + Vector3(0, h, 0), Vector3(w - .2, 3.0, 14.6), Mesher.col(["8f3b34", "4f6f7a", "5b5470"][k % 3]), brick, false)
				4: d.slab(g, Vector3(-w * .5 + .1, h - .3, -.4), Vector3(w * .5 - .1, h + .35, .5), trim); d.slab(g, Vector3(-1.5, h + .3, -.35), Vector3(1.5, h + 1.35, .3), trim); d.slab(g, Vector3(-1.75, h + 1.35, -.45), Vector3(1.75, h + 1.55, .42), trim); ar.sg.centre(ar.sg.near, "%d" % (1888 + k * 3), "rye", Signs.at(g, 0, h + .84, .32), .66, Glyphs.Coat.new("8f3b34", "3a2218", .0))
			x -= w
		walls.append(last)
		# lamp posts carry the banners
		for i in 9:
			var lx := 104.0 - i * 26.0
			if absf(lx) < 8: continue
			scatter.add("lamp", T + Vector3(lx, .07, s * 6.0), 180 if s < 0 else 0, .92)
			_decal("res://assets/textures/raven_banner.png", T + Vector3(lx - .62, 3.9, s * 6.0), 90, Vector2(.85, 2.1), true).rotation_degrees.y = 0
			scatter.add(["maple_a", "maple_b", "maple_c"][i % 3], T + Vector3(lx - 12, .07, s * 7.4), i * 47, .72)
		scatter.add("bench", T + Vector3(40, .07, s * 8.6), 0 if s < 0 else 180); scatter.add("bench", T + Vector3(-62, .07, s * 8.6), 0 if s < 0 else 180)
		scatter.add("hydrant", T + Vector3(24, .07, s * 6.3)); scatter.add("mailbox", T + Vector3(-30, .07, s * 6.6), 0 if s > 0 else 180)
	# the end walls belong to the sign painters
	var paint := [["Go Ravens", "STATE CHAMPIONS, ONCE", "star", "raven", "star"], ["Maple Days", "FIRST WEEK OF OCTOBER", "leaf", "leaf", "leaf"], ["Loon Lake", "SWIM WITH A FRIEND", "fish", "gull", "wave"], ["Eat More Pie", "THE PERCH, MAIN STREET", "fork", "apple", "cup"], ["Slow Down", "THE GOOSE LIVES HERE", "gull", "heart", "gull"], ["Birch Beer", "BOTTLED IN TAMARACK SINCE 1922", "leaf", "mug", "leaf"], ["Tamarack Mill", "SAWING SINCE 1888", "hammer", "leaf", "wrench"], ["Count the Stars", "WE LEFT THE LIGHTS OFF", "moon", "star", "spark"]]
	for i in walls.size():
		var q: Array = walls[i]; var t: Array = paint[i % paint.size()]; var g := Signs.wall(q[0], q[1]); var pics: Array = []
		for j in 3: pics.append(t[2 + j] if Glyphs.has(t[2 + j]) else ["star", "sun", "leaf"][j])
		ar.sg.mural(Signs.at(g, 0, .5, .02), 12.4, float(q[2]) - 1.1, PackedStringArray([t[0], t[1]]), pics)
		d.slab(g, Vector3(-7.0, 0, .0), Vector3(7.0, .42, .12), Mesher.col("8d8794"))
	# bus shelter
	var bp: Vector3 = Plan.PLACES.bus_town.pos
	m.box(bp + Vector3(0, 2.5, 1.0), Vector3(5, .2, 2.2), Mesher.col("2f8f8a")); m.box(bp + Vector3(0, 0, 2.0), Vector3(5, 2.5, .15), Mesher.col("8fd3e0", Mesher.GLASS))
	for s: float in [-1.0, 1.0]: m.box(bp + Vector3(s * 2.4, 0, 1.0), Vector3(.15, 2.5, .15), Mesher.col("3b3550"))
	ar.sg.landmark(Transform3D(Basis(Vector3.UP, PI), bp + Vector3(0, 3.15, -.12)), 5.2, .95, "Bus to Metro City", "bus", "plank", ["1f5f5b", "ffe7b0", "14241f", "f2b632"], "staatliches", "")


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
	ar.sg.plain("WELCOME TO TAMARACK", "rye", c + Vector3(38.27, 5.2, 0), 90, .72, "fff3dc", "3a1210", 9.4, .05, "5a1a18"); ar.sg.plain("COME BACK SOON", "rye", c + Vector3(-38.27, 5.2, 0), -90, .72, "fff3dc", "3a1210", 9.4, .05, "5a1a18")


func _mill(m: Mesher, d: Mesher) -> void:
	var c := Vector3(-5470, 0, -4); var wood := Mesher.col("a8683f")
	m.box(c, Vector3(17, 8, 22), wood, -1, 0, Mesher.col("5b5470"), true)
	m.gable(c + Vector3(0, 8, 0), Vector3(18.4, 6, 23), Mesher.col("8f3b34"), wood, false)
	for i in 9: d.box(c + Vector3(-8.5 + i * 2.12, 0, 11.03), Vector3(.12, 8, .06), Mesher.col("7a4a2e"))
	for i in 3: d.box(c + Vector3(8.56, 2.4, -7 + i * 6.5), Vector3(.1, 2.2, 1.8), Mesher.col("8fd3e0", Mesher.GLASS)); 
	d.box(c + Vector3(0, 0, 11.1), Vector3(5, 5, .1), Mesher.col("7a4a2e"))
	ar.sg.landmark(Signs.at(Transform3D(Basis(), c), 0, 7.3, 11.15), 15.5, 3.4, "Tamarack Sawmill", "leaf", "painted", ["8f3b34", "fff0c8", "3a1210", "f2b632"], "sancreek", "", "CUT, PLANED, DELIVERED")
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
	ar.sg.plain("TAMARACK HIGH", "alfa-slab-one", c + Vector3(0, 5.6, -15.03), 180, 1.25, "3a2a5a", "fff3dc", 18.0, .14, "1f1636")
	_decal("res://assets/textures/raven_crest.png", c + Vector3(0, 9.6, -15.2), 180, Vector2(5.4, 5.4))
	# the bronze raven out front
	m.prism(Vector3(-5600, 0, 143), Mesher.ngon(8, 2.0), 1.5, Mesher.col("cfc6b8"), -1, 0, Color(0, 0, 0, 0), .8, true)
	var r := Mesher.prop_node("raven"); r.scale = Vector3.ONE * 1.9; r.position = Vector3(-5600, 1.5, 143); add_child(r)
	ar.sg.plain("HOME OF THE RAVENS", "alfa-slab-one", Vector3(-5600, .78, 141.08), 180, .26, "3a2a5a", "cfc6b8", 0.0, .0, "", false)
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
		ar.sg.far.line("TAMARACK", "rye", Transform3D(bs, c + Vector3(0, 22.35, 0) + bs * Vector3(0, 0, 7.66)), 1.5, Glyphs.Coat.new("c8502f", "fff3dc", .04, "7a2f1a", "", .7), "wrap", 7.66)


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
	ar.sg.landmark(Signs.at(Transform3D(Basis(), g), 0, 5.7, 5.06), 9.4, 2.0, "Engines & Oars", "wrench", "wood", ["8f5a34", "fff0c8", "3a2218", "f2b632"], "rye", "")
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
