class_name City
extends Node3D
## Builds Metro City block by block from the plan. The same seed gives everyone the same city.

const STONE := ["f1e4c8", "e8cfa0", "dcd8cc", "d98b6a", "c98a80", "e6b98a", "cfd8d0"]
const GLASSY := ["5fa9ad", "4f86ae", "6f7fa6", "3f7f8c", "7fb4b8", "56649a"]
const BRICKS := ["c2603f", "a94f3e", "d99a6c", "b8784f", "8f5a4c", "cf8a5a"]
const AWN := ["d9483b", "2f8f8a", "f2b632", "3a5f9a", "e87f3a", "5f8f4a"]
const ROOF := "77708c"
const GOLD := "f0bb45"
const DARKC := "3b3550"

var scatter: Scatter
var parked: Array = []        # [position, yaw, kind] for the traffic system
var night_marks: Array = []
var _rng := RandomNumberGenerator.new()


func build(sc: Scatter, tick: Callable) -> void:
	scatter = sc
	_ground()
	var n := 0
	for i in range(-Plan.NX, Plan.NX + 1):
		for j in range(-Plan.NZ, Plan.NZ + 1):
			_block(Vector2i(i, j))
			n += 1
			if n % 6 == 0:
				await tick.call(n / 143.0)
	_edge()


func _ground() -> void:
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2((Plan.NX * 2 + 1) * Plan.PITCH + Plan.ROAD * 2, (Plan.NZ * 2 + 1) * Plan.PITCH + Plan.ROAD * 2)
	pm.subdivide_width = 24; pm.subdivide_depth = 20
	g.mesh = pm
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/ground.gdshader")
	g.material_override = m
	add_child(g)


## Promenade and sea wall around the grid.
func _edge() -> void:
	var m := Mesher.new()
	var ex := (Plan.NX + .5) * Plan.PITCH + Plan.ROAD
	var ez := (Plan.NZ + .5) * Plan.PITCH + Plan.ROAD
	var pave := Mesher.col("cfc4b4", Mesher.PAVE); var wall := Mesher.col("8d8794")
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(0, -8, s * (ez + 4.5)), Vector3(ex * 2 + 18, 8.15, 9), wall, -1, 0, pave)
		if s > 0:
			m.box(Vector3(ex + 4.5, -8, 0), Vector3(9, 8.15, ez * 2), wall, -1, 0, pave)
		else:
			for k: float in [-1.0, 1.0]:        # leave a gap for the highway on the west side
				var a := Plan.HIGHWAY_Z + k * 9.0; var b: float = k * ez
				m.box(Vector3(-ex - 4.5, -8, (a + b) * .5), Vector3(9, 8.15, absf(b - a)), wall, -1, 0, pave)
			m.box(Vector3(-ex - 4.5, -8, Plan.HIGHWAY_Z), Vector3(9, 8.02, 18), Mesher.col("5c5673"))
	for i in range(-6, 7):
		for s: float in [-1.0, 1.0]:
			scatter.add("lamp", Vector3(i * 88.0, .15, s * (ez + 7.6)), 0 if s > 0 else 180)
			scatter.add("bench", Vector3(i * 88.0 + 20, .15, s * (ez + 6)), 0 if s > 0 else 180)
			scatter.add("tree_b", Vector3(i * 88.0 + 40, .15, s * (ez + 6)), i * 40, .9)
	add_child(m.node())


func _block(b: Vector2i) -> void:
	_rng.seed = hash(b) * 31 + 77
	var o := Plan.block_center(b)
	var kind := Plan.district(b)
	var m := Mesher.new()        # always drawn
	var d := Mesher.new()        # street-level detail, drawn up close
	m.box(o, Vector3(Plan.SLAB * 2, Plan.CURB, Plan.SLAB * 2), Mesher.col("d2c8b8", Mesher.PAVE))
	match kind:
		"spire": _spire(m, d, o)
		"memorial": _memorial(m, d, o)
		"star": _daily_star(m, d, o)
		"bank": _bank(m, d, o)
		"hospital": _hospital(m, d, o)
		"precinct": _precinct(m, d, o)
		"penthouse": _larkspur(m, d, o)
		"depot": _depot(m, d, o)
		"quad": _quad(m, d, o)
		"campus": _campus(m, d, o)
		"park": _park(m, d, o)
		"market", "tailor", "loft": _shops(m, d, o, kind)
		"studio": _homes(m, d, o, true)
		"docks": _docks(m, d, o)
		"downtown": _towers(m, d, o, lerpf(210.0, 105.0, clampf(Vector2(b).length() / 3.0, 0, 1)), 2)
		"midtown": _towers(m, d, o, lerpf(95.0, 50.0, clampf((Vector2(b).length() - 2.5) / 2.0, 0, 1)), 4)
		_: _homes(m, d, o, false)
	_street(o, kind)
	add_child(m.node())
	if not d.v.is_empty(): add_child(d.node(false, 250.0))
	m.solids.append_array(d.solids)
	add_child(m.body())


# ------------------------------------------------------------------ street furniture
func _street(o: Vector3, kind: String) -> void:
	var leafy := kind in ["homes", "studio", "quad", "campus", "park", "memorial"]
	for side in 4:
		var yaw := side * 90.0
		var bs := Basis(Vector3.UP, deg_to_rad(yaw))
		for k: float in [-24.0, 0.0, 24.0]:
			scatter.add("lamp", o + bs * Vector3(k, .15, -35.9), yaw)
		var step := 12.0 if leafy else 24.0
		var x := -18.0
		while x <= 18.0:
			if absf(fposmod(x, 24.0)) > 1.0 and _rng.randf() < (.9 if leafy else .55):
				scatter.add(["tree_a", "tree_b"][_rng.randi() % 2], o + bs * Vector3(x, .15, -35.6), _rng.randf() * 360, _rng.randf_range(.75, 1.0))
			x += step * .5
		if _rng.randf() < .7: scatter.add("hydrant", o + bs * Vector3(-29.5, .15, -36.2), yaw)
		if _rng.randf() < .6: scatter.add("trash", o + bs * Vector3(28.5, .15, -36.0), yaw)
		if _rng.randf() < .45: scatter.add("mailbox", o + bs * Vector3(31.0, .15, -36.0), yaw)
		if _rng.randf() < .5: scatter.add("newsbox", o + bs * Vector3(-27.5, .15, -36.1), yaw)
		if _rng.randf() < .6: scatter.add("bench", o + bs * Vector3(9, .15, -35.6), yaw + 180)
		scatter.add("signal", o + bs * Vector3(36.2, .15, -36.2), yaw)
		for k in 6:
			if _rng.randf() < .34:
				parked.append([o + bs * Vector3(-26.0 + k * 9.5, 0, -38.45), yaw + 90.0, _rng.randi()])


# ------------------------------------------------------------------ building blocks of buildings
func _pick(a: Array) -> String:
	return a[_rng.randi() % a.size()]


func _rooftop(m: Mesher, d: Mesher, p: Vector3, w: float, dd: float) -> void:
	var edge := Mesher.col("e9dcc0")
	d.box(p + Vector3(0, 0, dd * .5 - .2), Vector3(w, .9, .4), edge); d.box(p + Vector3(0, 0, -dd * .5 + .2), Vector3(w, .9, .4), edge)
	d.box(p + Vector3(w * .5 - .2, 0, 0), Vector3(.4, .9, dd - .8), edge); d.box(p + Vector3(-w * .5 + .2, 0, 0), Vector3(.4, .9, dd - .8), edge)
	var r := _rng.randf()
	if r < .35 and minf(w, dd) > 9: d.put("tank", p + Vector3(w * .22, 0, -dd * .18), _rng.randf() * 90)
	if r > .25: m.box(p + Vector3(-w * .18, 0, dd * .12), Vector3(minf(w * .32, 6), 2.8, minf(dd * .3, 5)), Mesher.col("b9ad9c"), -1, 0, Mesher.col(ROOF))
	for k in 2: d.put("ac", p + Vector3(w * _rng.randf_range(-.38, .38), 0, dd * _rng.randf_range(-.38, .38)), 0, 2.0)
	if r > .8: d.put("dish", p + Vector3(w * .3, 0, dd * .3), _rng.randf() * 360, .8)


## Shop windows, awnings and signs along one side of a wall. a to b runs left to right seen from the street.
func _shopfront(d: Mesher, a: Vector3, b: Vector3, out: Vector3, h := 4.2) -> void:
	var l := a.distance_to(b); var along := (b - a) / l
	var n := maxi(int(l / 6.5), 1); var w := l / n
	for i in n:
		var p := a + along * (i * w); var q := a + along * ((i + 1) * w)
		var e := out * .06
		var base := Vector3(0, .5, 0); var top := Vector3(0, h - 1.0, 0)
		var m1 := along * .35
		d.quad(p + m1 + e + base, q - m1 + e + base, q - m1 + e + top, p + m1 + e + top, out, Mesher.col("8fd3e0", Mesher.GLASS))
		var k := _pick(AWN)
		var s0 := Vector3(0, h - 1.0, 0); var s1 := Vector3(0, h, 0)
		d.quad(p + m1 + out * .12 + s0, q - m1 + out * .12 + s0, q - m1 + out * .12 + s1, p + m1 + out * .12 + s1, out, Mesher.col(k).darkened(.12))
		if _rng.randf() < .7:          # striped awning
			var ns := 6; var aw := (w - .7) / ns
			for t in ns:
				var c0 := p + m1 + along * (t * aw); var c1 := c0 + along * aw
				var kk := Mesher.col(k) if t % 2 == 0 else Mesher.col("f7eeda")
				var nn := (Vector3.UP + out * .6).normalized()
				d.quad(c0 + out * 1.7 + Vector3(0, h - 1.7, 0), c1 + out * 1.7 + Vector3(0, h - 1.7, 0), c1 + out * .1 + Vector3(0, h - .8, 0), c0 + out * .1 + Vector3(0, h - .8, 0), nn, kk)
				d.quad(c1 + out * 1.7 + Vector3(0, h - 1.7, 0), c0 + out * 1.7 + Vector3(0, h - 1.7, 0), c0 + out * .1 + Vector3(0, h - .8, 0), c1 + out * .1 + Vector3(0, h - .8, 0), -nn, kk.darkened(.35))


func _fronts(d: Mesher, p: Vector3, w: float, dd: float, h := 4.2) -> void:
	_shopfront(d, p + Vector3(-w * .5, 0, dd * .5), p + Vector3(w * .5, 0, dd * .5), Vector3.BACK, h)
	_shopfront(d, p + Vector3(w * .5, 0, -dd * .5), p + Vector3(-w * .5, 0, -dd * .5), Vector3.FORWARD, h)
	_shopfront(d, p + Vector3(w * .5, 0, dd * .5), p + Vector3(w * .5, 0, -dd * .5), Vector3.RIGHT, h)
	_shopfront(d, p + Vector3(-w * .5, 0, -dd * .5), p + Vector3(-w * .5, 0, dd * .5), Vector3.LEFT, h)


func sign_text(t: String, p: Vector3, yaw: float, size: float, k := Color("fff3c0"), outline := Color("26202f")) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = load("res://assets/fonts/bangers.woff2")
	l.font_size = 128
	l.outline_size = 26
	l.pixel_size = size / 128.0
	l.modulate = k; l.outline_modulate = outline
	l.position = p; l.rotation_degrees.y = yaw
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.visibility_range_end = 60.0 + size * 90.0
	add_child(l)
	return l


## Stepped art-deco tower.
func _deco(m: Mesher, d: Mesher, p: Vector3, w: float, dd: float, h: float, k: String, crown := 1) -> void:
	var c := Mesher.col(k); var s := _rng.randf(); var y := 0.0
	var steps := 3 if h < 90 else 4
	var cw := w; var cd := dd
	for i in steps:
		var hh: float = h * [.46, .26, .17, .11][i] if steps == 4 else h * [.55, .28, .17][i]
		m.box(p + Vector3(0, y, 0), Vector3(cw, hh, cd), c, 2 if i > 0 or s > .4 else 0, s, Mesher.col("d8cbb0"), true)
		# corner piers rise past each setback
		var pc := Mesher.col(k).lightened(.12)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				m.box(p + Vector3(sx * (cw * .5 - .7), y, sz * (cd * .5 - .7)), Vector3(1.9, hh + 2.6, 1.9), pc)
		y += hh; cw *= .74; cd *= .74
	if crown == 1:
		m.prism(p + Vector3(0, y, 0), Mesher.ngon(8, cw * .5, PI / 8), h * .05, Mesher.col(GOLD), -1, 0, Mesher.col(GOLD), .72)
		m.prism(p + Vector3(0, y + h * .05, 0), Mesher.ngon(6, .7), h * .14, Mesher.col("f7eeda"), -1, 0, Mesher.col(GOLD), .1)
	elif crown == 2:
		for q in 3:
			m.box(p + Vector3((q - 1) * cw * .3, y, 0), Vector3(cw * .12, h * [.05, .09, .05][q], cd * .8), Mesher.col(GOLD))
	else:
		_rooftop(m, d, p + Vector3(0, y, 0), cw / .74 * .74, cd)


## Glass tower: cut corners, a slanted or finned top.
func _glass(m: Mesher, d: Mesher, p: Vector3, w: float, dd: float, h: float, k: String) -> void:
	var c := Mesher.col(k); var s := _rng.randf()
	var kind := _rng.randi() % 4
	var fin := Mesher.col("eef2f0")
	match kind:
		0:
			m.prism(p, Mesher.chamfer(w, dd, minf(w, dd) * .22), h, c, 1, s, Mesher.col(ROOF), 1.0, true)
			for sx: float in [-1.0, 1.0]: m.box(p + Vector3(sx * (w * .5 + .2), 0, 0), Vector3(.9, h + 7, 2.4), fin)
			_rooftop(m, d, p + Vector3(0, h, 0), w * .55, dd * .55)
		1:
			m.prism(p, Mesher.ngon(12, w * .5, 0, dd / w), h, c, 5, s, Mesher.col(ROOF), 1.0, true)
			m.prism(p + Vector3(0, h, 0), Mesher.ngon(12, w * .42, 0, dd / w), 5, fin, -1, 0, Mesher.col(ROOF), .8)
			m.prism(p + Vector3(0, h + 5, 0), Mesher.ngon(5, .5), h * .16, fin, -1, 0, fin, .2)
		2:
			m.box(p + Vector3(-w * .14, 0, 0), Vector3(w * .72, h, dd), c, 1, s, Mesher.col(ROOF), true)
			m.box(p + Vector3(w * .30, 0, dd * .08), Vector3(w * .40, h * .78, dd * .84), c.lightened(.14), 5, s, Mesher.col(ROOF), true)
			_rooftop(m, d, p + Vector3(-w * .14, h, 0), w * .72, dd)
		3:
			m.prism(p, Mesher.chamfer(w, dd, 1.5), h, c, 1, s, Mesher.col(ROOF), .72, true)
			m.box(p + Vector3(0, h, 0), Vector3(w * .5, 4, dd * .5), fin, -1, 0, Mesher.col(ROOF))
			m.prism(p + Vector3(0, h + 4, 0), Mesher.ngon(5, .45), h * .12, fin, -1, 0, fin, .2)


func _tower(m: Mesher, d: Mesher, p: Vector3, w: float, dd: float, h: float) -> void:
	if _rng.randf() < .5: _deco(m, d, p, w, dd, h, _pick(STONE), 1 + _rng.randi() % 3)
	else: _glass(m, d, p, w, dd, h, _pick(GLASSY))


func _towers(m: Mesher, d: Mesher, o: Vector3, h: float, n: int) -> void:
	var y := Plan.CURB
	if n == 2:
		var pw := 60.0; var ph := _rng.randf_range(9, 16)
		var pc := _pick(STONE)
		m.box(o + Vector3(0, y, 0), Vector3(pw, ph, pw), Mesher.col(pc), 0, .3, Mesher.col("b9c49a"), true)
		_fronts(d, o + Vector3(0, y, 0), pw, pw)
		var big := _rng.randi() % 2
		for i in 2:
			var s := -1.0 if i == 0 else 1.0
			var hh: float = h * (_rng.randf_range(.95, 1.2) if i == big else _rng.randf_range(.5, .72))
			var w := 31.0 if i == big else 23.0
			_tower(m, d, o + Vector3(s * 14.5, y + ph, _rng.randf_range(-9, 9)), w, w * _rng.randf_range(.9, 1.15), hh)
		for i in 5: d.put("bush", o + Vector3(_rng.randf_range(-26, 26), y + ph, (22 + _rng.randf() * 5) * [-1, 1][i % 2]), 0, 1.6)
	else:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var w := _rng.randf_range(24, 29); var dd := _rng.randf_range(24, 29)
				var p := o + Vector3(sx * (31.5 - w * .5), y, sz * (31.5 - dd * .5))
				var hh := h * _rng.randf_range(.45, 1.2)
				if hh < 42:
					m.box(p, Vector3(w, hh, dd), Mesher.col(_pick(STONE + BRICKS)), _rng.randi() % 2 * 5, _rng.randf(), Mesher.col(ROOF), true)
					_rooftop(m, d, p + Vector3(0, hh, 0), w, dd)
				else:
					_tower(m, d, p, w, dd, hh)
				_fronts(d, p, w, dd)


## Brownstone rows around a courtyard, with kit-built fronts on two of the corners.
func _homes(m: Mesher, d: Mesher, o: Vector3, studio: bool) -> void:
	var y := Plan.CURB
	m.box(o + Vector3(0, y, 0), Vector3(36, .06, 36), Mesher.col("7fae62"))
	for i in 5: scatter.add(["tree_a", "tree_b"][i % 2], o + Vector3(_rng.randf_range(-14, 14), y, _rng.randf_range(-14, 14)), _rng.randf() * 360, 1.1)
	for side in 4:
		var bs := Basis(Vector3.UP, side * PI * .5)
		var x := -31.5
		var lim := 31.5 if side % 2 == 0 else 17.5
		if side % 2 == 1: x = -17.5
		while x < lim - 6.0:
			var w := minf(_rng.randf_range(7.5, 11.5), lim - x)
			if lim - x - w < 6.0: w = lim - x
			var kit := ""
			if side == 0 and x < -31.0: kit = "kit_medium" if studio or _rng.randf() < .5 else "kit_small"
			if kit != "":
				w = 15.1 if kit == "kit_medium" else 12.5
				var cx := x + w * .5
				var z0 := 32.0 - (.6 if kit == "kit_medium" else 2.4)
				var kh := 25.0 if kit == "kit_medium" else 17.0
				var near := Mesher.prop_node(kit); near.visibility_range_end = 190.0
				near.position = o + Vector3(cx + (0.0 if kit == "kit_medium" else 1.0), y, z0); add_child(near)
				var far := Mesher.new()
				far.box(o + Vector3(cx, y, z0 - 6.2), Vector3(w, kh, 12.4), Mesher.col("c2603f" if kit == "kit_medium" else "d99a6c"), 3, .8, Mesher.col(ROOF))
				var fn := far.node(); fn.visibility_range_begin = 188.0; add_child(fn)
				m.solids.append([Transform3D(Basis(), o + Vector3(cx, y + kh * .5, z0 - 6.2)), Vector3(w, kh, 12.4)])
			else:
				_brownstone(m, d, o + bs * Vector3(x + w * .5, y, 25.5), w - .1, 12.5, _rng.randf_range(10, 19), side)
			x += w


func _brownstone(m: Mesher, d: Mesher, p: Vector3, w: float, dd: float, h: float, side: int) -> void:
	h = snappedf(h, 3.3) + .8
	var bs := Basis(Vector3.UP, side * PI * .5)
	var sz := Vector3(w, h, dd) if side % 2 == 0 else Vector3(dd, h, w)
	var k := _pick(BRICKS + ["e6b98a", "efe0c2"])
	m.box(p, sz, Mesher.col(k), 3, _rng.randf_range(.5, 1.0), Mesher.col(ROOF), true)
	var trim := Mesher.col("efe0c2")
	var f := bs * Vector3(0, 0, dd * .5)
	var ax := func(v: Vector3) -> Vector3: return v if side % 2 == 0 else Vector3(v.z, v.y, v.x)
	d.box(p + f + Vector3(0, h - .5, 0), ax.call(Vector3(w + .1, .9, 1.0)), trim)
	d.box(p + f + Vector3(0, 3.3, 0), ax.call(Vector3(w, .22, .3)), trim)
	# stoop and door
	var dx := w * (.25 if _rng.randf() < .5 else -.25)
	for s in 3:
		d.box(p + f + bs * Vector3(dx, 0, .35 + (2 - s) * .38), ax.call(Vector3(1.7, .24 * (s + 1), .42)), Mesher.col("cfc6b8"))
	d.box(p + f + bs * Vector3(dx, .72, .03), ax.call(Vector3(1.25, 2.3, .14)), Mesher.col(_pick(["2f6f6a", "8f2f2f", "3a5f9a", "4a3b33"])))
	d.box(p + f + bs * Vector3(dx, 3.0, .12), ax.call(Vector3(1.8, .25, .5)), trim)
	if _rng.randf() < .35:      # fire escape
		var iron := Mesher.col(DARKC)
		var yy := 4.0
		while yy < h - 2.5:
			d.box(p + f + bs * Vector3(-dx, yy, .55), ax.call(Vector3(2.6, .1, 1.0)), iron)
			d.box(p + f + bs * Vector3(-dx, yy + .9, 1.02), ax.call(Vector3(2.6, .07, .07)), iron)
			d.box(p + f + bs * Vector3(-dx + 1.26, yy, 1.02), ax.call(Vector3(.07, 1.0, .07)), iron); d.box(p + f + bs * Vector3(-dx - 1.26, yy, 1.02), ax.call(Vector3(.07, 1.0, .07)), iron)
			yy += 3.3
	if _rng.randf() < .3: d.put("tank", p + Vector3(0, h, 0), _rng.randf() * 90, .8)
	elif _rng.randf() < .6: d.box(p + bs * Vector3(w * .3, h, -2), Vector3(.9, 1.8, .9), Mesher.col(k, Mesher.BRICK).darkened(.1))


# ------------------------------------------------------------------ landmarks
func _spire(m: Mesher, d: Mesher, o: Vector3) -> void:
	var y := Plan.CURB
	for i in 3: m.box(o + Vector3(0, y + i * .4, 0), Vector3(62 - i * 3, .4, 62 - i * 3), Mesher.col("e9dcc0", Mesher.PAVE), -1, 0, Color(0, 0, 0, 0), i == 2)
	var p := o + Vector3(0, y + 1.2, 0)
	var w := 44.0; var h := 0.0
	for i in 5:
		var hh: float = [78.0, 66.0, 54.0, 40.0, 26.0][i]
		m.prism(p + Vector3(0, h, 0), Mesher.chamfer(w, w, w * .2), hh, Mesher.col("f3ead2"), 2, .37 + i * .1, Mesher.col("dcd0b4"), 1.0, true)
		for s in 4:
			var bs := Basis(Vector3.UP, s * PI * .5)
			m.box(p + bs * Vector3(0, 0, w * .5) + Vector3(0, h, 0), Vector3(w * .16, hh + 6, 1.6) if s % 2 == 0 else Vector3(1.6, hh + 6, w * .16), Mesher.col(GOLD))
		h += hh; w *= .76
	m.prism(p + Vector3(0, h, 0), Mesher.ngon(8, 6.5, PI / 8), 10, Mesher.col("8fd3e0", Mesher.GLASS), -1, 0, Mesher.col(GOLD))
	for i in 4: m.prism(p + Vector3(0, h + 10 + i * 3.0, 0), Mesher.ngon(8, 7.0 - i * 1.7, PI / 8), 1.4, Mesher.col(GOLD), -1, 0, Mesher.col(GOLD))
	m.prism(p + Vector3(0, h + 20, 0), Mesher.ngon(6, 1.2), 46, Mesher.col("f7eeda"), -1, 0, Mesher.col(GOLD), .05)
	_fronts(d, p, 44, 44, 5)
	sign_text("MERIDIAN SPIRE", p + Vector3(0, 7.6, 22.9), 0, 2.6, Color(GOLD))


## The Halden Memorial: one bent column left standing where the tower came down.
func _memorial(m: Mesher, d: Mesher, o: Vector3) -> void:
	var y := Plan.CURB
	m.box(o + Vector3(0, y, 0), Vector3(64, .05, 64), Mesher.col("7fae62"))
	for s in 2: m.box(o + Vector3(0, y + .02, 0), Vector3(7, .06, 64) if s == 0 else Vector3(64, .06, 7), Mesher.col("e6d8bc", Mesher.PAVE))
	m.prism(o + Vector3(0, y, 0), Mesher.ngon(16, 14), .5, Mesher.col("d9cdb6"), -1, 0, Mesher.col("e9dcc0", Mesher.PAVE))
	m.prism(o + Vector3(0, y + .5, 0), Mesher.ngon(16, 9), .7, Mesher.col("d9cdb6"), -1, 0, Mesher.col("5fb8c4"))
	m.box(o + Vector3(0, y, 0), Vector3(5, 2.6, 5), Mesher.col("efe4cc"), -1, 0, Color(0, 0, 0, 0), true)
	# the column: stacked drums, each a little more out of line, held by a pair of bronze hands
	var c := o + Vector3(0, y + 2.6, 0)
	for i in 9:
		var t := i / 8.0
		m.prism(c + Vector3(sin(t * 2.2) * 2.4 * t, i * 2.5, t * t * 1.2), Mesher.ngon(8, 1.55, i * .16), 2.42, Mesher.col("e8dfc8"), -1, 0, Mesher.col("cfc3a8"))
	for s: float in [-1.0, 1.0]:
		m.box(c + Vector3(s * 2.0, 3.2, .2), Vector3(.7, 3.0, 1.7), Mesher.col("b9793a"))
		for f in 4: m.box(c + Vector3(s * 1.75, 5.9, -.62 + f * .42), Vector3(.55, 1.3 - absf(f - 1.5) * .18, .34), Mesher.col("c98a45"))
	m.solids.append([Transform3D(Basis(), c + Vector3(0, 11, 0)), Vector3(4, 22, 3.6)])
	for i in 14:
		var a := i * TAU / 14 + .22
		scatter.add(["tree_a", "tree_b"][i % 2], o + Vector3(cos(a) * 24, y, sin(a) * 24), i * 50, 1.15)
	for i in 4: scatter.add("bench", o + Basis(Vector3.UP, i * PI * .5 + .5) * Vector3(0, y + .5, -12), rad_to_deg(i * PI * .5 + .5) + 180)
	sign_text("HALDEN MEMORIAL", o + Vector3(0, y + 1.7, 2.56), 0, .52, Color("fff3c0"))
	sign_text("41 floors. Everyone got out.", o + Vector3(0, y + 1.0, 2.56), 0, .32, Color("f7eeda"))


func _daily_star(m: Mesher, d: Mesher, o: Vector3) -> void:
	var y := Plan.CURB
	var p := o + Vector3(0, y, 0)
	var st := Mesher.col("f1e4c8")
	m.box(p, Vector3(58, 15, 58), st, 0, .2, Mesher.col("d8cbb0"), true)
	m.box(p + Vector3(0, 15, 0), Vector3(42, 62, 42), st, 2, .4, Mesher.col("d8cbb0"), true)
	m.box(p + Vector3(0, 77, 0), Vector3(30, 34, 30), st, 2, .4, Mesher.col("d8cbb0"), true)
	m.box(p + Vector3(0, 111, 0), Vector3(20, 9, 20), Mesher.col("c8402f"), -1, 0, Mesher.col("d8cbb0"), true)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			m.box(p + Vector3(sx * 20, 15, sz * 20), Vector3(4, 68, 4), Mesher.col("e2c69a")); m.box(p + Vector3(sx * 14, 77, sz * 14), Vector3(3, 39, 3), Mesher.col("e2c69a"))
	# the star, turning slowly above the roof
	for s in 2:
		m.box(p + Vector3((s * 2 - 1) * 4, 120, 0), Vector3(.7, 7, .7), Mesher.col(DARKC))
	var star := Mesher.prop_node("star"); star.scale = Vector3.ONE * 11; star.position = p + Vector3(0, 136, 0); star.name = "NeonStar"; add_child(star)
	star.set_meta("spin", .35)
	for s in 4:
		var bs := Basis(Vector3.UP, s * PI * .5)
		sign_text("DAILY STAR", p + Vector3(0, 115.4, 0) + bs * Vector3(0, 0, 10.2), s * 90.0, 6.4, Color("ffe07a"))
	sign_text("THE DAILY STAR", p + Vector3(0, 7.4, 29.4), 0, 3.4, Color("c8402f"), Color("fff3dc"))
	_fronts(d, p, 58, 58, 5)
	_doorway(d, p + Vector3(0, 0, 29.1), 6, "c8402f")


func _doorway(d: Mesher, p: Vector3, w: float, k: String) -> void:
	d.box(p + Vector3(0, 0, .3), Vector3(w + 1.6, 5.4, .8), Mesher.col("efe0c2"))
	d.box(p + Vector3(0, .1, .72), Vector3(w, 4.2, .12), Mesher.col("8fd3e0", Mesher.GLASS))
	for i in 5: d.box(p + Vector3((i - 2) * w / 4, .1, .8), Vector3(.18, 4.2, .12), Mesher.col(DARKC))
	d.box(p + Vector3(0, 4.3, 1.9), Vector3(w + 2.4, .4, 3.6), Mesher.col(k))
	d.under(p + Vector3(0, 4.3, 1.9), Vector2(w + 2.4, 3.6), Mesher.col(k).darkened(.3))
	d.box(p + Vector3(0, .02, 2.4), Vector3(w * .6, .03, 4.4), Mesher.col(k).darkened(.1))


func _bank(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	var st := Mesher.col("e9e2d0")
	m.box(p, Vector3(56, 1.4, 58), st, -1, 0, Color(0, 0, 0, 0), true)
	m.box(p + Vector3(0, 1.4, -4), Vector3(50, 17, 46), st, 0, .1, Mesher.col("cfc6b0"), true)
	for i in 8: m.prism(p + Vector3(-21 + i * 6, 1.4, 24), Mesher.ngon(10, 1.15), 13.6, Mesher.col("f7f1e0"), -1, 0, Color(0, 0, 0, 0), .86)
	m.box(p + Vector3(0, 15, 22), Vector3(50, 3.4, 9), st, -1, 0, Color(0, 0, 0, 0), true)
	m.gable(p + Vector3(0, 18.4, 22), Vector3(50, 6, 9), Mesher.col("3f8f7a"), Mesher.col("f7f1e0"), false)
	m.box(p + Vector3(0, 18.4, -8), Vector3(26, 46, 26), Mesher.col("d8cbb0"), 2, .6, Mesher.col(ROOF), true)
	m.prism(p + Vector3(0, 64.4, -8), Mesher.ngon(8, 13, PI / 8), 8, Mesher.col("3f8f7a"), -1, 0, Mesher.col("3f8f7a"), .1)
	sign_text("FIRST METRO BANK", p + Vector3(0, 16.7, 26.6), 0, 2.4, Color(GOLD))
	d.box(p + Vector3(0, 1.4, 19.1), Vector3(7, 6, .3), Mesher.col("7a5236")); d.box(p + Vector3(0, 1.4, 19.2), Vector3(.2, 6, .3), Mesher.col(DARKC))
	for i in 4: d.box(p + Vector3(0, 0, 29.3 + i * .5), Vector3(24, 1.4 - i * .35, .6), Mesher.col("cfc6b8"))


func _hospital(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	var k := Mesher.col("eef2ee")
	m.box(p + Vector3(0, 0, 4), Vector3(58, 11, 48), k, 5, .2, Mesher.col("b9c4c4"), true)
	m.box(p + Vector3(-10, 11, 0), Vector3(24, 44, 30), k, 5, .5, Mesher.col("8fa4ac"), true)
	m.box(p + Vector3(14, 11, 0), Vector3(22, 28, 24), Mesher.col("bfe0dc"), 5, .7, Mesher.col("8fa4ac"), true)
	m.prism(p + Vector3(14, 39, 0), Mesher.ngon(16, 9.5), .4, Mesher.col("e0452f"), -1, 0, Mesher.col("e9e4d6"))
	for s in [Vector3(1.4, .1, 8), Vector3(8, .1, 1.4)]: d.box(p + Vector3(14, 39.4, 0), s, Mesher.col("e0452f"))
	for s in [Vector3(2.6, 8, .5), Vector3(8, 2.6, .5)]: m.box(p + Vector3(-10, 46 + (8 - s.y) * .5, 15.2), s, Mesher.col("e0452f", Mesher.GLOW))
	sign_text("ST. BRIGID'S", p + Vector3(0, 8.2, 28.3), 0, 2.6, Color("e0452f"), Color("fffdf4"))
	_doorway(d, p + Vector3(0, 0, 28.0), 7, "e0452f")


func _precinct(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	m.box(p + Vector3(0, 0, 6), Vector3(50, 16, 42), Mesher.col("6f86b0"), 0, .3, Mesher.col(ROOF), true)
	m.box(p + Vector3(0, 0, 27.4), Vector3(22, 19, 3), Mesher.col("e9dcc0"), -1, 0, Color(0, 0, 0, 0), true)
	_tower(m, d, p + Vector3(-12, 16, 0), 20, 20, 48)
	for s: float in [-1.0, 1.0]:
		m.prism(p + Vector3(s * 7.4, 0, 29.8), Mesher.ngon(6, .3), 3.2, Mesher.col(DARKC)); m.prism(p + Vector3(s * 7.4, 3.2, 29.8), Mesher.ngon(8, .7), 1.1, Mesher.col("5fa0e8", Mesher.GLOW))
	sign_text("NINTH PRECINCT", p + Vector3(0, 13.6, 29.0), 0, 2.1, Color("3a5f9a"), Color("fffdf4"))
	_doorway(d, p + Vector3(0, 0, 28.8), 5, "3a5f9a")
	for i in 3: parked.append([o + Vector3(-22 + i * 9, .15, 33.2), 90.0, -1])


func _larkspur(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	m.box(p, Vector3(58, 9, 58), Mesher.col("e6b98a"), 0, .2, Mesher.col("8fb06a"), true)
	_fronts(d, p, 58, 58)
	for i in 3:
		m.prism(p + Vector3(0, 9 + i * 48, 0), Mesher.ngon(14, 19 - i * 3.0), 48, Mesher.col("6a6fb0").lightened(i * .1), 5, .3 + i * .2, Mesher.col("b9c49a"), 1.0, true)
		m.prism(p + Vector3(0, 8.6 + i * 48, 0), Mesher.ngon(14, 20.2 - i * 3.0), 1.0, Mesher.col("f7eeda"), -1, 0, Mesher.col("f7eeda"))
	m.prism(p + Vector3(0, 153, 0), Mesher.ngon(14, 14.5), 1.0, Mesher.col("f7eeda"), -1, 0, Mesher.col("e9dcc0", Mesher.PAVE))
	for i in 5: d.put("bush", p + Vector3(cos(i * 1.3) * 11, 154, sin(i * 1.3) * 11), 0, 1.8)
	m.box(p + Vector3(0, 154, 0), Vector3(9, 4, 9), Mesher.col("8fd3e0", Mesher.GLASS), -1, 0, Mesher.col(GOLD), true)
	_doorway(d, p + Vector3(0, 0, 29.1), 5, "6a4fa0")
	sign_text("THE LARKSPUR", p + Vector3(0, 6.9, 29.5), 0, 1.6, Color("d8c8ff"))


func _depot(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	m.box(p + Vector3(0, 0, -8), Vector3(56, 9, 32), Mesher.col("2f8f8a"), 4, .2, Mesher.col("dfe8dc"), true)
	for i in 5: m.prism(p + Vector3(-22 + i * 11, 0, 20), Mesher.ngon(8, .4), 5, Mesher.col("f7eeda"))
	m.box(p + Vector3(0, 5, 18), Vector3(56, .7, 20), Mesher.col("f2b632"))
	m.under(p + Vector3(0, 5, 18), Vector2(56, 20), Mesher.col("c98a2a"))
	sign_text("METRO BUS DEPOT", p + Vector3(0, 7.4, 8.3), 0, 2.2, Color("fff3c0"))
	for i in 2:
		var bus := Mesher.prop_node("bus"); bus.position = p + Vector3(-16 + i * 26, 0, 15.0); bus.rotation_degrees.y = 90; add_child(bus)
		m.solids.append([Transform3D(Basis(), bus.position + Vector3(0, 1.5, 0)), Vector3(11, 3, 2.6)])
	for i in 3: scatter.add("bench", o + Vector3(-18 + i * 18, .15, 24), 180)


func _quad(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	m.box(p, Vector3(66, .05, 66), Mesher.col("7fae62"))
	m.box(p + Vector3(0, .02, 0), Vector3(6, .06, 66), Mesher.col("e6d8bc", Mesher.PAVE)); m.box(p + Vector3(0, .02, 6), Vector3(66, .06, 6), Mesher.col("e6d8bc", Mesher.PAVE))
	var k := Mesher.col("b8604a")
	# the hall: long wings, a clock tower in the middle
	m.box(p + Vector3(0, 0, -20), Vector3(60, 13, 16), k, 3, .9, Mesher.col("4f7f7a"), true)
	m.gable(p + Vector3(0, 13, -20), Vector3(60, 6, 17), Mesher.col("4f7f7a"), k)
	m.box(p + Vector3(0, 0, -14), Vector3(13, 30, 13), Mesher.col("efe0c2"), 0, .3, Mesher.col("e9dcc0"), true)
	m.prism(p + Vector3(0, 30, -14), Mesher.ngon(8, 5.5, PI / 8), 8, Mesher.col("efe0c2"), -1, 0, Mesher.col("e9dcc0"))
	m.prism(p + Vector3(0, 38, -14), Mesher.ngon(8, 6.6, PI / 8), 11, Mesher.col("4f7f7a"), -1, 0, Mesher.col(GOLD), .04)
	m.prism(p + Vector3(0, 22, -7.4), Mesher.ngon(4, .1), .1, k)
	d.box(p + Vector3(0, 22.5, -7.45), Vector3(5, 5, .2), Mesher.col("fffaf0", Mesher.GLOW)); d.box(p + Vector3(0, 25, -7.3), Vector3(.3, 2, .1), Mesher.col(DARKC)); d.box(p + Vector3(.7, 24.8, -7.3), Vector3(1.4, .3, .1), Mesher.col(DARKC))
	for s: float in [-1.0, 1.0]:
		m.box(p + Vector3(s * 24, 0, 8), Vector3(12, 11, 34), k, 3, .7, Mesher.col("4f7f7a"), true)
		m.gable(p + Vector3(s * 24, 11, 8), Vector3(13, 5, 34), Mesher.col("4f7f7a"), k, false)
	for i in 6: scatter.add(["tree_a", "tree_b"][i % 2], o + Vector3([-11, 11][i % 2], .15, -2 + (i / 2) * 13), i * 70, 1.2)
	sign_text("METRO UNIVERSITY", p + Vector3(0, 9.6, -7.3), 0, 1.5, Color("fff3c0"))
	# gate posts at the street, where the door marker is
	for s: float in [-1.0, 1.0]: m.box(p + Vector3(s * 5, 0, 32), Vector3(1.6, 5, 1.6), k, -1, 0, Mesher.col("efe0c2"), true)
	m.box(p + Vector3(0, 5, 32), Vector3(11.6, 1.2, 1), Mesher.col("efe0c2"))


func _campus(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	m.box(p, Vector3(66, .05, 66), Mesher.col("7fae62"))
	m.box(p + Vector3(-14, 0, 0), Vector3(26, 22, 40), Mesher.col("dcd8cc"), 1, .3, Mesher.col("8fb06a"), true)
	m.box(p + Vector3(15, 0, -16), Vector3(24, 15, 24), Mesher.col("b8604a"), 3, .8, Mesher.col(ROOF), true)
	m.prism(p + Vector3(16, 0, 16), Mesher.ngon(12, 10), 9, Mesher.col("efe0c2"), 0, .5, Mesher.col("efe0c2"), 1.0, true)
	m.prism(p + Vector3(16, 9, 16), Mesher.ngon(12, 10.6), 6, Mesher.col("4f7f7a"), -1, 0, Mesher.col("4f7f7a"), .25)
	sign_text("LIBRARY", p + Vector3(-14, 18, 20.4), 0, 2.2, Color("fff3c0"))
	for i in 5: scatter.add("tree_a", o + Vector3(-26 + i * 13, .15, 29), i * 70, 1.0)


func _park(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	m.box(p, Vector3(68, .05, 68), Mesher.col("7fae62"))
	m.prism(p + Vector3(0, .02, 0), Mesher.ngon(20, 17), .08, Mesher.col("e6d8bc"), -1, 0, Mesher.col("e6d8bc", Mesher.PAVE))
	m.prism(p + Vector3(0, .06, 0), Mesher.ngon(20, 12), .1, Mesher.col("5fb8c4"), -1, 0, Mesher.col("5fb8c4"))
	for s in 4: m.box(p + Basis(Vector3.UP, s * PI * .5) * Vector3(0, .02, 25), Vector3(5, .06, 17) if s % 2 == 0 else Vector3(17, .06, 5), Mesher.col("e6d8bc", Mesher.PAVE))
	for i in 22:
		var a := _rng.randf() * TAU; var r := _rng.randf_range(20, 31)
		var q := Vector3(cos(a) * r * 1.05, .15, sin(a) * r * 1.05)
		if absf(q.x) > 4 and absf(q.z) > 4: scatter.add(["tree_a", "tree_b"][i % 2], o + q, _rng.randf() * 360, _rng.randf_range(1.0, 1.5))
	for i in 6: scatter.add("bench", o + Basis(Vector3.UP, i * TAU / 6) * Vector3(0, .2, -15), rad_to_deg(i * TAU / 6) + 180)


func _shops(m: Mesher, d: Mesher, o: Vector3, kind: String) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	for sx: float in [-1.0, 0.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var w := 20.6; var dd := 28.0; var h := _rng.randf_range(12, 26)
			var q := p + Vector3(sx * 20.9, 0, sz * 17.4)
			var c := _pick(BRICKS + STONE)
			if kind == "loft" and sx == 0.0 and sz > 0: h = 34; c = "a94f3e"
			if kind == "tailor" and sx == 0.0 and sz > 0: h = 15; c = "4b2148"
			m.box(q, Vector3(w, h, dd), Mesher.col(c), 4 if kind == "loft" else 3, _rng.randf_range(.5, 1), Mesher.col(ROOF), true)
			d.box(q + Vector3(0, h - .4, 0), Vector3(w + .5, 1.0, dd + .5), Mesher.col("efe0c2"), -1, 0, Mesher.col(ROOF))
			_fronts(d, q, w, dd)
			_rooftop(m, d, q + Vector3(0, h + .6, 0), w - 1, dd - 1)
	if kind == "tailor":
		sign_text("THIMBLE & RIVET", p + Vector3(0, 5.6, 31.7), 0, 1.7, Color("ecd9a8"))
		sign_text("ALTERATIONS. NO QUESTIONS.", p + Vector3(0, 4.3, 31.75), 0, .6, Color("fff3c0"))
	elif kind == "loft":
		sign_text("CANNERY LOFTS", p + Vector3(0, 6.2, 31.7), 0, 1.6, Color("fff3c0"))
	else:
		sign_text("NEON NOODLE", p + Vector3(0, 5.6, 31.7), 0, 1.9, Color("ff7fb8"))


func _docks(m: Mesher, d: Mesher, o: Vector3) -> void:
	var p := o + Vector3(0, Plan.CURB, 0)
	m.box(p, Vector3(70, .04, 70), Mesher.col("9a92a4", Mesher.PAVE))
	for i in 2:
		var q := p + Vector3(-14 + i * 30, 0, -10 + _rng.randf_range(-6, 6))
		var w := 24.0; var dd := 40.0; var k := _pick(["a94f3e", "6f86b0", "c9a45a", "7f9a8a"])
		m.box(q, Vector3(w, 10, dd), Mesher.col(k), 4, .3, Mesher.col(ROOF), true)
		for t in 3: m.gable(q + Vector3(0, 10, -dd * .33 + t * dd * .33), Vector3(w, 4, dd * .33), Mesher.col("8fa4ac"), Mesher.col(k))
	for i in 9:
		var h := _rng.randi() % 2
		var kk := _pick(["d9483b", "3a7ca5", "f2b632", "5f8f4a", "e87f3a"])
		for t in h + 1:
			m.box(p + Vector3(-28 + i * 7, t * 2.6, 26), Vector3(6.2, 2.55, 2.6), Mesher.col(kk), -1, 0, Mesher.col(kk).lightened(.1), true)
	for i in 5: scatter.add("barrel", o + Vector3(-30 + i * 1.1, .15, 17), i * 30); 
	for i in 4: scatter.add("crate", o + Vector3(22 + i * 2, .15, 18), i * 20)
	if _rng.randf() < .5: d.put("tank", p + Vector3(28, 0, -26), 0, 1.6)


func _process(dt: float) -> void:
	var s := get_node_or_null("NeonStar") as Node3D
	if s: s.rotation.y += dt * .35
